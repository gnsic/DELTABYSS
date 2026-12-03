#!/usr/bin/env bash
# Claude Code SessionStart hook (.claude/settings.json).
# In cloud sessions (CLAUDE_CODE_REMOTE=true) it installs the pinned Godot so that
# tools/ci_check.sh works. It never blocks the session: it always exits 0.
# Its output is added to Claude's context, so it stays short.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/tools/GODOT_VERSION" 2>/dev/null)"

if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ] && [ -z "${DELTABYSS_FORCE_SETUP:-}" ]; then
	exit 0
fi

if out="$("$ROOT/tools/setup_godot.sh" 2>&1)"; then
	echo "Godot $VERSION hazır (tools/godot.sh). Doğrulama komutu: tools/ci_check.sh"
else
	echo "UYARI: Godot $VERSION kurulamadı. Son çıktı:"
	echo "$out" | tail -n 4
	echo "CLAUDE.md içindeki 'Godot kurulamazsa' bölümünü uygula."
fi
exit 0
