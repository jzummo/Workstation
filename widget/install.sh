#!/bin/sh
set -eu
dest="${1:-$HOME/Library/Application Support/Übersicht/widgets}"
if [ ! -d "$dest" ]; then
  echo "Pass your existing Übersicht widgets folder as the first argument." >&2
  exit 1
fi
if [ -e "$dest/Workstation.jsx" ]; then
  echo "Workstation.jsx already exists. Move it before reinstalling." >&2
  exit 1
fi
cp "$(dirname "$0")/dashboard.jsx" "$dest/Workstation.jsx"
