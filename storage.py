"""Validate and atomically replace local dashboard files."""

import json
import os
import tempfile
import time
from datetime import date
from pathlib import Path
from urllib.parse import urlsplit

FILES = {"projects": "projects.json", "todos": "todos.json", "timer": "timelog.json"}


def valid_webpage(url):
    if not url or "\\" in url or any(c.isspace() or ord(c) < 32 or ord(c) == 127 for c in url):
        return False
    try:
        parts = urlsplit(url)
        return (parts.scheme in ("http", "https") and bool(parts.hostname)
                and parts.username is None and parts.port != 0)
    except ValueError:
        return False


def valid(key, data):
    if key == "timer":
        if not isinstance(data, dict) or not isinstance(data.get("days"), dict):
            return False
        start = data.get("running_since")
        if start is not None and not (type(start) in (int, float) and 0 < start <= time.time() + 86400):
            return False
        return all(date.fromisoformat(day).isoformat() == day and
                   type(seconds) in (int, float) and 0 <= seconds < 1e10
                   for day, seconds in data["days"].items())
    if not isinstance(data, list):
        return False
    for item in data:
        if not isinstance(item, dict):
            return False
        if key == "todos":
            if not isinstance(item.get("text"), str) or not item["text"].strip() or type(item.get("done")) is not bool:
                return False
            continue
        if not all(isinstance(v, str) and "\0" not in v for v in item.values()):
            return False
        if not item.get("name", "").strip() or item.get("status") not in ("Active", "Paused", "Done"):
            return False
        if not item.get("path", "").startswith("/"):
            return False
        if item.get("webpage") and not valid_webpage(item["webpage"]):
            return False
        uri = item.get("obsidian_uri")
        if uri and not uri.startswith("obsidian://open?"):
            return False
    return True


class Store:
    def __init__(self, directory):
        self.directory = Path(directory)
        self.directory.mkdir(parents=True, exist_ok=True)
        for key in FILES:
            self.read(key)

    def read(self, key):
        path = self.directory / FILES[key]
        if path.exists():
            try:
                data = json.loads(path.read_text(encoding="utf-8"))
                if valid(key, data):
                    return data
            except (ValueError, RecursionError):
                pass
            backup = path.with_name(f"{path.name}.{time.time_ns()}.bak")
            path.rename(backup)
            print(f"Invalid data preserved in {backup}", flush=True)
        return self.write(key, {"days": {}, "running_since": None} if key == "timer" else [])

    def write(self, key, data):
        if not valid(key, data):
            raise ValueError("Check the data, absolute folder path and optional obsidian://open? link.")
        payload = json.dumps(data, indent=2, allow_nan=False).encode()
        with tempfile.NamedTemporaryFile(dir=self.directory, delete=False) as tmp:
            try:
                tmp.write(payload)
                tmp.close()
                os.replace(tmp.name, self.directory / FILES[key])
            finally:
                Path(tmp.name).unlink(missing_ok=True)
        return data
