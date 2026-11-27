#!/usr/bin/env bash
# Local stand-in for CI while GitHub Actions is switched off (see docs/CI_PLAN.md).
# Run from the repo root before every push:  bash scripts/check.sh
# Needs: uv. Optional: supabase CLI + Docker (database tests), flutter (app checks).
set -euo pipefail
cd "$(dirname "$0")/.."

step() { printf '\n== %s\n' "$1"; }
skip() { printf '   skipped: %s\n' "$1"; }

step "Backend: lint, format, tests"
(
  cd services/api
  uv sync --quiet
  uv run ruff check . ../../eval
  uv run ruff format --check . ../../eval
  uv run pytest -q
)

step "Database: migrations + RLS tests"
if command -v supabase >/dev/null && docker info >/dev/null 2>&1; then
  supabase db start
  supabase db reset --local
  supabase test db
else
  skip "needs the supabase CLI and a running Docker"
fi

step "App: format, analyze, tests"
if [ -f apps/mobile/pubspec.yaml ] && command -v flutter >/dev/null; then
  (cd apps/mobile && flutter pub get && dart format --output=none --set-exit-if-changed lib test \
    && flutter analyze && flutter test)
else
  skip "no Flutter project yet, or flutter not installed"
fi

step "Agent eval (scoring starts once the pipeline exists)"
(cd services/api && uv run python ../../eval/run_eval.py --cases ../../eval/cases --baseline ../../eval/baseline.json)

printf '\nAll checks passed.\n'
