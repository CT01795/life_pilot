import os
import unittest
from concurrent.futures import ThreadPoolExecutor
from threading import Barrier
from unittest.mock import MagicMock, patch

os.environ.setdefault("DB_URL", "sqlite:///:memory:")

from fastapi import HTTPException
from fastapi.testclient import TestClient
from app import app
from security.supabase_auth import require_supabase_user
from stock import published_database as database
from stock import service_stock as stock


class PublishedStockTest(unittest.TestCase):
    def setUp(self):
        app.dependency_overrides.clear()
        database.published_session_factory.cache_clear()
        self.client = TestClient(app)

    def tearDown(self):
        app.dependency_overrides.clear()
        database.published_session_factory.cache_clear()

    def admin(self):
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "admin", "app_metadata": {"role": "admin"},
        }
        grant = patch("security.supabase_auth._stock_access_granted", return_value=True)
        grant.start()
        self.addCleanup(grant.stop)

    def test_requires_authenticated_admin(self):
        body = {"date": "2026-12-02", "target": "published"}
        self.assertEqual(self.client.post("/published/stock/selected_date_status", json=body).status_code, 401)
        app.dependency_overrides[require_supabase_user] = lambda: {
            "id": "user", "app_metadata": {"role": "user"},
        }
        self.assertEqual(self.client.post("/published/stock/selected_date_status", json=body).status_code, 403)

    def test_missing_connection_never_uses_training_database(self):
        self.admin()
        with patch.dict(os.environ, {"PUBLISHED_DB_URL": ""}), patch.object(stock, "TrainingSessionLocal") as training:
            response = self.client.post("/published/stock/reset_selected_date", json={
                "date": "2026-12-02", "target": "published",
            })
            self.assertEqual(response.status_code, 503)
            training.assert_not_called()

    def test_rejects_training_target_and_unexposed_operations(self):
        self.admin()
        response = self.client.post("/published/stock/reset_selected_date", json={
            "date": "2026-12-02", "target": "training",
        })
        self.assertEqual(response.status_code, 422)
        self.assertEqual(self.client.post("/published/stock/update_model").status_code, 404)

    def test_rejects_same_training_connection(self):
        with patch.dict(os.environ, {"PUBLISHED_DB_URL": os.environ["DB_URL"]}):
            with self.assertRaises(HTTPException) as raised:
                database.published_session_factory()
            self.assertEqual(raised.exception.status_code, 503)

    def test_all_seven_operations_use_published_connection(self):
        self.admin()
        cases = [
            ("selected_date_status", "route_selected_date_status", {"date": "2026-12-02", "target": "published"}),
            ("reset_selected_date", "route_reset_selected_date", {"date": "2026-12-02", "target": "published"}),
            ("insert_stock_institutional_batch", "route_insert_stock_institutional_batch", {"table_name": "stock_institutional", "stocks": [{"date": "2026-12-02T00:00:00Z", "stock_no": "2330"}]}),
            ("insert_futures_institutional_batch", "route_insert_futures_institutional_batch", {"table_name": "futures_institutional", "futures": [{"date": "2026-12-02T00:00:00Z", "product_name": "TX", "identity_type": "foreign"}]}),
            ("insert_stock_date_batch", "route_insert_stock_date_batch", {"table_name": "stock_date", "stocks": [{"date": "2026-12-02T00:00:00Z", "type": "technical"}]}),
            ("select_stock_predicted", "route_select_stock_predicted", {"table_name": "stock_predicted", "date": "2026-12-02T00:00:00Z", "exists_only": True}),
            ("insert_stock_predicted", "route_insert_stock_predicted", {"table_name": "stock_predicted", "date": "2026-12-02T00:00:00Z", "data": [{"security_code": "2330"}]}),
        ]
        published = MagicMock(return_value="cloud-session")
        with patch.object(database, "published_session_factory", return_value=published), patch.object(stock, "TrainingSessionLocal") as training:
            for path, operation, body in cases:
                with self.subTest(path=path), patch.object(stock, operation, side_effect=lambda payload: {"session": stock.SessionLocal()}):
                    response = self.client.post("/published/stock/" + path, json=body)
                    self.assertEqual(response.status_code, 200, response.text)
                    self.assertEqual(response.json(), {"session": "cloud-session"})
            training.assert_not_called()
            self.assertEqual(published.call_count, 7)
            stock.SessionLocal()
            training.assert_called_once()

    def test_simultaneous_training_and_publishing_are_isolated(self):
        barrier = Barrier(2)
        training = lambda: "training"
        published = lambda: "published"

        def run_cloud():
            with database.published_database():
                barrier.wait(timeout=5)
                self.assertEqual(database.stock_session(training), "published")
            self.assertEqual(database.stock_session(training), "training")

        def run_local():
            barrier.wait(timeout=5)
            self.assertEqual(database.stock_session(training), "training")

        with patch.object(database, "published_session_factory", return_value=published), ThreadPoolExecutor(max_workers=2) as pool:
            futures = [pool.submit(run_cloud), pool.submit(run_local)]
            for result in futures:
                result.result(timeout=10)

    def test_exception_restores_training_context(self):
        with patch.object(database, "published_session_factory", return_value=lambda: "published"):
            with self.assertRaises(RuntimeError), database.published_database():
                raise RuntimeError("unavailable")
        self.assertEqual(database.stock_session(lambda: "training"), "training")
