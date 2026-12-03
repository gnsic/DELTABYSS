#!/usr/bin/env bash
# Runs the pinned Godot binary. Installs it first if missing.
# Usage: tools/godot.sh --headless --path . <args...>
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/tools/GODOT_VERSION")"
BIN="${GODOT_BIN:-${DELTABYSS_GODOT_HOME:-$HOME/.local/share/deltabyss-godot}/$VERSION/godot}"
if [ ! -x "$BIN" ]; then
	"$ROOT/tools/setup_godot.sh" >&2
fi
exec "$BIN" "$@"
