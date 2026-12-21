"""Workstation local web server."""

import argparse
import json
import subprocess
import time
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from urllib.parse import quote

from storage import FILES, Store, valid_webpage
from timer_core import add_interval

ROOT = Path(__file__).resolve().parent
PAGES = {"/": "projects", "/timer": "timer", "/todo": "todo"}
ASSETS = {"mark.svg", "styles.css", "api.js", "projects.js", "todo.js", "timer.js"}
APPS = {"finder": [], "terminal": ["-a", "Terminal"], "vscode": ["-a", "Visual Studio Code"]}


def page(active):
    links = "".join(
        f'<a href="{path}" class="{"active" if path == active else ""}">{label}</a>'
        for path, label in zip(PAGES, ("Projects", "Timer", "To-Do List"))
    )
    html = (ROOT / "templates" / f"{PAGES[active]}.html").read_text(encoding="utf-8")
    return html.replace("__NAV__", f"<nav><strong>Workstation</strong>{links}</nav>")


def launch(projects, body):
    if not isinstance(body, dict):
        raise ValueError
    index, app = body.get("index"), body.get("app")
    if type(index) is not int or not 0 <= index < len(projects):
        raise ValueError
    project = projects[index]
    if app == "obsidian" and project.get("obsidian_uri"):
        args = [project["obsidian_uri"]]
    elif app == "webpage":
        url = project.get("webpage", "")
        if not valid_webpage(url):
            raise ValueError("Add a valid HTTP or HTTPS webpage in Edit first.")
        args = [url]
    elif app == "claude":
        if not Path(project["path"]).is_dir():
            raise ValueError("Check the project folder in Edit before opening Claude.")
        folder = quote(project["path"], safe="")
        args = ["-a", "Claude", f"claude://code/new?folder={folder}"]
    elif app in APPS and Path(project["path"]).is_dir():
        args = [*APPS[app], project["path"]]
    else:
        raise ValueError("Check the saved folder or Obsidian link.")
    subprocess.run(["/usr/bin/open", *args], check=True)


class Handler(BaseHTTPRequestHandler):
    def reply(self, data, mime="application/json", status=200):
        content = (json.dumps(data) if mime == "application/json" else data).encode()
        self.send_response(status)
        self.send_header("Content-Type", mime + "; charset=utf-8")
        self.send_header("Content-Length", str(len(content)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Frame-Options", "DENY")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Cross-Origin-Resource-Policy", "same-origin")
        self.end_headers()
        self.wfile.write(content)

    def handle_request(self):
        port = self.server.server_port
        host = self.headers.get("Host")
        if host not in (f"localhost:{port}", f"127.0.0.1:{port}"):
            return self.reply("Invalid host", "text/plain", 403)
        origin = self.headers.get("Origin")
        if origin is not None and origin != f"http://{host}":
            return self.reply("Invalid origin", "text/plain", 403)
        try:
            if self.command == "GET":
                return self.get()
            if self.headers.get("X-Workstation") != "1":
                return self.reply("Missing client header", "text/plain", 403)
            size = int(self.headers.get("Content-Length", "0"))
            if not 0 <= size <= 2_000_000:
                raise ValueError
            return self.post(json.loads(self.rfile.read(size)) if size else None)
        except (ValueError, TypeError, RecursionError) as error:
            self.reply(str(error) or "Invalid input", "text/plain", 400)
        except (OSError, subprocess.CalledProcessError):
            self.reply("Check local file permissions and installed apps.", "text/plain", 500)

    do_GET = do_POST = handle_request

    def get(self):
        path = self.path.partition("?")[0]
        if path in PAGES:
            return self.reply(page(path), "text/html")
        if path.startswith("/static/") and path[8:] in ASSETS:
            mime = "text/css" if path.endswith(".css") else "text/javascript"
            if path.endswith(".svg"):
                mime = "image/svg+xml"
            return self.reply((ROOT / path[1:]).read_text(encoding="utf-8"), mime)
        store = self.server.store
        if path == "/api/state":
            return self.reply({key: store.read(key) for key in FILES})
        if path.startswith("/api/") and path[5:] in FILES:
            return self.reply(store.read(path[5:]))
        self.send_error(404)

    def post(self, body):
        store = self.server.store
        if self.path in ("/api/projects", "/api/todos"):
            return self.reply(store.write(self.path[5:], body))
        if self.path == "/api/open":
            launch(store.read("projects"), body)
            return self.reply(True)
        if self.path in ("/api/timer/start", "/api/timer/stop"):
            data = store.read("timer")
            start = data.get("running_since")
            if self.path.endswith("/start") and not start:
                data["running_since"] = time.time()
            elif self.path.endswith("/stop") and start:
                add_interval(data["days"], start, time.time())
                data["running_since"] = None
            return self.reply(store.write("timer", data))
        self.send_error(404)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--data-dir", type=Path, default=ROOT / "data")
    args = parser.parse_args()
    with HTTPServer(("127.0.0.1", args.port), Handler) as server:
        server.store = Store(args.data_dir.expanduser())
        print(f"Workstation running at http://127.0.0.1:{server.server_port}", flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
