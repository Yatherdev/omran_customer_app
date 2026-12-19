#!/usr/bin/env bash
# Runs analyze, format check and tests for the app.
# Usage: tools/check.sh [analyze|format|test|all]   (default: all)
set -euo pipefail
cd "$(dirname "$0")/.."

STEP="${1:-all}"

case "$STEP" in
  # --no-fatal-infos: التحذيرات والأخطاء بتوقف البوابة، لكن ملاحظات
  # الـdeprecation (زي Share وscale) بتفضل ظاهرة من غير ما تفشّل الـCI.
  analyze) flutter analyze --no-pub --no-fatal-infos ;;
  format)  dart format --set-exit-if-changed . ;;
  test)    flutter test --no-pub ;;
  all)
    flutter analyze --no-pub --no-fatal-infos
    dart format --set-exit-if-changed .
    flutter test --no-pub
    ;;
  *) echo "unknown step: $STEP" >&2; exit 1 ;;
esac
