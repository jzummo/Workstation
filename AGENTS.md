# Repository Guidelines

## Project structure

Workstation is a standalone SwiftUI app. Keep launch, navigation and shared state in `macos/Workstation.swift`. Project cards and editing live in `macos/Projects.swift`. Timer, activity and task views are in `macos/Activity.swift`. Keep persistence, date calculations and validation in `macos/Models.swift`.

## Build and test

Use `make build` to compile and sign a local app in `build/`. Run `make test` for isolated model tests and `make run` for manual checks. The app reads the current user's Application Support folder. Avoid modifying personal records while testing. Use a separate account for manual checks with fictional projects.

## Style and compatibility

Use four spaces in Swift, UpperCamelCase for types and lowerCamelCase for functions and local variables. Preserve existing JSON keys, including `next_step`, `obsidian_uri` and `running_since`. Keep the stored status `Done` compatible with the Complete label. Write files atomically and preserve unreadable data.

## Contributions

Add tests in `tests/ModelTests.swift` for persistence and timer changes. Use examples from `examples/` when testing project imports. Avoid committing private paths, generated app bundles or real records. Use concise imperative commit subjects. Describe the behavior, checks and related issues in pull requests. Include screenshots with fictional data for visual changes.
