#!/usr/bin/env bash
# Builds the Web export into build/web/ with a visible build label.
#   tools/export_web.sh "<build label>"      e.g. "main · a1b2c3d · 2026-12-03 12:00 UTC"
# The label is written to application/config/version of a temporary copy of
# project.godot, so the repository file is restored afterwards.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LABEL="${1:-local · $(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo nogit) · $(date -u '+%Y-%m-%d %H:%M') UTC}"
OUT="$ROOT/build/web"

"$ROOT/tools/setup_godot.sh" --web-templates

cp "$ROOT/project.godot" "$ROOT/.project.godot.bak"
trap 'mv -f "$ROOT/.project.godot.bak" "$ROOT/project.godot"' EXIT
LABEL="$LABEL" python3 - "$ROOT/project.godot" <<'PY'
import os, re, sys
path = sys.argv[1]
label = os.environ["LABEL"].replace('"', "'")
text = open(path, encoding="utf-8").read()
text, n = re.subn(r'^config/version=.*$', f'config/version="{label}"', text, flags=re.M)
if n != 1:
    sys.exit("config/version line not found in project.godot")
open(path, "w", encoding="utf-8").write(text)
PY

rm -rf "$OUT"
mkdir -p "$OUT"
touch "$ROOT/build/.gdignore"   # keep build output out of Godot's import
"$ROOT/tools/godot.sh" --headless --path "$ROOT" --import >/dev/null 2>&1 || true
"$ROOT/tools/godot.sh" --headless --path "$ROOT" --export-release "Web" "$OUT/index.html"
echo "Web build: $OUT ($(du -sh "$OUT" | cut -f1)) label: $LABEL"
