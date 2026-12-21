# Repository Guidelines

## Project structure

- `dashboard.py` serves the browser pages and local API. Keep new routes on the explicit allowlist.
- `storage.py` owns JSON validation and atomic saves. `timer_core.py` splits sessions at local midnight.
- `templates/` contains page markup. `static/` contains shared styles, the request helper and page scripts.
- `widget/dashboard.jsx` is the Übersicht client. Keep its state and write requests compatible with the browser.
- `examples/` generates fictional data. Keep personal data and backups outside commits.

## Development

Run `python3 dashboard.py` from the repository root. The server listens on loopback port 8765. Use `--port` and `--data-dir` for isolated development. No build step is required.

## Style

Use four spaces, snake_case functions and uppercase constants in Python. Use two spaces, camelCase and semicolons in JavaScript and JSX. Keep the runtime dependency-free. Use UTF-8 and two-space indentation for JSON.

## Testing

Run `python3 -m unittest discover -s tests`. Name new files `tests/test_*.py` and methods `test_*`. Mock application launches and use temporary directories. Check browser scripts with `node --check`. See [CONTRIBUTING.md](CONTRIBUTING.md) for manual checks.

## Pull requests

Use short imperative subjects. Describe the change, relevant issues and verification steps. Include fictional screenshots for visible changes. Preserve loopback binding and request validation when editing server behavior.
