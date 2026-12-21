# <img src="static/mark.svg" width="32" alt=""> Workstation

[![Tests](https://github.com/jzummo/Workstation/actions/workflows/tests.yml/badge.svg)](https://github.com/jzummo/Workstation/actions/workflows/tests.yml)
![Python 3.10+](https://img.shields.io/badge/Python-3.10%2B-3776AB)
![macOS](https://img.shields.io/badge/macOS-222631)
[![MIT](https://img.shields.io/badge/license-MIT-238636)](LICENSE)

Pick up where you left off. Workstation keeps a next action beside each project, opens your tools, and tracks work sessions on your Mac. It runs locally with the Python standard library.

![Workstation showing three fictional projects with status, next action and app shortcuts](screenshots/projects.png)

## Quick start

Install Python 3.10 or newer, then run the following in Terminal.

```sh
git clone https://github.com/jzummo/Workstation.git
cd Workstation
python3 dashboard.py
```

Open [Workstation](http://127.0.0.1:8765) and choose **+ New Project**. Enter a name and an absolute folder path. Run `pwd` inside a project folder to find its path. Add a next action and save.

Keep Terminal open while you work. Press **Ctrl+C** to shut down the server. Stop the timer first if you want to end the session.

## A typical session

1. **Projects** — Click a status badge to cycle through **Active → Paused → Complete → Active**. Each click saves immediately. Open a folder in Finder, VS Code or Terminal. **Open in Claude** requests a Claude Desktop Code session for the saved folder. Add an HTTP or HTTPS URL under **Edit → Webpage** to show **Open in Webpage**, which uses your default browser. Clear the field to hide it. Add an optional `obsidian://open?...` link to jump to notes.
2. **Timer** — Start a session and stop it when you finish. Sessions that cross midnight count toward both days.
3. **To-Do List** — Check off finished tasks, then update the project's next action before switching context.

| [Timer](screenshots/timer.png) | [To-Do List](screenshots/todo.png) |
| --- | --- |
| ![Session timer and activity heatmap](screenshots/timer.png) | ![Task list with one completed item](screenshots/todo.png) |

[View the animated tour](screenshots/tour.gif)

### Try fictional data

Run these commands from the repository root with the server stopped. The demo uses a new directory and fictional paths. Edit a project's folder before trying its shortcuts.

```sh
python3 examples/demo.py data-demo
python3 dashboard.py --data-dir data-demo
```

## Optional desktop widget

Install [Übersicht](https://tracesof.net/uebersicht/) and run `sh widget/install.sh`. If you use a custom widgets folder, pass its quoted path as the first argument. The installer leaves an existing Workstation widget untouched.

Keep the server running. The widget checks the local API every second for all projects, open tasks and today's timer. Click a project’s status badge to cycle through Active, Paused and Complete. You can launch tools, complete tasks and control the timer from your desktop.

## Data and privacy

Workstation creates `projects.json`, `todos.json` and `timelog.json` in the ignored `data/` directory. Back up the directory to keep your workspace. If a file fails validation, Workstation preserves it as a timestamped `.bak` file and initializes an empty replacement.

To change the port or storage location, run:

```sh
python3 dashboard.py --port 9000 --data-dir "$HOME/Workstation Data"
```

Update `API` in the installed widget to match the port. Keep custom data directories outside Git. The local API can launch apps and has no user authentication. Do not expose it through a tunnel or reverse proxy.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for testing and pull requests. Future improvements include optional login startup and a packaged macOS app.

[MIT License](LICENSE)
