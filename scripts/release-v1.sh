#!/usr/bin/env bash
# Freeze v1.0 (D-080): every check, then a release manifest, then (with --tag) the v1.0 tags.
#
#   bash scripts/release-v1.sh            # run every check and write docs/release/v1.0.md
#   bash scripts/release-v1.sh --tag      # the same, then tag v1.0 in both repos and push the tags
#
# Expects the backend repo beside this one (../api, the daftar-api checkout) with its .venv, and
# the settings files it already uses (.env for tests, .env.uat for the smoke test). Prints no
# secret values. Stops at the first failure: nothing is tagged unless every step passed.
#
# Steps:
#   1. Both repos on main, clean, and up to date with origin
#   2. Backend: ruff, the full test suite against the hosted test database
#   3. Agent eval: the 41 golden cases through the whole pipeline with the live models
#   4. Smoke test against the deployed UAT API
#   5. App: flutter analyze, flutter test, release APK and web build with the UAT settings
#   6. docs/release/v1.0.md: commits, model versions, results, APK checksum
#   7. --tag only: annotated v1.0 tags on both repos, pushed
set -euo pipefail

TAG=0
[[ "${1:-}" == "--tag" ]] && TAG=1
APP="$(cd "$(dirname "$0")/.." && pwd)"
API="$(cd "$APP/../api" && pwd)"
PY="$API/.venv/Scripts/python.exe"; [[ -x "$PY" ]] || PY="$API/.venv/bin/python"
MOBILE="$APP/apps/mobile"
LOG="$(mktemp -d)"
API_URL="${API_URL:-https://api.daftar.sugas-aitech.in}"

step() { echo; echo "==> $*"; }
setting() { grep -E "^$2=" "$1" | head -1 | cut -d= -f2- | tr -d '\r"'; }

step "1/7 Both repos on main, clean and up to date"
for repo in "$APP" "$API"; do
  git -C "$repo" fetch -q origin
  [[ "$(git -C "$repo" branch --show-current)" == "main" ]] || { echo "$repo is not on main"; exit 1; }
  # Ignore the files that are deliberately never committed (local notes, example env edits).
  dirty="$(git -C "$repo" status --porcelain --untracked-files=no | grep -v -E 'runapp.txt|uat.example.json' || true)"
  [[ -z "$dirty" ]] || { echo "$repo has uncommitted changes:"; echo "$dirty"; exit 1; }
  [[ "$(git -C "$repo" rev-parse HEAD)" == "$(git -C "$repo" rev-parse origin/main)" ]] \
    || { echo "$repo is not at origin/main: pull first"; exit 1; }
done
APP_SHA="$(git -C "$APP" rev-parse --short HEAD)"; API_SHA="$(git -C "$API" rev-parse --short HEAD)"

step "2/7 Backend lint and full test suite"
(cd "$API" && "$PY" -m ruff check . && "$PY" -m ruff format --check .)
TEST_DATABASE_URL="$(setting "$API/.env" DATABASE_URL)"
(cd "$API" && TEST_DATABASE_URL="$TEST_DATABASE_URL" "$PY" -m pytest -q -p no:warnings) | tee "$LOG/pytest.txt" | tail -2
API_TESTS="$(grep -Eo '[0-9]+ passed' "$LOG/pytest.txt" | tail -1)"

step "3/7 Agent eval: 41 golden cases, live models"
(cd "$API" && "$PY" eval/run_eval.py --cases eval/cases --baseline eval/baseline.json --pause 3 \
  --report "$LOG/eval.json") | tee "$LOG/eval.txt" | tail -8
grep -q "Skipped (provider limits)" "$LOG/eval.txt" && {
  echo "Some cases hit provider limits: re-run them with --only before tagging."; exit 1; }
EVAL="$(python -c "import json,sys;r=json.load(open(sys.argv[1]));print(f\"{sum(x['behaviour_accuracy'] for x in r):.0f}/{len(r)} behaviour\")" "$LOG/eval.json")"

step "4/7 Smoke test against $API_URL"
SUPABASE_ANON_KEY="$(python -c "import json;print(json.load(open('$MOBILE/env/uat.json'))['SUPABASE_ANON_KEY'])")" \
  DAFTAR_ENV=uat bash -c "cd '$API' && '$PY' -m app.smoke --api '$API_URL'"

step "5/7 App: analyze, test, release builds"
(cd "$MOBILE" && flutter analyze && flutter test) | tee "$LOG/flutter.txt" | tail -1
APP_TESTS="$(grep -Eo '\+[0-9]+: All tests passed' "$LOG/flutter.txt" | tr -dc '0-9')"
(cd "$MOBILE" && flutter build apk --release --dart-define-from-file=env/uat.json \
  && flutter build web --release --dart-define-from-file=env/uat.json) | grep -E "Built|Compiling|error" || true
APK="$MOBILE/build/app/outputs/flutter-apk/app-release.apk"
[[ -f "$APK" ]] || { echo "No APK was built"; exit 1; }
APK_SHA="$(sha256sum "$APK" | cut -c1-16)"

step "6/7 Release manifest"
mkdir -p "$APP/docs/release"
cat > "$APP/docs/release/v1.0.md" <<EOF
# Daftar v1.0 (judge build)

Frozen $(date -u +"%Y-%m-%d %H:%M UTC"). After this, critical fixes only.

| | |
|---|---|
| App commit (daftar) | \`$APP_SHA\` |
| Backend commit (daftar-api) | \`$API_SHA\` |
| Reader model | \`$(setting "$API/.env.uat" READER_MODEL)\` |
| Planner and Ask model | \`$(setting "$API/.env.uat" GROQ_MODEL)\` |
| Model provider | $(setting "$API/.env.uat" MODEL_PROVIDER), fallback $(setting "$API/.env.uat" FALLBACK_PROVIDER) |
| Backend tests | $API_TESTS |
| App tests | $APP_TESTS passed |
| Agent eval (41 golden cases, live models) | $EVAL |
| Smoke test on $API_URL | passed |
| Android APK (release, UAT settings) | sha256 \`$APK_SHA…\` |

The judge environment runs these commits with these model IDs. Keep \`READER_MODEL\`,
\`GROQ_MODEL\` and the fallback models in \`secrets/api.env\` exactly as above until the Grand
Finale (6 May 2027).
EOF
echo "Wrote docs/release/v1.0.md"

if [[ $TAG -eq 1 ]]; then
  step "7/7 Tag v1.0 in both repos"
  git -C "$APP" add docs/release/v1.0.md
  git -C "$APP" commit -q -m "Release manifest for v1.0"
  git -C "$APP" push -q origin main
  for repo in "$APP" "$API"; do
    git -C "$repo" tag -a v1.0 -m "Daftar v1.0: judge build, frozen $(date -u +%Y-%m-%d)"
    git -C "$repo" push -q origin v1.0
  done
  echo "Tagged and pushed v1.0 in both repos."
else
  step "7/7 Skipped tagging (run with --tag once you are happy with the manifest)"
fi
echo; echo "All release checks passed."
