#!/usr/bin/env bash
# The checks a pull request must pass, run locally (GitHub Actions is off for this repo).
# The backend, its database tests and the agent eval live in the daftar-api repo: run its
# checks there (ruff, pytest; TEST_DATABASE_URL for database tests).
#
#   bash scripts/check.sh
set -euo pipefail

cd "$(dirname "$0")/../apps/mobile"
echo "==> flutter analyze"
flutter analyze
echo "==> flutter test"
flutter test
echo "All app checks passed."
