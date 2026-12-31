import logging
import sys
from datetime import date as Date
from datetime import datetime, time, timedelta, timezone
from threading import Lock
from typing import Annotated, Any, Literal
from zoneinfo import ZoneInfo

from config import SessionLocal as TrainingSessionLocal, engine
from stock.published_database import stock_session
from fastapi import APIRouter, BackgroundTasks, Body, Depends, HTTPException
from pydantic import BaseModel, ConfigDict, Field, StringConstraints
import requests
from security.supabase_auth import require_private_stock_access
from sqlalchemy import Date as SQLDate
from sqlalchemy import and_, case, cast, func, or_, select, text, type_coerce
from sqlalchemy.dialects.postgresql import JSONB, insert
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session
from stock.model_futures_institutional import \
    create_futures_institutional_model
from stock.model_stock import create_stock_model
from stock.model_stock_institutional import create_stock_institutional_model
from stock.model_stock_predicted import create_stock_predicted_model
from stock.train_model import train_and_save_model

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    handlers=[logging.StreamHandler(sys.stdout)]
)
logger = logging.getLogger(__name__)

router = APIRouter(dependencies=[Depends(require_private_stock_access)])
_model_training_lock = Lock()
_model_training_state_lock = Lock()
_model_training_state = {
    "status": "idle",
    "started_at": None,
    "finished_at": None,
}


def SessionLocal():
    return stock_session(TrainingSessionLocal)


class StockDateItem(BaseModel):
    type: str = Field(min_length=1, max_length=100)
    date: datetime


class StockDateBatchRequest(BaseModel):
    table_name: Literal["stock_date"]
    stocks: list[StockDateItem] = Field(min_length=1, max_length=10_000)


class StockDailyPriceItem(BaseModel):
    model_config = ConfigDict(extra="allow")

    security_code: str = Field(min_length=1, max_length=32)
    date: datetime


class StockDailyPriceBatchRequest(BaseModel):
    table_name: Literal["stock_daily_price"]
    stocks: list[StockDailyPriceItem] = Field(min_length=1, max_length=10_000)


class FuturesInstitutionalItem(BaseModel):
    model_config = ConfigDict(extra="allow")

    date: datetime
    product_name: str = Field(min_length=1, max_length=50)
    identity_type: str = Field(min_length=1, max_length=20)


class FuturesInstitutionalBatchRequest(BaseModel):
    table_name: Literal["futures_institutional"]
    futures: list[FuturesInstitutionalItem] = Field(
        min_length=1,
        max_length=10_000,
    )


class StockInstitutionalItem(BaseModel):
    model_config = ConfigDict(extra="allow")

    date: datetime
    stock_no: str = Field(min_length=1, max_length=20)


class StockInstitutionalBatchRequest(BaseModel):
    table_name: Literal["stock_institutional"]
    stocks: list[StockInstitutionalItem] = Field(
        min_length=1,
        max_length=10_000,
    )


class StockDailyPriceCleanupRequest(BaseModel):
    table_name: Literal["stock_daily_price"]
    date: datetime


class StockDateCleanupRequest(BaseModel):
    table_name: Literal["stock_date"]
    date: datetime


StockType = Annotated[
    str,
    StringConstraints(strip_whitespace=True, min_length=1, max_length=100),
]


class StockDateCheckRequest(BaseModel):
    table_name: Literal["stock_date"]
    date: datetime
    type: StockType


class LatestStockDateRequest(BaseModel):
    table_name: Literal["stock_date"]
    type: StockType


class StockDailyPriceQueryRequest(BaseModel):
    table_name: Literal["stock_daily_price"]
    date: datetime
    traded_number: float = Field(ge=0)


class StockPredictionQueryRequest(BaseModel):
    table_name: Literal["stock_predicted"]
    date: datetime
    exists_only: bool = False


class StockPredictionInsertRequest(BaseModel):
    table_name: Literal["stock_predicted"]
    date: datetime
    data: list[dict[str, Any]] = Field(min_length=1, max_length=10_000)


class StockQuantitativeCountRequest(BaseModel):
    table_name: Literal["stock_daily_price"]
    date: datetime


