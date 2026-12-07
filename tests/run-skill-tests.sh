#!/usr/bin/env bash
# Run omnipowers skill tests. Content checks are free; --integration also runs
# tests that invoke a real agent (COSTS API).
#   run-skill-tests.sh [--integration] [--test test-<name>.sh]
set -uo pipefail
unset CDPATH

DIR="$(cd "$(dirname "$0")" && pwd)"
export OMNIPOWERS_ROOT; OMNIPOWERS_ROOT="$(cd "$DIR/.." && pwd)"
export OMNIPOWERS_INTEGRATION=0
only=""

while [ $# -gt 0 ]; do
  case "$1" in
    --integration) OMNIPOWERS_INTEGRATION=1 ;;
    --test)
      [ $# -ge 2 ] && [ -n "${2:-}" ] || { echo "missing value for --test" >&2; exit 2; }
      only="$2"; shift ;;
    *) echo "unknown arg: $1" >&2; exit 2 ;;
  esac
  shift
done

if [ "$OMNIPOWERS_INTEGRATION" = 1 ] && ! command -v claude >/dev/null 2>&1; then
  echo "[skip] --integration requested, but 'claude' CLI is not on PATH; running content tests only" >&2
  OMNIPOWERS_INTEGRATION=0
fi

fail=0; ran=0
for t in "$DIR"/test-*.sh; do
  [ -e "$t" ] || continue
  [ "$(basename "$t")" = "test-helpers.sh" ] && continue
  [ -n "$only" ] && [ "$(basename "$t")" != "$only" ] && continue
  ran=$((ran + 1))
  bash "$t" || fail=1
  echo
done

[ "$ran" -gt 0 ] || { echo "no tests matched"; exit 2; }
if [ "$fail" = 0 ]; then echo "ALL SKILL TESTS PASSED"; else echo "SOME SKILL TESTS FAILED"; exit 1; fi
