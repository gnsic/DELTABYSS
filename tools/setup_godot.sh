#!/usr/bin/env bash
# Installs the pinned Godot editor (tools/GODOT_VERSION) for headless use. Idempotent.
#
#   tools/setup_godot.sh                  # editor binary only (tests)
#   tools/setup_godot.sh --web-templates  # + web export templates (web build)
#
# Download order (first that works wins):
#   1. Official release: github.com/godotengine/godot/releases
#   2. This repo's mirror release "godot-<version>" (created by .github/workflows/mirror-godot.yml).
#      Claude Code cloud sessions may get HTTP 403 for repositories that are not attached
#      to the session, so the mirror in our own repo is the fallback.
# Integrity: the editor zip must match tools/GODOT_SHA512 and the official template
# package must match tools/GODOT_TEMPLATES_SHA512 (both from the official SHA512-SUMS.txt).
# The mirror's small web-template zip is built from that verified package by our own workflow.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/tools/GODOT_VERSION")"          # e.g. 4.7.2-stable
EXPECTED_SHA512="$(tr -d '[:space:]' < "$ROOT/tools/GODOT_SHA512")"
TEMPLATES_SHA512="$(tr -d '[:space:]' < "$ROOT/tools/GODOT_TEMPLATES_SHA512")"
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

TMP_DIRS=()
cleanup() { if [ ${#TMP_DIRS[@]} -gt 0 ]; then rm -rf "${TMP_DIRS[@]}"; fi; }
trap cleanup EXIT
new_tmp() { local d; d="$(mktemp -d)"; TMP_DIRS+=("$d"); echo "$d"; }

# Only one installer at a time (the SessionStart hook and tools/godot.sh may race).
mkdir -p "$BASE_DIR"
if command -v flock >/dev/null 2>&1; then
	exec 9>"$BASE_DIR/.install.lock"
	flock -w 600 9 || { log "timed out waiting for another installer"; exit 1; }
fi

repo_slug() {
	if [ -n "${DELTABYSS_REPO:-}" ]; then echo "$DELTABYSS_REPO"; return; fi
	if [ -n "${GITHUB_REPOSITORY:-}" ]; then echo "$GITHUB_REPOSITORY"; return; fi
	local url
	url="$(git -C "$ROOT" remote get-url origin 2>/dev/null || true)"
	echo "$url" | sed -E 's#\.git$##; s#.*[/:]([^/]+/[^/]+)$#\1#'
}

# extract <zip> <destination dir> [member patterns...]  (unzip, or Python if unzip is missing)
extract() {
	local zip="$1" dest="$2"; shift 2
	mkdir -p "$dest"
	if command -v unzip >/dev/null 2>&1; then
		unzip -q -o "$zip" "$@" -d "$dest"
	else
		python3 - "$zip" "$dest" "$@" <<'PY'
import fnmatch, os, sys, zipfile
zip_path, dest, patterns = sys.argv[1], sys.argv[2], sys.argv[3:]
with zipfile.ZipFile(zip_path) as z:
    names = [n for n in z.namelist() if not patterns or any(fnmatch.fnmatch(n, p) for p in patterns)]
    for n in names:
        z.extract(n, dest)
        mode = (z.getinfo(n).external_attr >> 16) & 0o777
        if mode:
            os.chmod(os.path.join(dest, n), mode)
PY
	fi
}

check_sha512() {  # check_sha512 <file> <expected> <label>
	local actual; actual="$(sha512sum "$1" | cut -d' ' -f1)"
	if [ "$actual" != "$2" ]; then
		log "SHA-512 mismatch for $3 (got ${actual:0:16}…)"; return 1
	fi
}

# fetch <file name> <official url or ""> <output path>
fetch() {
	local name="$1" official_url="$2" out="$3" repo
	repo="$(repo_slug)"
	if [ -n "$official_url" ] && curl -fsSL --retry 2 --connect-timeout 20 -o "$out" "$official_url" 2>/dev/null; then
		log "downloaded $name (official)"; return 0
	fi
	if [ -n "$repo" ]; then
		if curl -fsSL --retry 2 --connect-timeout 20 -o "$out" \
			"https://github.com/${repo}/releases/download/${MIRROR_TAG}/${name}" 2>/dev/null; then
			log "downloaded $name (mirror ${repo}@${MIRROR_TAG})"; return 0
		fi
		if command -v gh >/dev/null 2>&1 && \
			gh release download "$MIRROR_TAG" -R "$repo" -p "$name" -O "$out" --clobber >/dev/null 2>&1; then
			log "downloaded $name (mirror via gh)"; return 0
		fi
	fi
	log "FAILED to download $name (official and mirror ${repo:-?}@${MIRROR_TAG}). See CLAUDE.md > 'Godot kurulamazsa'."
	return 1
}

install_editor() {
	if [ -x "$BIN" ] && "$BIN" --headless --version >/dev/null 2>&1; then
		log "Godot $VERSION already installed: $BIN"; return 0
	fi
	local tmp; tmp="$(new_tmp)"
	fetch "$ZIP_NAME" "$OFFICIAL/$ZIP_NAME" "$tmp/godot.zip"
	check_sha512 "$tmp/godot.zip" "$EXPECTED_SHA512" "$ZIP_NAME"
	extract "$tmp/godot.zip" "$tmp/x"
	mkdir -p "$BIN_DIR"
	# Copy next to the target first, then rename: the final step is atomic.
	cp "$tmp/x/Godot_v${VERSION}_linux.x86_64" "$BIN_DIR/.godot.partial"
	chmod +x "$BIN_DIR/.godot.partial"
	mv -f "$BIN_DIR/.godot.partial" "$BIN"
	log "installed $("$BIN" --headless --version 2>/dev/null | tail -1) -> $BIN"
}

install_web_templates() {
	if [ -f "$TEMPLATE_DIR/web_nothreads_release.zip" ] && [ -f "$TEMPLATE_DIR/web_nothreads_debug.zip" ]; then
		log "web templates already installed: $TEMPLATE_DIR"; return 0
	fi
	local tmp; tmp="$(new_tmp)"
	# Small mirror zip first (only the web templates); the official .tpz is ~1.3 GB.
	if fetch "$WEB_ZIP_NAME" "" "$tmp/web.zip" 2>/dev/null; then
		extract "$tmp/web.zip" "$tmp/t"
	else
		fetch "$TPZ_NAME" "$OFFICIAL/$TPZ_NAME" "$tmp/templates.tpz"
		check_sha512 "$tmp/templates.tpz" "$TEMPLATES_SHA512" "$TPZ_NAME"
		extract "$tmp/templates.tpz" "$tmp/x" 'templates/web_nothreads_*' 'templates/version.txt'
		mkdir -p "$tmp/t"
		cp "$tmp"/x/templates/* "$tmp/t/"
	fi
	mkdir -p "$TEMPLATE_DIR"
	cp "$tmp"/t/* "$TEMPLATE_DIR/"
	log "web templates installed: $TEMPLATE_DIR"
}

install_editor
if [ "${1:-}" = "--web-templates" ]; then
	install_web_templates
fi
