#!/usr/bin/env bash
# Shared helpers for omnipowers skill tests.
#
# Content assertions (assert_contains / assert_not_contains / assert_count) read a
# skill's SKILL.md cleanly and case-sensitively (so BCP 14 keywords MUST be uppercase).
# `run_claude` invokes a real agent headless and COSTS API budget — use it only in
# tests gated behind --integration.
set -uo pipefail
unset CDPATH
_git_local_vars="$(git rev-parse --local-env-vars 2>/dev/null || true)"
if [ -n "$_git_local_vars" ]; then
  while IFS= read -r _gv; do
    [ -n "$_gv" ] && unset "$_gv"
  done <<< "$_git_local_vars"
fi
unset _git_local_vars _gv

OMNIPOWERS_ROOT="${OMNIPOWERS_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
PASS=0; FAIL=0

_g(){ [ -t 1 ] && printf '\033[32m%s\033[0m' "$1" || printf '%s' "$1"; }
_r(){ [ -t 1 ] && printf '\033[31m%s\033[0m' "$1" || printf '%s' "$1"; }
ok(){  PASS=$((PASS+1)); printf '  %s %s\n' "$(_g ✓)" "$1"; }
bad(){ FAIL=$((FAIL+1)); printf '  %s %s\n' "$(_r ✗)" "$1"; }

skill_md(){ cat "$OMNIPOWERS_ROOT/skills/${2:-en}/$1/SKILL.md"; }

assert_contains(){     # <text> <regex> <name>
  if printf '%s\n' "$1" | grep -qE -- "$2"; then ok "$3"; else bad "$3 — missing /$2/"; fi; }
assert_not_contains(){ # <text> <regex> <name>
  if printf '%s\n' "$1" | grep -qE -- "$2"; then bad "$3 — present /$2/"; else ok "$3"; fi; }
assert_count(){        # <text> <regex> <n> <name>
  local c=0
  if [ -n "$1" ]; then c=$(printf '%s\n' "$1" | grep -cE -- "$2" || true); fi
  [ "$c" = "$3" ] && ok "$4 ($c)" || bad "$4 — want $3 got $c"; }

# run_claude <prompt> [extra args] — headless agent run; COSTS API. Returns its output.
run_claude(){
  command -v claude >/dev/null 2>&1 || { echo "[skip] claude not on PATH" >&2; return 127; }
  local p="$1"; shift || true
  env -u CLAUDECODE claude -p "$p" "$@" 2>/dev/null
}

# Call once at the end of a test file; exit code reflects pass/fail.
summary(){ echo "  → passed=$PASS failed=$FAIL"; [ "$FAIL" = 0 ]; }
