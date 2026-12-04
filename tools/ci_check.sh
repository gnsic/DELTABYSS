#!/usr/bin/env bash
# Full verification. Same command in Claude Code cloud sessions and in CI.
#   1. Godot import (registers class_name scripts, creates .uid files) + log scan
#   2. Compile every project .gd file with --check-only (catches errors in
#      scripts that no scene loads yet)
#   3. GUT unit tests + "at least one test ran and none failed" check (JUnit report)
#   4. Smoke run: main scene for 120 frames, scanned for errors
#   5. Repository hygiene: generated .uid/.import/.translation files must be
#      committed (a warning locally, a failure in CI)
# Exit code 0 = everything passed. Takes ~15 s today; give it a generous timeout.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="$ROOT/tools/godot.sh"
REPORTS="$ROOT/reports"
mkdir -p "$REPORTS"
touch "$REPORTS/.gdignore"   # keep logs and screenshots out of Godot's import
rm -f "$REPORTS"/*.log "$REPORTS"/gut-junit.xml
failed=0

step() { printf '\n==> %s\n' "$*"; }
bad()  { echo "FAIL: $*"; failed=1; }

# Lines that mean a script is broken. GUT's own addon lines are ignored.
ERROR_PATTERN='SCRIPT ERROR|Parse Error|Compile Error|Failed to load script|Failed loading resource|ERROR: .*res://'
scan_log() {
	local log="$1" label="$2" hits
	hits="$(grep -E "$ERROR_PATTERN" "$log" | grep -v 'res://addons/gut/' || true)"
	if [ -n "$hits" ]; then
		echo "$hits" | head -n 40
		bad "$label: errors found (full log: ${log#"$ROOT"/})"
	else
		echo "ok: $label"
	fi
}

step "1/5 Godot import"
timeout 300 "$GODOT" --headless --path "$ROOT" --import >"$REPORTS/import.log" 2>&1
code=$?
[ $code -eq 0 ] || bad "import exited with $code"
scan_log "$REPORTS/import.log" "import"

step "2/5 Script compile check (--check-only, every .gd outside addons/)"
checked=0; broken=0
while IFS= read -r -d '' f; do
	rel="${f#"$ROOT"/}"
	checked=$((checked + 1))
	if ! timeout 60 "$GODOT" --headless --path "$ROOT" --check-only -s "res://$rel" >"$REPORTS/check_one.log" 2>&1; then
		broken=$((broken + 1))
		echo "--- $rel"
		grep -E 'SCRIPT ERROR|Parse Error|ERROR|at: ' "$REPORTS/check_one.log" | head -n 6
	fi
done < <(find "$ROOT" -name '*.gd' -not -path "$ROOT/addons/*" -not -path "$ROOT/.godot/*" -not -path "$ROOT/build/*" -print0 | sort -z)
rm -f "$REPORTS/check_one.log"
echo "checked $checked scripts, $broken with errors"
[ $broken -eq 0 ] || bad "$broken script(s) do not compile"

step "3/5 GUT unit tests"
timeout 600 "$GODOT" --headless --path "$ROOT" -s res://addons/gut/gut_cmdln.gd >"$REPORTS/gut.log" 2>&1
code=$?
grep -E '^(Totals|Scripts|Tests|Passing|Failing|Pending|Asserts|Time)|\[Failed\]|FAILED|Failed|---- ' "$REPORTS/gut.log" | tail -n 40
[ $code -eq 0 ] || bad "GUT exited with $code"
python3 - "$REPORTS/gut-junit.xml" <<'PY' || failed=1
import sys, xml.etree.ElementTree as ET
path = sys.argv[1]
try:
    root = ET.parse(path).getroot()
except Exception as e:
    print(f"FAIL: no readable JUnit report at reports/gut-junit.xml ({e})"); sys.exit(1)
tests = int(root.get("tests", 0)); fails = int(root.get("failures", 0))
errors = int(root.get("errors", 0)) if root.get("errors") else 0
print(f"junit: tests={tests} failures={fails} errors={errors}")
if tests == 0:
    print("FAIL: zero tests ran (wrong test dir or import missing?)"); sys.exit(1)
if fails or errors:
    print("FAIL: failing tests"); sys.exit(1)
PY
scan_log "$REPORTS/gut.log" "tests"

step "4/5 Smoke run (main scene, 120 frames)"
timeout 120 "$GODOT" --headless --path "$ROOT" --quit-after 120 >"$REPORTS/smoke.log" 2>&1
code=$?
[ $code -eq 0 ] || bad "smoke run exited with $code"
scan_log "$REPORTS/smoke.log" "smoke run"

step "5/5 Repository hygiene"
# .translation: the import of text/texts.csv. Without it, a fresh checkout logs
# errors before the first import, because project.godot loads it (decision 0008).
untracked="$(git -C "$ROOT" status --porcelain --untracked-files=all -- '*.uid' '*.import' '*.translation' 2>/dev/null | grep '^??' || true)"
if [ -z "$untracked" ]; then
	echo "ok: hygiene"
elif [ "${GITHUB_ACTIONS:-}" = "true" ]; then
	echo "$untracked"
	bad "these generated files are not committed (run tools/ci_check.sh locally and commit them)"
else
	echo "Note: Godot generated these files; commit them with your change:"
	echo "$untracked"
	echo "ok: hygiene (with note)"
fi

echo
if [ $failed -eq 0 ]; then
	echo "ALL CHECKS PASSED"
else
	echo "CHECKS FAILED"
fi
exit $failed