class StockModelDateRequest(BaseModel):
    prediction_date: Date


class InstitutionalDateQueryRequest(BaseModel):
    date: Date


class StockSelectedDateRequest(BaseModel):
    date: Date
    target: Literal["training", "published"]


_MARKET_REPAIR_PENDING = "market_repair_pending"
_TECHNICAL_READY = "update_stock_technical_for_date"


def _selected_date_bounds(day: Date) -> tuple[datetime, datetime]:
    if day >= Date.max or day > datetime.now(ZoneInfo("Asia/Taipei")).date():
        raise HTTPException(status_code=422, detail="Stock date cannot be in the future")
    start = datetime.combine(day, time.min, tzinfo=timezone.utc)
    return start, start + timedelta(days=1)


def _rows_on_stock_day(db: Session, model, bounds: tuple[datetime, datetime]):
    start, end = bounds
    column = model.date
    if model.__tablename__ in {
        "stock_institutional", "futures_institutional", "stock_predicted",
    }:
        # These physical columns are DATE, despite the legacy ORM timestamp
        # declarations. UTC timestamp bounds exclude local midnight in Taipei.
        # Coerce bind types without a SQL cast so date indexes remain usable.
        column = type_coerce(column, SQLDate())
        start, end = start.date(), end.date()
    return db.query(model).filter(column >= start, column < end)


def _exchange_traded_on(day: Date) -> bool:
    """Only a positive match in TWSE's monthly trade report permits a reset."""
    try:
        response = requests.get(
            "https://www.twse.com.tw/exchangeReport/FMTQIK",
            params={"response": "json", "date": day.strftime("%Y%m%d")},
            timeout=30,
            allow_redirects=False,
        )
        response.raise_for_status()
        result = response.json()
    except (requests.RequestException, ValueError) as exception:
        raise HTTPException(status_code=503, detail="Could not verify TWSE trading day") from exception

    if not isinstance(result, dict):
        raise HTTPException(status_code=503, detail="Invalid TWSE trading report")
    if result.get("stat") != "OK":
        # No published report for the requested month/date: do not delete.
        return False
    rows = result.get("data")
    if not isinstance(rows, list):
        raise HTTPException(status_code=503, detail="Invalid TWSE trading report")
    requested = f"{day.year - 1911}/{day.month:02}/{day.day:02}"
    return any(
        isinstance(row, list) and row and str(row[0]).strip() == requested
        for row in rows
    )


def _closing_prices_ready(day: Date, *, exchange: str) -> bool:
    """Require closing quotes for the requested date, not just a trading day."""
    twse = exchange == "TWSE"
    url = (
        "https://www.twse.com.tw/exchangeReport/MI_INDEX"
        if twse else "https://www.tpex.org.tw/www/zh-tw/afterTrading/otc"
    )
    params = (
        {"date": day.strftime("%Y%m%d"), "type": "ALLBUT0999", "response": "json"}
        if twse
        else {"date": day.strftime("%Y/%m/%d"), "type": "AL", "id": "", "response": "json"}
    )
    try:
        response = requests.get(
            url,
            params=params,
            timeout=30,
            allow_redirects=False,
        )
        response.raise_for_status()
        report = response.json()
    except (requests.RequestException, ValueError) as exception:
        raise HTTPException(status_code=503, detail=f"Could not verify {exchange} closing quotes") from exception

    if not isinstance(report, dict):
        raise HTTPException(status_code=503, detail=f"Invalid {exchange} closing report")
    if str(report.get("stat", "")).lower() != "ok" or str(report.get("date")) != day.strftime("%Y%m%d"):
        return False
    tables = report.get("tables")
    if not isinstance(tables, list):
        return False
    for table in tables:
        if not isinstance(table, dict):
            continue
        fields, rows = table.get("fields"), table.get("data")
        if twse and "每日收盤行情" not in str(table.get("title", "")):
            continue
        required = {"證券代號", "證券名稱", "收盤價"} if twse else {"代號", "名稱", "收盤"}
        if (isinstance(fields, list) and isinstance(rows, list)
            and required.issubset({str(field).split("<", 1)[0].strip() for field in fields})
            and any(isinstance(row, list) and len(row) >= 3 and str(row[0]).strip().isdigit() for row in rows)):
            return True
    return False


