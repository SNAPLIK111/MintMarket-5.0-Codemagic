#!/usr/bin/env bash
set -euo pipefail
cd "$CM_BUILD_DIR"
out="$CM_BUILD_DIR/build/ios"
mkdir -p "$out"
touch build/.gdignore
# Use the standard installed template even if the editor had local overrides.
python3 - <<'PY'
from pathlib import Path
import re
p = Path("export_presets.cfg")
p.write_text(re.sub(r'^custom_template/(debug|release)=.*$',r'custom_template/\1=""',p.read_text(),flags=re.M))
PY
"$GODOT_BIN" --headless --path "$CM_BUILD_DIR" --import 2>&1 | tee build/import.log
"$GODOT_BIN" --headless --path "$CM_BUILD_DIR" --export-release "iOS" "$out/MintMarket.ipa" 2>&1 | tee build/export.log
if grep -E 'SCRIPT ERROR|^ERROR:' build/import.log build/export.log; then exit 1; fi
python3 ci/check.py "$out"
