#!/usr/bin/env bash
# Runs analyze, format check and tests across all workspace members.
# Usage: tools/check.sh [analyze|format|test|all]   (default: all)
set -euo pipefail
cd "$(dirname "$0")/.."

MEMBERS="apps/customer packages/omran_core packages/omran_ui packages/omran_data"
STEP="${1:-all}"

run_step() {
  local step="$1"; shift
  echo "== $step =="
  for dir in $MEMBERS; do
    echo "-- $dir"
    (cd "$dir" && "$@")
  done
}

case "$STEP" in
  analyze) run_step analyze flutter analyze --no-pub ;;
  format)  run_step format dart format --set-exit-if-changed . ;;
  test)
    for dir in $MEMBERS; do
      if [ -d "$dir/test" ]; then
        echo "-- $dir"
        (cd "$dir" && flutter test --no-pub)
      fi
    done
    ;;
  all)
    run_step analyze flutter analyze --no-pub
    run_step format dart format --set-exit-if-changed .
    "$0" test
    ;;
  *) echo "unknown step: $STEP" >&2; exit 1 ;;
esac