def _twse_prices_ready(day: Date) -> bool:
    return _closing_prices_ready(day, exchange="TWSE")


def _tpex_prices_ready(day: Date) -> bool:
    return _closing_prices_ready(day, exchange="TPEx")


@router.post("/stock/selected_date_status", summary="檢查指定日的股票資料")
def route_selected_date_status(payload: StockSelectedDateRequest):
    bounds = _selected_date_bounds(payload.date)
    institutional = create_stock_institutional_model("stock_institutional")
    futures = create_futures_institutional_model("futures_institutional")
    prediction = create_stock_predicted_model("stock_predicted")
    with SessionLocal() as db:
        try:
            inst_rows = _rows_on_stock_day(db, institutional, bounds)
            has_futures = _rows_on_stock_day(db, futures, bounds).exists()
            marker = create_stock_model("stock_date")
            marker_rows = _rows_on_stock_day(db, marker, bounds)
            technical_ready = marker_rows.filter(
                marker.type == _TECHNICAL_READY
            ).exists()
            repair_pending = marker_rows.filter(
                marker.type == _MARKET_REPAIR_PENDING
            ).exists()
            if payload.target == "training":
                price = create_stock_model("stock_daily_price")
                price_rows = _rows_on_stock_day(db, price, bounds)
                has_closing_prices = and_(
                    *(
                        check
                        for source in ("twse", "tpex")
                        for check in (
                            marker_rows.filter(marker.type == source).exists(),
                            price_rows.filter(price.source == source).exists(),
                        )
                    )
                )
                has_market_inputs = and_(
                    has_closing_prices,
                    inst_rows.filter(institutional.source == "twse").exists(),
                    inst_rows.filter(institutional.source == "tpex").exists(),
                )
            else:
                # Published institutional rows are a candidate projection,
                # not the whole market's institutional trading records.
                has_market_inputs = inst_rows.exists()
                has_closing_prices = has_market_inputs
            data = cast(prediction.data, JSONB)
            nonempty = case(
                (func.jsonb_typeof(data) == "array", func.jsonb_array_length(data)),
                else_=0,
            ) > 0
            has_prediction = _rows_on_stock_day(db, prediction, bounds).filter(nonempty)
            row = db.execute(select(
                has_closing_prices.label("closing_prices_complete"),
                has_market_inputs.label("market_inputs_complete"),
                and_(has_market_inputs, has_futures).label("inputs_complete"),
                technical_ready.label("technical_ready"),
                repair_pending.label("market_repair_pending"),
                has_prediction.exists().label("prediction_ready"),
            )).mappings().one()
            return dict(row)
        except SQLAlchemyError as exception:
            logger.exception("Could not check selected stock date")
            raise HTTPException(status_code=503, detail="Stock date could not be checked") from exception


@router.post("/stock/reset_selected_date", summary="清除指定日的股票資料")
def route_reset_selected_date(payload: StockSelectedDateRequest):
    bounds = _selected_date_bounds(payload.date)
    if payload.date.weekday() >= 5 or (
        payload.target == "training" and not _exchange_traded_on(payload.date)
    ):
        return {"status": "no_trading_data", "deleted_rows": 0}
    if payload.target == "training":
        if not _twse_prices_ready(payload.date):
            raise HTTPException(status_code=503, detail="Selected trading day is missing TWSE closing quotes")
        if not _tpex_prices_ready(payload.date):
            raise HTTPException(status_code=503, detail="Selected trading day is missing TPEx closing quotes")
    # Prevent deleting training inputs or results while the model is writing.
    if not _model_training_lock.acquire(blocking=False):
        raise HTTPException(status_code=409, detail="Model training is already in progress")
    try:
        with SessionLocal() as db:
            try:
                models = [
                    create_stock_predicted_model("stock_predicted"),
                    create_stock_institutional_model("stock_institutional"),
                    create_futures_institutional_model("futures_institutional"),
                ]
                if payload.target == "training":
                    models.extend([
                        create_stock_predicted_model("stock_predicted_list"),
                        create_stock_model("stock_daily_price"),
                    ])
                deleted = sum(
                    _rows_on_stock_day(db, model, bounds).delete(synchronize_session=False)
                    for model in models
                )
                marker = create_stock_model("stock_date")
                deleted += _rows_on_stock_day(db, marker, bounds).filter(
                    marker.type.in_(("twse", "tpex", _TECHNICAL_READY, _MARKET_REPAIR_PENDING))
                ).delete(synchronize_session=False)
                if payload.target == "training":
                    db.add(marker(date=bounds[0], type=_MARKET_REPAIR_PENDING))
                db.commit()
                return {"status": "ok", "deleted_rows": deleted}
            except SQLAlchemyError as exception:
                db.rollback()
                logger.exception("Could not reset selected stock date")
                raise HTTPException(status_code=503, detail="Stock date could not be reset") from exception
    finally:
        _model_training_lock.release()


