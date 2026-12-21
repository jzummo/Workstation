import json
import tempfile
import threading
import unittest
from datetime import datetime
from http.client import HTTPConnection
from pathlib import Path
from unittest.mock import patch

from dashboard import Handler, HTTPServer, PAGES, ROOT, Store, add_interval, launch


class StorageTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.folder = Path(tmp.name)
        self.store = Store(self.folder)

    def test_recovery(self):
        path = self.folder / "todos.json"
        path.write_text("broken")
        self.assertEqual(self.store.read("todos"), [])
        self.assertEqual(next(self.folder.glob("*.bak")).read_text(), "broken")

    def test_preserve_previous_save(self):
        tasks = [{"text": "Walk", "done": False}]
        self.store.write("todos", tasks)
        with patch("storage.os.replace", side_effect=OSError), self.assertRaises(OSError):
            self.store.write("todos", [])
        self.assertEqual(Store(self.folder).read("todos"), tasks)

    def test_midnight(self):
        days = {}
        add_interval(days, datetime(2025, 1, 1, 23, 59).timestamp(),
                     datetime(2025, 1, 2, 0, 2).timestamp())
        self.assertEqual(days, {"2025-01-01": 60, "2025-01-02": 120})

    def test_projects(self):
        projects = json.loads((ROOT / "examples/projects.example.json").read_text())
        self.store.write("projects", projects)
        for key, value in (("path", "relative"), ("status", "unknown"), ("obsidian_uri", "https://example.org")):
            with self.assertRaises(ValueError):
                self.store.write("projects", [{**projects[0], key: value}])
        self.assertEqual(self.store.read("projects"), projects)

    @patch("dashboard.subprocess.run")
    def test_launch(self, run):
        projects = [{"path": str(self.folder)}]
        launch(projects, {"index": 0, "app": "finder"})
        run.assert_called_once_with(["/usr/bin/open", str(self.folder)], check=True)
        with self.assertRaises(ValueError):
            launch(projects, {"index": -1, "app": "finder"})

    @patch("dashboard.subprocess.run")
    def test_webpage(self, run):
        project = {"name": "Sample", "status": "Active", "path": "/missing"}
        action = {"index": 0, "app": "webpage"}
        with self.assertRaises(ValueError):
            launch([project], action)
        for url in ("file:///tmp", "javascript:alert(1)", "https://", "http://a:bad", "https://user@example.org"):
            with self.assertRaises(ValueError):
                self.store.write("projects", [dict(project, webpage=url)])
        run.assert_not_called()
        url = "https://example.com/path?a=1&b=2#details"
        self.store.write("projects", [dict(project, webpage=url)])
        launch(self.store.read("projects"), action)
        run.assert_called_once_with(["/usr/bin/open", url], check=True)
        self.store.write("projects", [dict(project, webpage="")])

    @patch("dashboard.subprocess.run")
    def test_claude(self, run):
        from urllib.parse import parse_qs, urlsplit

        folder = self.folder / "Demo & Test #1"
        folder.mkdir()
        launch([{"path": str(folder)}], {"index": 0, "app": "claude"})
        command = run.call_args.args[0]
        self.assertEqual(command[:-1], ["/usr/bin/open", "-a", "Claude"])
        self.assertTrue(command[-1].startswith("claude://code/new?"))
        self.assertEqual(parse_qs(urlsplit(command[-1]).query), {"folder": [str(folder)]})



class WebTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        server = HTTPServer(("127.0.0.1", 0), Handler)
        server.store = Store(tmp.name)
        self.port = server.server_port
        self.addCleanup(server.server_close)
        threading.Thread(target=server.serve_forever, daemon=True).start()
        self.addCleanup(server.shutdown)

    def request(self, path, status=200, method="GET", headers=None, body=None):
        conn = HTTPConnection("127.0.0.1", self.port, timeout=5)
        try:
            conn.request(method, path, body, headers or {})
            response = conn.getresponse()
            payload = response.read()
            self.assertEqual(response.status, status, payload)
            return payload
        finally:
            conn.close()

    def test_pages(self):
        for path in PAGES:
            self.assertIn(b"Workstation", self.request(path))
        self.request("/static/styles.css")
        self.request("/data/projects.json", 404)

    def test_access(self):
        self.request("/api/open", 404)
        self.request("/api/open", 403, "POST")
        self.request("/api/state", 403, headers={"Host": "example.org"})
        self.request("/api/todos", 403, "POST", {"Origin": "https://example.org", "X-Workstation": "1"})

    def test_widget(self):
        headers = {"X-Workstation": "1"}
        self.request("/api/todos", 400, "POST", headers, "invalid")
        tasks = [{"text": "Send draft", "done": True}]
        self.request("/api/todos", 200, "POST", headers, json.dumps(tasks))
        self.request("/api/timer/start", 200, "POST", headers)
        state = json.loads(self.request("/api/state"))
        self.assertEqual(state["todos"], tasks)
        self.assertTrue(state["timer"]["running_since"])
        stopped = json.loads(self.request("/api/timer/stop", 200, "POST", headers))
        self.assertIsNone(stopped["running_since"])
