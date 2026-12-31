"""Mac-hosted replacement for the stock publishing operations on Render."""
from fastapi import APIRouter, Depends, HTTPException
from security.supabase_auth import require_private_stock_access
from stock import service_stock as stock
from stock.published_database import published_database

router = APIRouter(prefix="/published/stock", dependencies=[Depends(require_private_stock_access)])


def _run(operation, payload):
    if isinstance(payload, stock.StockSelectedDateRequest) and payload.target != "published":
        raise HTTPException(status_code=422, detail="This endpoint only accepts target=published")
    with published_database():
        return operation(payload)


@router.post("/selected_date_status")
def status(payload: stock.StockSelectedDateRequest):
    return _run(stock.route_selected_date_status, payload)


@router.post("/reset_selected_date")
def reset(payload: stock.StockSelectedDateRequest):
    return _run(stock.route_reset_selected_date, payload)


@router.post("/insert_stock_institutional_batch")
def institutional(payload: stock.StockInstitutionalBatchRequest):
    return _run(stock.route_insert_stock_institutional_batch, payload)


@router.post("/insert_futures_institutional_batch")
def futures(payload: stock.FuturesInstitutionalBatchRequest):
    return _run(stock.route_insert_futures_institutional_batch, payload)


@router.post("/insert_stock_date_batch")
def marker(payload: stock.StockDateBatchRequest):
    return _run(stock.route_insert_stock_date_batch, payload)


@router.post("/select_stock_predicted")
def prediction(payload: stock.StockPredictionQueryRequest):
    return _run(stock.route_select_stock_predicted, payload)


@router.post("/insert_stock_predicted")
def publish(payload: stock.StockPredictionInsertRequest):
    return _run(stock.route_insert_stock_predicted, payload)