def _delete_stock_rows_before(*, table_name: str, cutoff: datetime) -> dict:
    latest_allowed_cutoff = (
        datetime.now(ZoneInfo("UTC")).date() - timedelta(days=30)
    )
    if cutoff.date() > latest_allowed_cutoff:
        raise HTTPException(
            status_code=422,
            detail="Stock cleanup cutoff must be at least 30 days old",
        )

    db: Session = SessionLocal()
    try:
      StockModel = create_stock_model(table_name)
      deleted_rows = (
          db.query(StockModel)
          .filter(StockModel.date <= cutoff.date())
          .delete(synchronize_session=False)
      )
      db.commit()
      return {
          "status": "ok",
          "deleted_rows": deleted_rows,
      }
    except SQLAlchemyError as exception:
      db.rollback()
      logger.exception("Could not clean up stock data")
      raise HTTPException(
          status_code=503,
          detail="Stock cleanup could not be completed",
      ) from exception
    finally:
      db.close()


def _utc_now_iso() -> str:
    return datetime.now(ZoneInfo("UTC")).isoformat()


def _set_model_training_state(
    status: str,
    *,
    started_at: str | None = None,
    finished_at: str | None = None,
    prediction_date: Date | None = None,
):
    with _model_training_state_lock:
      _model_training_state.update({
          "status": status,
          "started_at": started_at,
          "finished_at": finished_at,
          "prediction_date": prediction_date.isoformat() if prediction_date else None,
      })


def _get_model_training_state() -> dict:
    with _model_training_state_lock:
      return dict(_model_training_state)


def _run_model_training(prediction_date: Date | None = None):
    try:
      result = (
          train_and_save_model() if prediction_date is None
          else train_and_save_model(prediction_date)
      )
      current_state = _get_model_training_state()
      _set_model_training_state(
          "no_data" if prediction_date is not None and not isinstance(result, list) else "succeeded",
          started_at=current_state["started_at"],
          finished_at=_utc_now_iso(),
          prediction_date=prediction_date,
      )
    except Exception:
      current_state = _get_model_training_state()
      _set_model_training_state(
          "failed",
          started_at=current_state["started_at"],
          finished_at=_utc_now_iso(),
          prediction_date=prediction_date,
      )
      raise
    finally:
      _model_training_lock.release()


@router.post(
      "/stock/delete_stock_daily_price"
      , summary="刪除指定日期的股票每日價格數據"
      , description="""刪除指定日期的股票每日價格數據, 參數
        { 'table_name': table_name
        , 'date': date,}""")   
def route_delete_stock_daily_price(payload: StockDailyPriceCleanupRequest):
    return _delete_stock_rows_before(
        table_name=payload.table_name,
        cutoff=payload.date,
    )

@router.post(
      "/stock/delete_stock_date"
      , summary="刪除指定日期的股票日期數據"
      , description="""刪除指定日期的股票日期數據, 參數
        { 'table_name': table_name
        , 'date': date,}""")   
def route_delete_stock_date(payload: StockDateCleanupRequest):
    return _delete_stock_rows_before(
        table_name=payload.table_name,
        cutoff=payload.date,
    )

