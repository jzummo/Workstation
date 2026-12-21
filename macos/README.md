# Build Workstation

Run these commands from the root of the clone on macOS with Xcode Command Line Tools installed.

| Command | Result |
| --- | --- |
| `make build` | Compile Swift, render the goblin icon, and sign and verify `build/Workstation.app` locally. |
| `make run` | Build and launch the app from the clone. |
| `make install` | Build and copy to `/Applications`. For a per-user install use `make install PREFIX="$HOME/Applications"`. |
| `make test` | Run model and persistence tests using temporary files. |

Quit Workstation before rebuilding. The installer refuses to overwrite an existing installation. Move that copy aside before installing an update. Your records are stored separately in Application Support.

The build targets the Mac running the compiler. The signature is ad hoc for local use. Public distribution requires separate signing and notarization.
