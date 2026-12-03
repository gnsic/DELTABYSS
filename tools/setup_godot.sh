#!/usr/bin/env bash
# Installs the pinned Godot editor (tools/GODOT_VERSION) for headless use. Idempotent.
#
#   tools/setup_godot.sh                  # editor binary only (tests)
#   tools/setup_godot.sh --web-templates  # + web export templates (CI web build)
#
# Download order (first that works wins):
#   1. Official release: github.com/godotengine/godot/releases
#   2. This repo's mirror release "godot-<version>" (created by .github/workflows/mirror-godot.yml).
#      Claude Code cloud sessions may get HTTP 403 for repositories that are not attached
#      to the session, so the mirror in our own repo is the fallback.
# The editor zip is verified against tools/GODOT_SHA512 (official SHA512-SUMS.txt).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/tools/GODOT_VERSION")"          # e.g. 4.7.2-stable
EXPECTED_SHA512="$(tr -d '[:space:]' < "$ROOT/tools/GODOT_SHA512")"
BASE_DIR="${DELTABYSS_GODOT_HOME:-$HOME/.local/share/deltabyss-godot}"
BIN_DIR="$BASE_DIR/$VERSION"
BIN="$BIN_DIR/godot"
ZIP_NAME="Godot_v${VERSION}_linux.x86_64.zip"
WEB_ZIP_NAME="godot-web-templates-${VERSION}.zip"
TPZ_NAME="Godot_v${VERSION}_export_templates.tpz"
OFFICIAL="https://github.com/godotengine/godot/releases/download/${VERSION}"
MIRROR_TAG="godot-${VERSION}"
TEMPLATE_DIR="$HOME/.local/share/godot/export_templates/${VERSION/-/.}"   # 4.7.2.stable

log() { echo "[setup_godot] $*" >&2; }

repo_slug() {
	if [ -n "${DELTABYSS_REPO:-}" ]; then echo "$DELTABYSS_REPO"; return; fi
	if [ -n "${GITHUB_REPOSITORY:-}" ]; then echo "$GITHUB_REPOSITORY"; return; fi
	local url
	url="$(git -C "$ROOT" remote get-url origin 2>/dev/null || true)"
	echo "$url" | sed -E 's#\.git$##; s#.*[/:]([^/]+/[^/]+)$#\1#'
}

# fetch <file name> <official url or ""> <output path>
fetch() {
	local name="$1" official_url="$2" out="$3" repo
	repo="$(repo_slug)"
	if [ -n "$official_url" ] && curl -fsSL --retry 2 --connect-timeout 20 -o "$out" "$official_url"; then
		log "downloaded $name (official)"; return 0
	fi
	if [ -n "$repo" ]; then
		if curl -fsSL --retry 2 --connect-timeout 20 -o "$out" \
			"https://github.com/${repo}/releases/download/${MIRROR_TAG}/${name}"; then
			log "downloaded $name (mirror ${repo}@${MIRROR_TAG})"; return 0
		fi
		if command -v gh >/dev/null 2>&1 && \
			gh release download "$MIRROR_TAG" -R "$repo" -p "$name" -O "$out" --clobber >/dev/null 2>&1; then
			log "downloaded $name (mirror via gh)"; return 0
		fi
	fi
	log "FAILED to download $name (official and mirror). See CLAUDE.md > 'Godot kurulamazsa'."
	return 1
}

install_editor() {
	if [ -x "$BIN" ] && "$BIN" --headless --version >/dev/null 2>&1; then
		log "Godot $VERSION already installed: $BIN"; return 0
	fi
	local tmp; tmp="$(mktemp -d)"
	fetch "$ZIP_NAME" "$OFFICIAL/$ZIP_NAME" "$tmp/godot.zip"
	local actual; actual="$(sha512sum "$tmp/godot.zip" | cut -d' ' -f1)"
	if [ "$actual" != "$EXPECTED_SHA512" ]; then
		log "SHA-512 mismatch for $ZIP_NAME (got $actual)"; rm -rf "$tmp"; return 1
	fi
	mkdir -p "$BIN_DIR"
	unzip -q -o "$tmp/godot.zip" -d "$tmp/x"
	mv "$tmp/x/Godot_v${VERSION}_linux.x86_64" "$BIN"
	chmod +x "$BIN"
	rm -rf "$tmp"
	log "installed $("$BIN" --headless --version 2>/dev/null | tail -1) -> $BIN"
}

install_web_templates() {
	if [ -f "$TEMPLATE_DIR/web_nothreads_release.zip" ] && [ -f "$TEMPLATE_DIR/web_nothreads_debug.zip" ]; then
		log "web templates already installed: $TEMPLATE_DIR"; return 0
	fi
	local tmp; tmp="$(mktemp -d)"
	mkdir -p "$TEMPLATE_DIR"
	# Small mirror zip first (only web templates); the official .tpz is ~1.3 GB.
	if fetch "$WEB_ZIP_NAME" "" "$tmp/web.zip" 2>/dev/null; then
		unzip -q -o "$tmp/web.zip" -d "$TEMPLATE_DIR"
	else
		fetch "$TPZ_NAME" "$OFFICIAL/$TPZ_NAME" "$tmp/templates.tpz"
		unzip -q -o "$tmp/templates.tpz" 'templates/web_nothreads_*' 'templates/version.txt' -d "$tmp/x"
		cp "$tmp"/x/templates/* "$TEMPLATE_DIR/"
	fi
	rm -rf "$tmp"
	log "web templates installed: $TEMPLATE_DIR"
}

install_editor
if [ "${1:-}" = "--web-templates" ]; then
	install_web_templates
fi
