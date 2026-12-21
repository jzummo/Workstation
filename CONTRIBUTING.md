# Contributing to Workstation

Use Python 3.10 or newer. No package installation is necessary.

- Run `python3 -m unittest discover -s tests` from the repository root. Tests bind temporary loopback ports and use isolated files.
- Run `for file in static/*.js; do node --check "$file" || exit 1; done` with Node.js to check browser script syntax.
- Start a separate instance with `python3 dashboard.py --port 8766 --data-dir "$(mktemp -d)"`. Try editing a project, checking a task and stopping a timer. Restart with the same directory to check persistence.
- For widget changes, test in Übersicht with the same port. Confirm task and timer actions reach the browser after refreshing.

Use imperative commit subjects such as `Handle sessions across midnight`. Explain the user-visible change, link relevant issues and list your checks in the pull request. Include screenshots with fictional data for visual changes. Keep real records and local configuration out of commits.
