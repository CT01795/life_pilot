import os
import unittest
from datetime import date, datetime, timedelta, timezone
from unittest.mock import ANY, MagicMock, patch

from fastapi.testclient import TestClient
import pandas as pd
from sqlalchemy import create_engine
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import sessionmaker

os.environ.setdefault("DB_URL", "sqlite:///:memory:")

from app import app
from security.supabase_auth import require_supabase_user
from stock import service_stock, train_model as training


class StockAuthorizationTest(unittest.TestCase):
    def setUp(self):
        app.dependency_overrides.clear()
        self.client = TestClient(app)
        grant = patch("security.supabase_auth._stock_access_granted")
        self.stock_grant = grant.start()
        self.addCleanup(grant.stop)
        self.stock_grant.side_effect = lambda _: (
            app.dependency_overrides[require_supabase_user]()["app_metadata"]["role"] == "admin"
        )

    def tearDown(self):
        app.dependency_overrides.clear()
        if service_stock._model_training_lock.locked():
            service_stock._model_training_lock.release()
        service_stock._set_model_training_state("idle")

    def test_rejects_request_without_authentication(self):
        response = self.client.get("/stock/model_training_status")

        self.assertEqual(response.status_code, 401)

    def test_rejects_authenticated_non_admin_user(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "regular-user-id",
            "app_metadata": {"role": "user"},
        }

        response = self.client.post(
            "/stock/update_model_for_date",
            json={"prediction_date": "2026-08-20"},
        )

        self.assertEqual(response.status_code, 403)
        self.assertEqual(
            response.json()["detail"],
            "Stock access required",
        )

    def test_allows_authenticated_admin_user(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }

        response = self.client.get("/stock/model_training_status")

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["status"], "idle")

    def test_denies_administrator_after_owner_revokes_grant(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        self.stock_grant.side_effect = [True, False]
        self.assertEqual(self.client.get("/stock/model_training_status").status_code, 200)
        self.assertEqual(self.client.get("/stock/model_training_status").status_code, 403)

    def test_retired_routes_are_not_registered(self):
        paths = app.openapi()["paths"]
        self.assertNotIn("/stock/backtest_model", paths)
        self.assertNotIn("/stock/predict", paths)
        self.assertIn("/stock/update_model_for_date", paths)
        self.assertIn("/stock/model_training_status", paths)
        self.assertIn("/stock/select_stock_predicted", paths)

    def test_rejects_duplicate_model_training(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        service_stock._model_training_lock.acquire()

        response = self.client.post("/stock/update_model")

        self.assertEqual(response.status_code, 409)
        self.assertEqual(
            response.json()["detail"],
            "Model training is already in progress",
        )

    def test_model_training_releases_lock_after_success(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }

        with patch("stock.service_stock.train_and_save_model") as train_model:
            response = self.client.post("/stock/update_model")

        self.assertEqual(response.status_code, 200)
        train_model.assert_called_once_with()
        self.assertFalse(service_stock._model_training_lock.locked())
        status_response = self.client.get("/stock/model_training_status")
        status = status_response.json()
        self.assertEqual(status["status"], "succeeded")
        self.assertIsNotNone(status["started_at"])
        self.assertIsNotNone(status["finished_at"])

    def test_model_training_releases_lock_after_failure(self):
        service_stock._model_training_lock.acquire()
        service_stock._set_model_training_state(
            "training",
            started_at="2026-08-18T00:00:00+00:00",
        )

        with patch(
            "stock.service_stock.train_and_save_model",
            side_effect=RuntimeError("training failed"),
        ), self.assertRaises(RuntimeError):
            service_stock._run_model_training()

        self.assertFalse(service_stock._model_training_lock.locked())
        status = service_stock._get_model_training_state()
        self.assertEqual(status["status"], "failed")
        self.assertEqual(status["started_at"], "2026-08-18T00:00:00+00:00")
        self.assertIsNotNone(status["finished_at"])

    def test_selected_date_training_calls_only_the_requested_day(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        with patch(
            "stock.service_stock.train_and_save_model", return_value=[{"signal": 1}]
        ) as train_model:
            response = self.client.post(
                "/stock/update_model_for_date",
                json={"prediction_date": "2026-08-20"},
            )
        self.assertEqual(response.status_code, 200)
        self.assertEqual(train_model.call_args.args[0].isoformat(), "2026-08-20")
        status = self.client.get("/stock/model_training_status").json()
        self.assertEqual(status["prediction_date"], "2026-08-20")
        self.assertEqual(status["status"], "succeeded")

    def test_selected_date_reset_requires_admin(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "regular-user-id",
            "app_metadata": {"role": "user"},
        }
        with patch.object(service_stock, "SessionLocal") as session:
            response = self.client.post("/stock/reset_selected_date", json={
                "date": "2026-08-20", "target": "training",
            })
        self.assertEqual(response.status_code, 403)
        session.assert_not_called()

    def test_nontrading_weekday_preserves_stock_data(self):
        with (
            patch.object(service_stock.requests, "get") as provider,
            patch.object(service_stock, "SessionLocal") as session,
        ):
            provider.return_value.json.return_value = {
                "stat": "OK",
                "data": [["115/10/08"], ["115/10/12"]],
            }
            payload = service_stock.StockSelectedDateRequest(date=date(2026, 10, 9), target="training")
            self.assertEqual(
                service_stock.route_reset_selected_date(payload),
                {"status": "no_trading_data", "deleted_rows": 0},
            )
            self.assertEqual(provider.call_args.kwargs["params"]["date"], "20261009")
            session.assert_not_called()

    def test_weekend_reset_never_contacts_exchange_or_database(self):
        with (
            patch.object(service_stock, "_exchange_traded_on") as exchange,
            patch.object(service_stock, "SessionLocal") as session,
        ):
            for target in ("training", "published"):
                payload = service_stock.StockSelectedDateRequest(date=date(2026, 10, 10), target=target)
                self.assertEqual(
                    service_stock.route_reset_selected_date(payload)["status"],
                    "no_trading_data",
                )
            exchange.assert_not_called()
            session.assert_not_called()

    def test_open_day_without_current_tpex_quotes_does_not_delete(self):
        with (
            patch.object(service_stock, "_exchange_traded_on", return_value=True),
            patch.object(service_stock, "_twse_prices_ready", return_value=True),
            patch.object(service_stock.requests, "get") as provider,
            patch.object(service_stock, "SessionLocal") as session,
        ):
            provider.return_value.json.return_value = {
                "stat": "ok",
                "date": "20260819",
                "tables": [{"fields": ["代號", "名稱", "收盤"], "data": [["6488", "環球晶", 500]]}],
            }
            payload = service_stock.StockSelectedDateRequest(date=date(2026, 8, 20), target="training")
            with self.assertRaises(service_stock.HTTPException) as raised:
                service_stock.route_reset_selected_date(payload)
            self.assertEqual(raised.exception.status_code, 503)
            session.assert_not_called()

            provider.return_value.json.return_value["date"] = "20260820"
            self.assertTrue(service_stock._tpex_prices_ready(payload.date))

    def test_open_day_without_current_twse_quotes_does_not_delete(self):
        with (
            patch.object(service_stock, "_exchange_traded_on", return_value=True),
            patch.object(service_stock.requests, "get") as provider,
            patch.object(service_stock, "_tpex_prices_ready") as tpex,
            patch.object(service_stock, "SessionLocal") as session,
        ):
            report = {
                "stat": "OK",
                "date": "20260819",
                "tables": [{
                    "title": "每日收盤行情",
                    "fields": ["證券代號", "證券名稱", "收盤價"],
                    "data": [["2330", "台積電", "1000"]],
                }],
            }
            provider.return_value.json.return_value = report
            payload = service_stock.StockSelectedDateRequest(
                date=date(2026, 8, 20), target="training",
            )
            with self.assertRaises(service_stock.HTTPException) as raised:
                service_stock.route_reset_selected_date(payload)
            self.assertEqual(raised.exception.status_code, 503)
            self.assertIn("TWSE closing quotes", raised.exception.detail)
            session.assert_not_called()
            tpex.assert_not_called()
            report["date"] = "20260820"
            self.assertTrue(service_stock._twse_prices_ready(payload.date))
            self.assertEqual(provider.call_args.kwargs["params"]["type"], "ALLBUT0999")
            self.assertEqual(provider.call_args.kwargs["timeout"], 30)
            report["tables"][0]["data"] = []
            self.assertFalse(service_stock._twse_prices_ready(payload.date))

    def test_stock_day_bounds_match_physical_date_columns(self):
        bounds = service_stock._selected_date_bounds(date(2026, 11, 27))
        models = [
            service_stock.create_stock_institutional_model("stock_institutional"),
            service_stock.create_futures_institutional_model("futures_institutional"),
            service_stock.create_stock_predicted_model("stock_predicted"),
            service_stock.create_stock_model("stock_daily_price"),
            service_stock.create_stock_model("stock_date"),
            service_stock.create_stock_predicted_model("stock_predicted_list"),
        ]
        engine = create_engine("sqlite://")
        try:
            with sessionmaker(bind=engine)() as db:
                for model in models:
                    with self.subTest(table=model.__tablename__):
                        query = service_stock._rows_on_stock_day(db, model, bounds)
                        params = list(query.statement.compile().params.values())
                        if model.__tablename__ in {
                            "stock_institutional", "futures_institutional", "stock_predicted",
                        }:
                            self.assertEqual(params, [date(2026, 11, 27), date(2026, 11, 28)])
                            self.assertTrue(all(type(value) is date for value in params))
                        else:
                            self.assertEqual(params, list(bounds))
        finally:
            engine.dispose()

    def test_selected_date_reset_preserves_adjacent_dates(self):
        engine = create_engine("sqlite://")
        session = sessionmaker(bind=engine)
        # SQLite returns naive timestamps even for a timezone-enabled model.
        day = datetime(2026, 8, 20)
        before, after = day - timedelta(days=1), day + timedelta(days=1)
        price = service_stock.create_stock_model("stock_daily_price")
        marker = service_stock.create_stock_model("stock_date")
        institutional = service_stock.create_stock_institutional_model("stock_institutional")
        futures = service_stock.create_futures_institutional_model("futures_institutional")
        predicted = service_stock.create_stock_predicted_model("stock_predicted")
        predicted_list = service_stock.create_stock_predicted_model("stock_predicted_list")
        models = [price, marker, institutional, futures, predicted, predicted_list]
        try:
            for model in models:
                model.__table__.create(engine)
            with session.begin() as db:
                for position, selected in enumerate((before, day, after), start=1):
                    db.add_all([
                        price(date=selected, security_code="2330"),
                        marker(date=selected, type="twse"),
                        institutional(id=position, date=selected, stock_no="2330"),
                        futures(date=selected, product_name="TX", identity_type="foreign"),
                        predicted(date=selected, data=[{"security_code": "2330"}]),
                        predicted_list(date=selected, security_code="2330"),
                    ])
                db.add(marker(date=day, type="unrelated"))
            with (
                patch.object(service_stock, "SessionLocal", session),
                patch.object(service_stock, "_exchange_traded_on", return_value=True),
                patch.object(service_stock, "_twse_prices_ready", return_value=True),
                patch.object(service_stock, "_tpex_prices_ready", return_value=True),
            ):
                for target, expected_deleted in (("published", 4), ("training", 2)):
                    payload = service_stock.StockSelectedDateRequest(date=day.date(), target=target)
                    self.assertEqual(
                        service_stock.route_reset_selected_date(payload)["deleted_rows"],
                        expected_deleted,
                    )
            with session() as db:
                for model in models:
                    rows = db.query(model).all()
                    if model is marker:
                        self.assertEqual(
                            {row.type for row in rows if row.date.date() == day.date()},
                            {"unrelated", service_stock._MARKET_REPAIR_PENDING},
                        )
                        rows = [row for row in rows if row.date.date() != day.date()]
                    self.assertEqual({row.date.date() for row in rows}, {before.date(), after.date()})
        finally:
            engine.dispose()

    def test_selected_date_reset_rolls_back_and_unlocks_on_error(self):
        with (
            patch.object(service_stock, "SessionLocal") as session,
            patch.object(service_stock, "_exchange_traded_on", return_value=True),
            patch.object(service_stock, "_twse_prices_ready", return_value=True),
            patch.object(service_stock, "_tpex_prices_ready", return_value=True),
        ):
            db = session.return_value.__enter__.return_value
            db.query.return_value.filter.return_value.delete.side_effect = SQLAlchemyError("delete failed")
            payload = service_stock.StockSelectedDateRequest(date=date(2026, 8, 20), target="training")
            with self.assertRaises(service_stock.HTTPException) as raised:
                service_stock.route_reset_selected_date(payload)
            self.assertEqual(raised.exception.status_code, 503)
            db.rollback.assert_called_once()
            db.commit.assert_not_called()
            self.assertFalse(service_stock._model_training_lock.locked())

    def test_model_training_status_requires_admin(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "regular-user-id",
            "app_metadata": {"role": "user"},
        }

        response = self.client.get("/stock/model_training_status")

        self.assertEqual(response.status_code, 403)

    def test_selected_date_without_data_never_uses_adjacent_market_day(self):
        earlier_data = pd.DataFrame([{
            "date": "2026-08-19T00:00:00Z",
            "traded_number": 40_000_000,
            "closing_price": 25,
        }])
        with (
            patch.object(training.pd, "read_sql", return_value=earlier_data),
            patch.object(training, "prepare_stock_data", return_value=earlier_data),
            patch.object(training, "train_model") as train,
        ):
            result = training.train_and_save_model(date(2026, 8, 20))

        self.assertEqual(result["stocks"], [])
        train.assert_not_called()

    def test_stock_date_batch_rejects_unknown_table(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }

        response = self.client.post(
            "/stock/insert_stock_date_batch",
            json={
                "table_name": "another_table",
                "stocks": [{"type": "daily", "date": "2026-08-20T00:00:00Z"}],
            },
        )

        self.assertEqual(response.status_code, 422)

    def test_stock_date_batch_reports_inserted_and_skipped_rows(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.execute.return_value.rowcount = 1

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/insert_stock_date_batch",
                json={
                    "table_name": "stock_date",
                    "stocks": [
                        {"type": "daily", "date": "2026-08-20T00:00:00Z"},
                        {"type": "daily", "date": "2026-08-20T00:00:00Z"},
                    ],
                },
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(
            response.json(),
            {
                "status": "ok",
                "received_rows": 2,
                "inserted_rows": 1,
                "skipped_rows": 1,
            },
        )
        db.commit.assert_called_once_with()
        db.close.assert_called_once_with()

    def test_stock_date_batch_rolls_back_database_failure(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.execute.side_effect = SQLAlchemyError("database unavailable")

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/insert_stock_date_batch",
                json={
                    "table_name": "stock_date",
                    "stocks": [
                        {"type": "daily", "date": "2026-08-20T00:00:00Z"},
                    ],
                },
            )

        self.assertEqual(response.status_code, 503)
        self.assertEqual(
            response.json()["detail"],
            "Stock date batch could not be saved",
        )
        db.rollback.assert_called_once_with()
        db.commit.assert_not_called()
        db.close.assert_called_once_with()

    def test_stock_daily_price_batch_rejects_unknown_table(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }

        response = self.client.post(
            "/stock/insert_stock_daily_price_batch",
            json={
                "table_name": "stock_date",
                "stocks": [
                    {
                        "security_code": "2330",
                        "date": "2026-08-20T00:00:00Z",
                    },
                ],
            },
        )

        self.assertEqual(response.status_code, 422)

    def test_stock_daily_price_batch_reports_duplicate_rows(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.execute.return_value.rowcount = 1

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/insert_stock_daily_price_batch",
                json={
                    "table_name": "stock_daily_price",
                    "stocks": [
                        {
                            "security_code": "2330",
                            "security_name": "TSMC",
                            "date": "2026-08-20T00:00:00Z",
                            "closing_price": 1200,
                        },
                        {
                            "security_code": "2330",
                            "security_name": "TSMC",
                            "date": "2026-08-20T00:00:00Z",
                            "closing_price": 1200,
                        },
                    ],
                },
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(
            response.json(),
            {
                "status": "ok",
                "received_rows": 2,
                "inserted_rows": 1,
                "skipped_rows": 1,
            },
        )
        db.commit.assert_called_once_with()
        db.close.assert_called_once_with()

    def test_stock_daily_price_batch_rolls_back_database_failure(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.execute.side_effect = SQLAlchemyError("database unavailable")

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/insert_stock_daily_price_batch",
                json={
                    "table_name": "stock_daily_price",
                    "stocks": [
                        {
                            "security_code": "2330",
                            "date": "2026-08-20T00:00:00Z",
                        },
                    ],
                },
            )

        self.assertEqual(response.status_code, 503)
        self.assertEqual(
            response.json()["detail"],
            "Stock daily price batch could not be saved",
        )
        db.rollback.assert_called_once_with()
        db.commit.assert_not_called()
        db.close.assert_called_once_with()

    def test_futures_institutional_batch_rejects_unknown_table(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }

        response = self.client.post(
            "/stock/insert_futures_institutional_batch",
            json={
                "table_name": "another_table",
                "futures": [
                    {
                        "date": "2026-08-20T00:00:00Z",
                        "product_name": "Taiwan futures",
                        "identity_type": "foreign investor",
                    },
                ],
            },
        )

        self.assertEqual(response.status_code, 422)

    def test_futures_institutional_batch_reports_duplicate_rows(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.execute.return_value.rowcount = 1
        item = {
            "date": "2026-08-20T00:00:00Z",
            "product_name": "Taiwan futures",
            "identity_type": "foreign investor",
            "trade_long_qty": 100,
        }

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/insert_futures_institutional_batch",
                json={
                    "table_name": "futures_institutional",
                    "futures": [item, item],
                },
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(
            response.json(),
            {
                "status": "ok",
                "received_rows": 2,
                "inserted_rows": 1,
                "skipped_rows": 1,
            },
        )
        db.commit.assert_called_once_with()
        db.close.assert_called_once_with()

    def test_futures_institutional_batch_rolls_back_database_failure(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.execute.side_effect = SQLAlchemyError("database unavailable")

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/insert_futures_institutional_batch",
                json={
                    "table_name": "futures_institutional",
                    "futures": [
                        {
                            "date": "2026-08-20T00:00:00Z",
                            "product_name": "Taiwan futures",
                            "identity_type": "foreign investor",
                        },
                    ],
                },
            )

        self.assertEqual(response.status_code, 503)
        self.assertEqual(
            response.json()["detail"],
            "Futures institutional batch could not be saved",
        )
        db.rollback.assert_called_once_with()
        db.commit.assert_not_called()
        db.close.assert_called_once_with()

    def test_stock_institutional_batch_rejects_unknown_table(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }

        response = self.client.post(
            "/stock/insert_stock_institutional_batch",
            json={
                "table_name": "another_table",
                "stocks": [
                    {
                        "date": "2026-08-20T00:00:00Z",
                        "stock_no": "2330",
                    },
                ],
            },
        )

        self.assertEqual(response.status_code, 422)

    def test_stock_institutional_batch_reports_duplicate_rows(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.execute.return_value.rowcount = 1
        item = {
            "date": "2026-08-20T00:00:00Z",
            "stock_no": "2330",
            "stock_name": "TSMC",
            "foreign_buy": 100,
            "source": "twse",
        }

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/insert_stock_institutional_batch",
                json={
                    "table_name": "stock_institutional",
                    "stocks": [item, item],
                },
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(
            response.json(),
            {
                "status": "ok",
                "received_rows": 2,
                "inserted_rows": 1,
                "skipped_rows": 1,
            },
        )
        db.commit.assert_called_once_with()
        db.close.assert_called_once_with()

    def test_stock_institutional_batch_rolls_back_database_failure(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.execute.side_effect = SQLAlchemyError("database unavailable")

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/insert_stock_institutional_batch",
                json={
                    "table_name": "stock_institutional",
                    "stocks": [
                        {
                            "date": "2026-08-20T00:00:00Z",
                            "stock_no": "2330",
                        },
                    ],
                },
            )

        self.assertEqual(response.status_code, 503)
        self.assertEqual(
            response.json()["detail"],
            "Stock institutional batch could not be saved",
        )
        db.rollback.assert_called_once_with()
        db.commit.assert_not_called()
        db.close.assert_called_once_with()

    def test_stock_cleanup_endpoints_reject_wrong_tables(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        cases = (
            ("/stock/delete_stock_daily_price", "stock_date"),
            ("/stock/delete_stock_date", "stock_daily_price"),
        )

        for endpoint, table_name in cases:
            with self.subTest(endpoint=endpoint):
                response = self.client.post(
                    endpoint,
                    json={
                        "table_name": table_name,
                        "date": "2025-08-20T00:00:00Z",
                    },
                )

                self.assertEqual(response.status_code, 422)

    def test_stock_cleanup_endpoints_reject_recent_cutoff(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        cases = (
            ("/stock/delete_stock_daily_price", "stock_daily_price"),
            ("/stock/delete_stock_date", "stock_date"),
        )
        recent_cutoff = datetime.now(timezone.utc).isoformat()

        for endpoint, table_name in cases:
            with self.subTest(endpoint=endpoint):
                response = self.client.post(
                    endpoint,
                    json={
                        "table_name": table_name,
                        "date": recent_cutoff,
                    },
                )

                self.assertEqual(response.status_code, 422)
                self.assertEqual(
                    response.json()["detail"],
                    "Stock cleanup cutoff must be at least 30 days old",
                )

    def test_stock_cleanup_reports_deleted_rows(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.query.return_value.filter.return_value.delete.return_value = 42
        safe_cutoff = (
            datetime.now(timezone.utc) - timedelta(days=370)
        ).isoformat()

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/delete_stock_daily_price",
                json={
                    "table_name": "stock_daily_price",
                    "date": safe_cutoff,
                },
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(
            response.json(),
            {"status": "ok", "deleted_rows": 42},
        )
        db.commit.assert_called_once_with()
        db.close.assert_called_once_with()

    def test_stock_cleanup_rolls_back_database_failure(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.query.side_effect = SQLAlchemyError("database unavailable")
        safe_cutoff = (
            datetime.now(timezone.utc) - timedelta(days=370)
        ).isoformat()

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/delete_stock_date",
                json={
                    "table_name": "stock_date",
                    "date": safe_cutoff,
                },
            )

        self.assertEqual(response.status_code, 503)
        self.assertEqual(
            response.json()["detail"],
            "Stock cleanup could not be completed",
        )
        db.rollback.assert_called_once_with()
        db.commit.assert_not_called()
        db.close.assert_called_once_with()

    def test_stock_date_queries_reject_invalid_input(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        cases = (
            (
                "/stock/check_stock_date",
                {
                    "table_name": "another_table",
                    "date": "2026-08-20T00:00:00Z",
                    "type": "daily",
                },
            ),
            (
                "/stock/select_latest_stock_date",
                {"table_name": "stock_date", "type": "   "},
            ),
        )

        for endpoint, payload in cases:
            with self.subTest(endpoint=endpoint):
                response = self.client.post(endpoint, json=payload)

                self.assertEqual(response.status_code, 422)

    def test_check_stock_date_uses_first_matching_row(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        query = db.query.return_value
        query.filter.return_value = query
        query.first.return_value = (datetime.now(timezone.utc),)

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/check_stock_date",
                json={
                    "table_name": "stock_date",
                    "date": "2026-08-20T00:00:00Z",
                    "type": "daily",
                },
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {"status": True})
        query.first.assert_called_once_with()
        self.assertFalse(query.count.called)
        db.close.assert_called_once_with()

    def test_select_latest_stock_date_only_loads_first_row(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        expected_date = datetime(2026, 8, 20, tzinfo=timezone.utc)
        db = MagicMock()
        query = db.query.return_value
        query.filter.return_value = query
        query.order_by.return_value = query
        query.first.return_value = (expected_date,)

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/select_latest_stock_date",
                json={"table_name": "stock_date", "type": "daily"},
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(
            datetime.fromisoformat(response.json()["date"]),
            expected_date,
        )
        query.first.assert_called_once_with()
        self.assertFalse(query.all.called)
        db.close.assert_called_once_with()

    def test_stock_date_query_reports_database_failure(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.query.side_effect = SQLAlchemyError("database unavailable")

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/check_stock_date",
                json={
                    "table_name": "stock_date",
                    "date": "2026-08-20T00:00:00Z",
                    "type": "daily",
                },
            )

        self.assertEqual(response.status_code, 503)
        self.assertEqual(
            response.json()["detail"],
            "Stock date could not be checked",
        )
        db.close.assert_called_once_with()

    def test_stock_daily_price_query_rejects_invalid_input(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        cases = (
            {
                "table_name": "another_table",
                "date": "2026-08-20T00:00:00Z",
                "traded_number": 20_000_000,
            },
            {
                "table_name": "stock_daily_price",
                "date": "2026-08-20T00:00:00Z",
                "traded_number": -1,
            },
        )

        for payload in cases:
            with self.subTest(payload=payload):
                response = self.client.post(
                    "/stock/select_stock_daily_price_by_date",
                    json=payload,
                )

                self.assertEqual(response.status_code, 422)

    def test_stock_daily_price_query_returns_matching_rows(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        StockModel = service_stock.create_stock_model("stock_daily_price")
        stock = StockModel(
            security_code="2330",
            security_name="TSMC",
            date=datetime(2026, 8, 20, tzinfo=timezone.utc),
            traded_number=30_000_000,
            closing_price=950,
        )
        db = MagicMock()
        query = db.query.return_value
        query.filter.return_value = query
        query.all.return_value = [stock]

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/select_stock_daily_price_by_date",
                json={
                    "table_name": "stock_daily_price",
                    "date": "2026-08-20T00:00:00Z",
                    "traded_number": 20_000_000,
                },
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()[0]["security_code"], "2330")
        self.assertEqual(response.json()[0]["closing_price"], 950)
        query.all.assert_called_once_with()
        db.close.assert_called_once_with()

    def test_stock_daily_price_query_reports_database_failure(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.query.side_effect = SQLAlchemyError("database unavailable")

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/select_stock_daily_price_by_date",
                json={
                    "table_name": "stock_daily_price",
                    "date": "2026-08-20T00:00:00Z",
                    "traded_number": 20_000_000,
                },
            )

        self.assertEqual(response.status_code, 503)
        self.assertEqual(
            response.json()["detail"],
            "Stock daily prices could not be loaded",
        )
        db.close.assert_called_once_with()

    def test_stock_prediction_query_rejects_invalid_input(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        cases = (
            {
                "table_name": "another_table",
                "date": "2026-08-20T00:00:00Z",
            },
            {
                "table_name": "stock_predicted",
                "date": "not-a-date",
            },
        )

        for payload in cases:
            with self.subTest(payload=payload):
                response = self.client.post(
                    "/stock/select_stock_predicted",
                    json=payload,
                )

                self.assertEqual(response.status_code, 422)

    def test_stock_prediction_query_returns_explicit_dictionary(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        prediction_date = datetime(2026, 8, 20, tzinfo=timezone.utc)
        StockPredictedModel = service_stock.create_stock_predicted_model(
            "stock_predicted"
        )
        prediction = StockPredictedModel(
            date=prediction_date,
            data=[{"security_code": "2330", "pred_pct": 2.5}],
            created_at=prediction_date,
        )
        db = MagicMock()
        query = db.query.return_value
        query.filter.return_value = query
        query.first.return_value = prediction

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/select_stock_predicted",
                json={
                    "table_name": "stock_predicted",
                    "date": prediction_date.isoformat(),
                },
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(
            response.json()["data"],
            [{"security_code": "2330", "pred_pct": 2.5}],
        )
        query.first.assert_called_once_with()
        db.close.assert_called_once_with()

    def test_stock_prediction_exists_only_never_loads_prediction_rows(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        model = service_stock.create_stock_predicted_model("stock_predicted")
        for exists in (True, False):
            with self.subTest(exists=exists):
                db = MagicMock()
                query = db.query.return_value
                query.filter.return_value = query
                query.scalar.return_value = exists
                with patch("stock.service_stock.SessionLocal", return_value=db):
                    response = self.client.post(
                        "/stock/select_stock_predicted",
                        json={
                            "table_name": "stock_predicted",
                            "date": "2026-08-20T00:00:00Z",
                            "exists_only": True,
                        },
                    )

                self.assertEqual(response.status_code, 200)
                self.assertEqual(response.json(), {"exists": exists})
                self.assertIs(db.query.call_args_list[0].args[0], model.date)
                query.exists.assert_called_once_with()
                query.scalar.assert_called_once_with()
                query.first.assert_not_called()
                db.close.assert_called_once_with()

    def test_stock_prediction_query_returns_empty_dictionary_when_missing(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        query = db.query.return_value
        query.filter.return_value = query
        query.first.return_value = None

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/select_stock_predicted",
                json={
                    "table_name": "stock_predicted",
                    "date": "2026-08-20T00:00:00Z",
                },
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {})
        db.close.assert_called_once_with()

    def test_stock_prediction_query_reports_database_failure(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.query.side_effect = SQLAlchemyError("database unavailable")

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/select_stock_predicted",
                json={
                    "table_name": "stock_predicted",
                    "date": "2026-08-20T00:00:00Z",
                },
            )

        self.assertEqual(response.status_code, 503)
        self.assertEqual(
            response.json()["detail"],
            "Stock prediction could not be loaded",
        )
        db.close.assert_called_once_with()

    def test_stock_prediction_insert_reports_inserted_row(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.execute.return_value.rowcount = 1

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/insert_stock_predicted",
                json={
                    "table_name": "stock_predicted",
                    "date": "2026-08-20T00:00:00Z",
                    "data": [
                        {"security_code": "2330", "pred_pct": 2.5},
                    ],
                },
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(
            response.json(),
            {"status": "ok", "inserted_rows": 1, "skipped_rows": 0},
        )
        db.execute.assert_called_once_with(ANY)
        db.commit.assert_called_once_with()
        db.rollback.assert_not_called()
        db.close.assert_called_once_with()

    def test_stock_prediction_insert_rejects_empty_data(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }

        response = self.client.post(
            "/stock/insert_stock_predicted",
            json={
                "table_name": "stock_predicted",
                "date": "2026-08-20T00:00:00Z",
                "data": [],
            },
        )

        self.assertEqual(response.status_code, 422)

    def test_stock_prediction_insert_reports_database_failure(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.execute.side_effect = SQLAlchemyError("database unavailable")

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/insert_stock_predicted",
                json={
                    "table_name": "stock_predicted",
                    "date": "2026-08-20T00:00:00Z",
                    "data": [
                        {"security_code": "2330", "pred_pct": 2.5},
                    ],
                },
            )

        self.assertEqual(response.status_code, 503)
        self.assertEqual(
            response.json()["detail"],
            "Stock prediction could not be saved",
        )
        db.rollback.assert_called_once_with()
        db.commit.assert_not_called()
        db.close.assert_called_once_with()

    def test_stock_quantitative_count_rejects_invalid_input(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        cases = (
            {
                "table_name": "another_table",
                "date": "2026-08-20T00:00:00Z",
            },
            {
                "table_name": "stock_daily_price",
                "date": "not-a-date",
            },
        )

        for payload in cases:
            with self.subTest(payload=payload):
                response = self.client.post(
                    "/stock/select_stock_quantitative_count",
                    json=payload,
                )

                self.assertEqual(response.status_code, 422)

    def test_stock_quantitative_count_returns_incomplete_count(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        query = db.query.return_value
        query.filter.return_value = query
        query.count.return_value = 37

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/select_stock_quantitative_count",
                json={
                    "table_name": "stock_daily_price",
                    "date": "2026-08-20T00:00:00Z",
                },
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {"count": 37})
        query.count.assert_called_once_with()
        db.close.assert_called_once_with()

    def test_stock_quantitative_count_reports_database_failure(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.query.side_effect = SQLAlchemyError("database unavailable")

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/select_stock_quantitative_count",
                json={
                    "table_name": "stock_daily_price",
                    "date": "2026-08-20T00:00:00Z",
                },
            )

        self.assertEqual(response.status_code, 503)
        self.assertEqual(
            response.json()["detail"],
            "Stock indicator count could not be loaded",
        )
        db.close.assert_called_once_with()

    def test_futures_institutional_query_rejects_invalid_date(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }

        response = self.client.post(
            "/stock/select_futures_institutional",
            json={"date": "not-a-date"},
        )

        self.assertEqual(response.status_code, 422)

    def test_futures_institutional_query_returns_rows(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        result = db.execute.return_value
        result.mappings.return_value.all.return_value = [
            {
                "date": datetime(2026, 8, 20, tzinfo=timezone.utc),
                "product_name": "Taiwan futures",
                "identity_type": "foreign investor",
                "oi_net_qty": 25,
            },
        ]

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/select_futures_institutional",
                json={"date": "2026-08-20"},
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()[0]["oi_net_qty"], 25)
        result.mappings.return_value.all.assert_called_once_with()
        db.close.assert_called_once_with()

    def test_futures_institutional_query_returns_empty_list_when_missing(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.execute.return_value.mappings.return_value.all.return_value = []

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/select_futures_institutional",
                json={"date": "2026-08-20"},
            )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), [])
        db.close.assert_called_once_with()

    def test_futures_institutional_query_reports_database_failure(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin-user-id",
            "app_metadata": {"role": "admin"},
        }
        db = MagicMock()
        db.execute.side_effect = SQLAlchemyError("database unavailable")

        with patch("stock.service_stock.SessionLocal", return_value=db):
            response = self.client.post(
                "/stock/select_futures_institutional",
                json={"date": "2026-08-20"},
            )

        self.assertEqual(response.status_code, 503)
        self.assertEqual(
            response.json()["detail"],
            "Futures institutional data could not be loaded",
        )
        db.close.assert_called_once_with()


if __name__ == "__main__":
    unittest.main()
