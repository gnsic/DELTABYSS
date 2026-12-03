#!/usr/bin/env bash
# Copies the pinned Godot editor and its web export templates into a release of
# THIS repository (tag "godot-<version>"). Runs in GitHub Actions
# (.github/workflows/mirror-godot.yml); needs GH_TOKEN with contents:write.
# Why: Claude Code cloud sessions can block downloads from repositories that are
# not attached to the session; our own repository is always reachable.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/tools/GODOT_VERSION")"
EXPECTED_SHA512="$(tr -d '[:space:]' < "$ROOT/tools/GODOT_SHA512")"
TEMPLATES_SHA512="$(tr -d '[:space:]' < "$ROOT/tools/GODOT_TEMPLATES_SHA512")"
TAG="godot-${VERSION}"
REPO="${GITHUB_REPOSITORY:?GITHUB_REPOSITORY not set}"
OFFICIAL="https://github.com/godotengine/godot/releases/download/${VERSION}"
ZIP_NAME="Godot_v${VERSION}_linux.x86_64.zip"
TPZ_NAME="Godot_v${VERSION}_export_templates.tpz"
WEB_ZIP_NAME="godot-web-templates-${VERSION}.zip"

if gh release view "$TAG" -R "$REPO" >/dev/null 2>&1; then
	echo "Release $TAG already exists; nothing to do."
	exit 0
fi

work="$(mktemp -d)"
cd "$work"
curl -fsSL --retry 3 -o "$ZIP_NAME" "$OFFICIAL/$ZIP_NAME"
actual="$(sha512sum "$ZIP_NAME" | cut -d' ' -f1)"
[ "$actual" = "$EXPECTED_SHA512" ] || { echo "SHA-512 mismatch: $actual"; exit 1; }

curl -fsSL --retry 3 -o templates.tpz "$OFFICIAL/$TPZ_NAME"
actual="$(sha512sum templates.tpz | cut -d' ' -f1)"
[ "$actual" = "$TEMPLATES_SHA512" ] || { echo "SHA-512 mismatch for $TPZ_NAME: $actual"; exit 1; }
unzip -q templates.tpz 'templates/web_nothreads_*' 'templates/version.txt' -d x
(cd x/templates && zip -q -9 "$work/$WEB_ZIP_NAME" web_nothreads_debug.zip web_nothreads_release.zip version.txt)

gh release create "$TAG" -R "$REPO" --latest=false \
	--title "Godot ${VERSION} (geliştirme aracı aynası)" \
	--notes "Bu sürüm oyunun kendisi değildir. Claude Code bulut oturumlarının ve CI'ın Godot'u indirebilmesi için resmî Godot ${VERSION} Linux editörünün ve web export şablonlarının kopyasıdır. Kaynak: ${OFFICIAL}" \
	"$ZIP_NAME" "$WEB_ZIP_NAME"
echo "Created release $TAG"
