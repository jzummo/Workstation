# <img src="static/goblin.png" width="32" alt=""> Workstation

[![Tests](https://github.com/jzummo/Workstation/actions/workflows/tests.yml/badge.svg)](https://github.com/jzummo/Workstation/actions/workflows/tests.yml)
[![MIT](https://img.shields.io/badge/license-MIT-238636)](LICENSE)

Workstation is a native macOS app for tracking projects, tasks and work sessions. It stores data on your Mac and runs without a browser, Python or a background server.

## Build and install

Use macOS 14 or later and current Xcode Command Line Tools. If needed, run `xcode-select --install` and finish installation first.

```sh
git clone https://github.com/jzummo/Workstation.git
cd Workstation
make install
open /Applications/Workstation.app
```

For a personal install use `make install PREFIX="$HOME/Applications"`. To try the app without installing it, run `make run`. See the [build guide](macos/README.md) for updates and tests.

## Working in the app

- **Projects (⌘1)** — Press ⌘N to add a project. Choose its folder, record the next action and click the status badge to cycle through Active, Paused and Complete.
- **Shortcuts** — Open the folder in Finder, VS Code, Terminal or Claude. Add a webpage or Obsidian URI in Edit to show the corresponding button. External apps must be installed separately.
- **Timer (⌘2)** — Start or stop a session. The activity grid shows daily totals. Hover over a square for details. A running session continues to count elapsed time across app restarts.
- **To-Do List (⌘3)** — Add tasks, check them off and clear completed items.

## Data and upgrades

Choose **Navigate → Show Data Folder** to find `projects.json`, `todos.json` and `timelog.json` under `~/Library/Application Support/Workstation/`. Back up that folder with the app closed. Replacing the app leaves your data in place.

Upgrading from the browser version? Stop the old service and quit Workstation. Copy the three JSON files from the old `data/` folder into the app data folder before opening the new app. Back up both folders first and avoid overwriting existing records. The desktop widget depended on the retired service.

See [CONTRIBUTING.md](CONTRIBUTING.md) and the [MIT license](LICENSE).
