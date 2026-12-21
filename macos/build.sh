#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
[ "$(uname -s)" = Darwin ] || { echo "Building Workstation.app requires macOS." >&2; exit 1; }
for tool in swiftc swift codesign; do
  command -v "$tool" >/dev/null || { echo "Missing $tool. See macos/README.md." >&2; exit 1; }
done
mkdir -p build
stage=$(mktemp -d "$PWD/build/.workstation.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/Workstation.app"
resources="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$resources"
cp macos/Info.plist "$app/Contents/"
swiftc -O -parse-as-library macos/Models.swift macos/Workstation.swift macos/Projects.swift macos/Activity.swift macos/DesktopWidget.swift -o "$app/Contents/MacOS/Workstation"
swift macos/Icon.swift static/goblin.png "$resources/Workstation.icns"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
if [ -e build/Workstation.app ]; then
  test "$(plutil -extract CFBundleIdentifier raw build/Workstation.app/Contents/Info.plist)" = com.jzummo.Workstation
  mv build/Workstation.app "$stage/previous.app"
fi
mv "$app" build/Workstation.app
echo "Built $PWD/build/Workstation.app"