@router.post(
      "/stock/insert_stock_daily_price_batch"
      , summary="批量插入股票數據"
      , description="""批量插入股票數據, 參數
        { 'table_name': table_name
        , 'stocks': stocks,}""")   
def route_insert_stock_daily_price_batch(payload: StockDailyPriceBatchRequest):
    stocks_data = [stock.model_dump() for stock in payload.stocks]
    db: Session = SessionLocal()
    try:
      StockModel = create_stock_model(payload.table_name)
      # 取得 model 欄位
      model_columns = StockModel.__table__.columns.keys()
      filtered_stocks = [
        {
            k: v
            for k, v in stock_data.items()
            if k in model_columns
        }
        for stock_data in stocks_data
      ]
      stmt = insert(StockModel).values(filtered_stocks)
      stmt = stmt.on_conflict_do_nothing(
          index_elements=["security_code", "date"]
      )

      result = db.execute(stmt)
      db.commit()

      inserted_rows = max(result.rowcount or 0, 0)
      return {
          "status": "ok",
          "received_rows": len(filtered_stocks),
          "inserted_rows": inserted_rows,
          "skipped_rows": len(filtered_stocks) - inserted_rows,
      }
    except SQLAlchemyError as exception:
      db.rollback()
      logger.exception("Could not insert stock daily price batch")
      raise HTTPException(
          status_code=503,
          detail="Stock daily price batch could not be saved",
      ) from exception
    finally:
      db.close()

@router.post("/stock/select_stock_institutional"
            , summary="查询三大法人股票數據"
            , description="""查询三大法人股票數據, 參數
              { 'date': date,}""")
def route_select_stock_institutional(payload: dict = Body(...)):
    date = datetime.strptime(
        payload.get("date"),
        "%Y-%m-%d"
    ).date()
    db: Session = SessionLocal()
    try:
        rows = db.execute(
            text("""
                SELECT *
                FROM get_stock_institutional_candidates(:date)
            """),
            {"date": date}
        ).mappings().all()
        return [dict(row) for row in rows]
    finally:
        db.close()

@router.post(
      "/stock/insert_stock_institutional_batch"
      , summary="批量插入TWSE三大法人股票數據"
      , description="""批量插入TWSE三大法人股票數據, 參數
        { 'table_name': table_name
        , 'stocks': stocks,}""")   
def route_insert_stock_institutional_batch(
    payload: StockInstitutionalBatchRequest,
):
    stocks_institutional_data = [
        item.model_dump()
        for item in payload.stocks
    ]
    db: Session = SessionLocal()
    try:
      StockInstitutionalModel = create_stock_institutional_model(
          payload.table_name
      )
      # 取得 model 欄位
      model_columns = StockInstitutionalModel.__table__.columns.keys()
      filtered_stocks = [
        {
            k: v
            for k, v in item.items()
            if k in model_columns
        }
        for item in stocks_institutional_data
      ]
      stmt = insert(StockInstitutionalModel).values(filtered_stocks)
      stmt = stmt.on_conflict_do_nothing(
          index_elements=["date", "stock_no"]
      )

      result = db.execute(stmt)
      db.commit()

      inserted_rows = max(result.rowcount or 0, 0)
      return {
          "status": "ok",
          "received_rows": len(filtered_stocks),
          "inserted_rows": inserted_rows,
          "skipped_rows": len(filtered_stocks) - inserted_rows,
      }
    except SQLAlchemyError as exception:
      db.rollback()
      logger.exception("Could not insert stock institutional batch")
      raise HTTPException(
          status_code=503,
          detail="Stock institutional batch could not be saved",
      ) from exception
    finally:
      db.close()

@router.post("/stock/select_futures_institutional"
            , summary="查询三大法人futures數據"
            , description="""查询三大法人futures數據, 參數
              { 'date': date,}""")
