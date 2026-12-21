"""Create fictional data in a new directory for previews."""
import json
import random
import sys
from datetime import date, timedelta
from pathlib import Path

folder = Path(sys.argv[1])
folder.mkdir()
sample = Path(__file__).with_name("projects.example.json")
(folder / "projects.json").write_bytes(sample.read_bytes())
tasks = ["Sketch the trail map", "Check contrast on route markers", "Publish field notes"]
(folder / "todos.json").write_text(json.dumps([
    {"text": text, "done": index == 0} for index, text in enumerate(tasks)
]))
rng = random.Random(21)
days = {(date.today() - timedelta(days=i)).isoformat(): rng.choice([0, 0, 900, 2400, 5400, 8000, 12500])
        for i in range(365)}
(folder / "timelog.json").write_text(json.dumps({"days": days, "running_since": None}))
