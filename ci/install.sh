#!/usr/bin/env bash
set -euo pipefail
cd "$CM_BUILD_DIR"
mkdir -p build
touch build/.gdignore
work=$(mktemp -d "$TMPDIR/mint-godot.XXXXXX")
cd "$work"
base=https://github.com/godotengine/godot-builds/releases/download/4.8-stable
fetch() {
  curl --fail --location --retry 4 --retry-delay 4 --output "$1" "$base/$1"
  printf '%s  %s\n' "$2" "$1" | shasum -a 512 --check
}
fetch Godot_v4.8-stable_macos.arm64.zip 3df1db4f3b3ecfaf9d759166e3129881a3cf88e3c2ad9190cbd6d7831c42826aa13aa468e71d83c27368c6fabd0f5689b6902ce3ce350e60a04ac081ae8991b5
fetch Godot_v4.8-stable_export_templates.tpz 1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307
ditto -x -k Godot_v4.8-stable_macos.arm64.zip "$work/tools"
editor=$(find "$work/tools" -type f -path '*/Contents/MacOS/Godot' -print -quit)
test -n "$editor"
chmod +x "$editor"
"$editor" --headless --version
dest="$HOME/Library/Application Support/Godot/export_templates/4.8.stable"
mkdir -p "$dest"
unzip -p Godot_v4.8-stable_export_templates.tpz templates/ios.zip > "$dest/ios.zip"
unzip -tq "$dest/ios.zip"
printf 'GODOT_BIN=%s\n' "$editor" >> "$CM_ENV"