def route_select_futures_institutional(
    payload: InstitutionalDateQueryRequest,
):
    db: Session = SessionLocal()
    try:
        rows = db.execute(
            text("""
                select * from futures_institutional 
                where date = :date
                order by CASE product_name
                          WHEN '臺股期貨' THEN 1
                          WHEN '小型臺指期貨' THEN 2
                          WHEN '微型臺指期貨' THEN 3
                          WHEN '金融期貨' THEN 4
                          WHEN '小型金融期貨' THEN 5
                          WHEN '電子期貨' THEN 6
                          WHEN '小型電子期貨' THEN 7
                          WHEN '非金電期貨' THEN 8
                          ELSE 999
                        END,
                        identity_type
            """),
            {"date": payload.date}
        ).mappings().all()
        return [dict(row) for row in rows]
    except SQLAlchemyError as exception:
        logger.exception("Could not select futures institutional data")
        raise HTTPException(
            status_code=503,
            detail="Futures institutional data could not be loaded",
        ) from exception
    finally:
        db.close()

@router.post(
      "/stock/insert_futures_institutional_batch"
      , summary="批量插入三大法人futures數據"
      , description="""批量插入三大法人futures數據, 參數
        { 'table_name': table_name
        , 'futures': futures,}""")   
def route_insert_futures_institutional_batch(
    payload: FuturesInstitutionalBatchRequest,
):
    futures_institutional_data = [
        item.model_dump()
        for item in payload.futures
    ]
    db: Session = SessionLocal()
    try:
      FuturesInstitutionalModel = create_futures_institutional_model(
          payload.table_name
      )
      # 取得 model 欄位
      model_columns = FuturesInstitutionalModel.__table__.columns.keys()
      filtered_futures = [
        {
            k: v
            for k, v in item.items()
            if k in model_columns
        }
        for item in futures_institutional_data
      ]
      stmt = insert(FuturesInstitutionalModel).values(filtered_futures)
      stmt = stmt.on_conflict_do_nothing(
          index_elements=["date", "product_name", "identity_type"]
      )

      result = db.execute(stmt)
      db.commit()

      inserted_rows = max(result.rowcount or 0, 0)
      return {
          "status": "ok",
          "received_rows": len(filtered_futures),
          "inserted_rows": inserted_rows,
          "skipped_rows": len(filtered_futures) - inserted_rows,
      }
    except SQLAlchemyError as exception:
      db.rollback()
      logger.exception("Could not insert futures institutional batch")
      raise HTTPException(
          status_code=503,
          detail="Futures institutional batch could not be saved",
      ) from exception
    finally:
      db.close()

@router.post(
      "/stock/insert_stock_date_batch"
      , summary="批量插入股票date"
      , description="""批量插入股票date, 參數
        { 'table_name': table_name
        , 'stocks': stocks,}""")   
def route_insert_stock_date_batch(payload: StockDateBatchRequest):
    stocks_data = [stock.model_dump() for stock in payload.stocks]
    db: Session = SessionLocal()
    try:
      StockModel = create_stock_model(payload.table_name)
      stmt = insert(StockModel).values(stocks_data)

      # type + date 重複時忽略
      stmt = stmt.on_conflict_do_nothing(
          index_elements=["type", "date"]
      )

      result = db.execute(stmt)
      completed_dates = [
          stock["date"] for stock in stocks_data
          if stock["type"] == _TECHNICAL_READY
      ]
      if completed_dates:
          db.query(StockModel).filter(
              StockModel.type == _MARKET_REPAIR_PENDING,
              StockModel.date.in_(completed_dates),
          ).delete(synchronize_session=False)
      db.commit()

      inserted_rows = max(result.rowcount or 0, 0)
      return {
          "status": "ok",
          "received_rows": len(stocks_data),
          "inserted_rows": inserted_rows,
          "skipped_rows": len(stocks_data) - inserted_rows,
      }
    except SQLAlchemyError as exception:
      db.rollback()
      raise HTTPException(
          status_code=503,
          detail="Stock date batch could not be saved",
      ) from exception
    finally:
      db.close()

@router.post(
      "/stock/check_stock_date"
      , summary="判斷是否有資料"
      , description="""判斷是否有資料, 參數
        { 'table_name': table_name
        , 'date': date
        , 'type': type}""")   
