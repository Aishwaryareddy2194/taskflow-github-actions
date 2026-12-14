import os
import tempfile
import unittest

# Set a separate test database before importing the Flask application.
_fd, _db = tempfile.mkstemp(prefix="taskflow-test-", suffix=".db")
os.close(_fd)
os.environ["DATABASE_PATH"] = _db
from app import app  # noqa: E402


class TaskFlowTests(unittest.TestCase):
    def setUp(self):
        app.config["TESTING"] = True
        self.client = app.test_client()

    def test_health_endpoint(self):
        response = self.client.get("/health")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.get_json()["status"], "healthy")

    def test_home_page(self):
        response = self.client.get("/")
        self.assertEqual(response.status_code, 200)
        self.assertIn(b"TaskFlow", response.data)


if __name__ == "__main__":
    unittest.main()