def route_check_stock_date(payload: StockDateCheckRequest):
    db: Session = SessionLocal()
    try:
      StockModel = create_stock_model(payload.table_name)
      existing_row = (
          db.query(StockModel.date)
          .filter(func.date(StockModel.date) == payload.date.date())
          .filter(StockModel.type == payload.type)
          .first()
      )
      return {"status": existing_row is not None}
    except SQLAlchemyError as exception:
      logger.exception("Could not check stock date")
      raise HTTPException(
          status_code=503,
          detail="Stock date could not be checked",
      ) from exception
    finally:
      db.close()

@router.post(
      "/stock/select_stock_daily_price_by_date"
      , summary="查詢股票每日價格"
      , description="""查詢股票每日價格數據, 參數
        { 'table_name': table_name
        , 'date': date
        , 'traded_number': traded_number}""")   
def route_select_stock_daily_price_by_date(
    payload: StockDailyPriceQueryRequest,
):
    db: Session = SessionLocal()
    try:
      StockModel = create_stock_model(payload.table_name)
      stocks = (
          db.query(StockModel)
          .filter(func.date(StockModel.date) == payload.date.date())
          .filter(StockModel.traded_number >= payload.traded_number)
          .filter(StockModel.closing_price >= 12)
          .filter(StockModel.closing_price < 1000)
          .all()
      )
      if not stocks:
        return []
      return [model_to_dict(stock) for stock in stocks]
    except SQLAlchemyError as exception:
      logger.exception("Could not select stock daily prices")
      raise HTTPException(
          status_code=503,
          detail="Stock daily prices could not be loaded",
      ) from exception
    finally:
      db.close()

def model_to_dict(obj):
    return {
        c.name: getattr(obj, c.name)
        for c in obj.__table__.columns
    }

@router.post(
      "/stock/select_latest_stock_date"
      , summary="查詢最新股票日期"
      , description="""查詢最新股票日期, 參數
        { 'table_name': table_name
        , 'type': type}""")   
def route_select_latest_stock_date(payload: LatestStockDateRequest):
    db: Session = SessionLocal()
    try:
      StockModel = create_stock_model(payload.table_name)
      latest_stock_date = (
          db.query(StockModel.date)
          .filter(StockModel.type == payload.type)
          .order_by(StockModel.date.desc())
          .first()
      )
      if latest_stock_date is None:
        return {
          "date": None
        }
      return {
          "date": latest_stock_date[0]
      }
    except SQLAlchemyError as exception:
      logger.exception("Could not select latest stock date")
      raise HTTPException(
          status_code=503,
          detail="Latest stock date could not be loaded",
      ) from exception
    finally:
      db.close()

@router.post(
      "/stock/select_stock_predicted"
      , summary="查詢模型預測結果"
      , description="""查詢模型預測結果, 參數
        { 'table_name': table_name
        , 'date': date, 'exists_only': false}""")
def route_select_stock_predicted(payload: StockPredictionQueryRequest):
    db: Session = SessionLocal()
    try:
      StockPredictedModel = create_stock_predicted_model(payload.table_name)
      date_filter = func.date(StockPredictedModel.date) == payload.date.date()
      if payload.exists_only:
        found = db.query(
            db.query(StockPredictedModel.date)
              .filter(
                  date_filter,
                  StockPredictedModel.data.is_not(None),
                  func.jsonb_typeof(cast(StockPredictedModel.data, JSONB)) != "null",
              )
              .exists()
        ).scalar()
        return {"exists": bool(found)}
      prediction = (
          db.query(StockPredictedModel)
          .filter(date_filter)
          .first()
      )
      if prediction is None:
        return {}
      return model_to_dict(prediction)
    except SQLAlchemyError as exception:
      logger.exception("Could not select stock prediction")
      raise HTTPException(
          status_code=503,
          detail="Stock prediction could not be loaded",
      ) from exception
    finally:
      db.close()

@router.post(
      "/stock/insert_stock_predicted"
      , summary="寫入模型預測結果"
      , description="由管理員後端寫入指定日期的模型預測結果")
def route_insert_stock_predicted(payload: StockPredictionInsertRequest):
    db: Session = SessionLocal()
    try:
      StockPredictedModel = create_stock_predicted_model(payload.table_name)
      stmt = insert(StockPredictedModel).values({
          "date": payload.date,
          "data": payload.data,
          "created_at": datetime.now(ZoneInfo("UTC")),
      })
      stmt = stmt.on_conflict_do_nothing(index_elements=["date"])

      result = db.execute(stmt)
      db.commit()
      inserted_rows = max(result.rowcount or 0, 0)
      return {
          "status": "ok",
          "inserted_rows": inserted_rows,
          "skipped_rows": 1 - inserted_rows,
      }
    except SQLAlchemyError as exception:
      db.rollback()
      logger.exception("Could not insert stock prediction")
      raise HTTPException(
          status_code=503,
          detail="Stock prediction could not be saved",
      ) from exception
    finally:
      db.close()

@router.post(
      "/stock/select_stock_quantitative_count"
      , summary="量化筆數"
      , description="""量化筆數, 參數
        { 'table_name': table_name
        , 'date': date}""")   
def route_select_stock_quantitative_count(
    payload: StockQuantitativeCountRequest,
):
    db: Session = SessionLocal()
    try:
      StockModel = create_stock_model(payload.table_name)
      incomplete_count = (
          db.query(StockModel)
          .filter(func.date(StockModel.date) == payload.date.date())
          .filter(
              or_(
                  StockModel.ma5.is_(None),
                  StockModel.ma20.is_(None),
                  StockModel.high20.is_(None),
                  StockModel.vol5.is_(None),
                  StockModel.rsi.is_(None),
              )
          )
          .count()
      )
      return {"count": incomplete_count}
    except SQLAlchemyError as exception:
      logger.exception("Could not count incomplete stock indicators")
      raise HTTPException(
          status_code=503,
          detail="Stock indicator count could not be loaded",
      ) from exception
    finally:
      db.close()

@router.post(
      "/stock/update_stock_technical_for_date"
      , summary="更新計量資料"
      , description="""更新計量資料, 參數
        { 'p_date': p_date
        , 'p_start': p_start
        , 'p_end': p_end,}""")     
def route_update_stock_technical_for_date(payload: dict = Body(...)):
    p_date = datetime.fromisoformat(payload.get("p_date")).astimezone(ZoneInfo("UTC"))
    p_start = payload.get("p_start")
    p_end = payload.get("p_end")
    with engine.begin() as conn:
        conn.execute(
            text("SELECT update_stock_technical_for_date(:p_date, :p_start, :p_end)"),
            {
                "p_date": p_date,
                "p_start": p_start,
                "p_end": p_end,
            }
        )
    return {"status": "ok"}

@router.post(
      "/stock/update_model"
      , summary="於背景訓練模型"
      , description="於背景訓練模型")
def route_update_model(background_tasks: BackgroundTasks):
    return _start_model_training(background_tasks)


@router.post("/stock/update_model_for_date", summary="補跑指定日期的股票預測")
def route_update_model_for_date(
    payload: StockModelDateRequest, background_tasks: BackgroundTasks
):
    prediction_date = payload.prediction_date
    if prediction_date > datetime.now(ZoneInfo("Asia/Taipei")).date():
      raise HTTPException(status_code=422, detail="Prediction date cannot be in the future")
    return _start_model_training(background_tasks, prediction_date)


def _start_model_training(
    background_tasks: BackgroundTasks,
    prediction_date: Date | None = None,
):
    if not _model_training_lock.acquire(blocking=False):
      raise HTTPException(
          status_code=409,
          detail="Model training is already in progress",
      )

    _set_model_training_state(
        "training",
        started_at=_utc_now_iso(),
        finished_at=None,
      prediction_date=prediction_date,
    )
    logging.info("update_model started")
    try:
      background_tasks.add_task(_run_model_training, prediction_date)
    except Exception:
      current_state = _get_model_training_state()
      _set_model_training_state(
          "failed",
          started_at=current_state["started_at"],
          finished_at=_utc_now_iso(),
          prediction_date=prediction_date,
      )
      _model_training_lock.release()
      raise
    return {"message": "Model training started in background"}


@router.get(
      "/stock/model_training_status"
      , summary="查詢模型訓練狀態"
      , description="查詢最近一次模型訓練的執行狀態")
def route_model_training_status():
    return _get_model_training_state()
