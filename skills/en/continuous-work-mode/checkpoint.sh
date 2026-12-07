#!/usr/bin/env bash
# checkpoint.sh — the continuous-work-mode checkpoint.
#
#   checkpoint.sh            report the queue and exit 0 (safe to run any time)
#   checkpoint.sh --gate     Stop-hook gate: exit 2 + stderr on Claude Code, or
#                            stdout {"decision":"continue","reason":"..."} on
#                            Antigravity (auto-detected via top-level "conversationId";
#                            https://antigravity.google/docs/hooks)
#
# Install the gate only while continuous work mode is armed, and remove the hook
# registration, installed script, and sentinel files when disarming. Arm with:
#
#   mkdir -p .omnipowers && cat > .omnipowers/continuous-mode <<EOF
#   goal=<one line: what this mode delivers>
#   base=<sha of the commit the mode started from>
#   defects=<path to a checklist file>     # repeatable, optional
#   repo=<path to another repo to watch>   # repeatable, optional
#   require_push=1                         # optional; default keeps commits local
#   deadline=<ISO-8601 UTC or epoch>       # optional; managed-mode expiry
#   - [ ] <observable acceptance item>
#   EOF
#
# Disarm by removing the hook registration, the installed checkpoint.sh, and
# .omnipowers/continuous-mode, .omnipowers/continuous-mode.owner, and
# .omnipowers/continuous-gate*.last (see installing-the-gate.md).

set -uo pipefail
unset CDPATH

MODE=report
[ "${1:-}" = "--gate" ] && MODE=gate

STDIN_JSON=""
[ "$MODE" = gate ] && [ ! -t 0 ] && STDIN_JSON=$(cat 2>/dev/null || true)

HAS_CONV_ID=0
HOOK_SESSION=""
AGENT_ID=""
HOOK_EVENT=""
TERM_REASON=""
FULLY_IDLE="true"

if [ "$MODE" = gate ] && [ -n "$STDIN_JSON" ]; then
  if command -v python3 >/dev/null 2>&1; then
    py_parsed=$(printf '%s' "$STDIN_JSON" | python3 -c '
import json, sys
try:
    d = json.loads(sys.stdin.read() or "{}")
    d = d if isinstance(d, dict) else {}
except Exception:
    d = {}
clean = lambda v: str(v if v is not None else "").replace("\r", " ").replace("\n", " ")
print("1" if "conversationId" in d else "0")
print(clean(d.get("conversationId") or d.get("session_id") or ""))
print(clean(d.get("agent_id") or d.get("agentId") or ""))
print(clean(d.get("hookEventName") or d.get("hook_event_name") or ""))
print(clean(d.get("terminationReason") or ""))
print("false" if d.get("fullyIdle") is False else "true")
' 2>/dev/null || true)
    if [ -n "$py_parsed" ]; then
      {
        IFS= read -r HAS_CONV_ID || true
        IFS= read -r HOOK_SESSION || true
        IFS= read -r AGENT_ID || true
        IFS= read -r HOOK_EVENT || true
        IFS= read -r TERM_REASON || true
        IFS= read -r FULLY_IDLE || true
      } <<< "$py_parsed"
    fi
  else
    case "$STDIN_JSON" in *'"conversationId"'*) HAS_CONV_ID=1 ;; esac
    HOOK_SESSION=$(printf '%s' "$STDIN_JSON" | sed -En 's/.*"conversationId"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p' | head -1)
    [ -n "$HOOK_SESSION" ] || HOOK_SESSION=$(printf '%s' "$STDIN_JSON" | sed -En 's/.*"session_id"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p' | head -1)
    AGENT_ID=$(printf '%s' "$STDIN_JSON" | sed -En 's/.*"(agent_id|agentId)"[[:space:]]*:[[:space:]]*"([^"]*)".*/\2/p' | head -1)
    HOOK_EVENT=$(printf '%s' "$STDIN_JSON" | sed -En 's/.*"(hookEventName|hook_event_name)"[[:space:]]*:[[:space:]]*"([^"]*)".*/\2/p' | head -1)
    TERM_REASON=$(printf '%s' "$STDIN_JSON" | sed -En 's/.*"terminationReason"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p' | head -1)
    case "$STDIN_JSON" in *'"fullyIdle":false'*|*'"fullyIdle": false'*) FULLY_IDLE="false" ;; esac
  fi
fi

GATE_PROTO=exit2
[ "${HAS_CONV_ID:-0}" = "1" ] && GATE_PROTO=antigravity

# Antigravity documents `decision` as required; any value but "continue" lets the stop through.
gate_allow() {
  [ "$GATE_PROTO" = antigravity ] && printf '{"decision":"stop"}\n'
  exit 0
}

# Hosts do not all document the hook's working directory; an installed project
# hook copy (.agents/hooks/checkpoint.sh or .claude/hooks/checkpoint.sh) may use
# its own location as fallback, whereas a skill-directory symlink/copy MUST NOT
# resolve back into the omnipowers repository when invoked outside Git.
find_sentinel_up() {
  local d="$1" stop="${2:-}"
  [ -n "$d" ] && d=$(cd "$d" 2>/dev/null && pwd -P || true)
  while [ -n "$d" ]; do
    if [ -f "$d/.omnipowers/continuous-mode" ]; then
      printf '%s' "$d"
      return 0
    fi
    [ "$d" = "$stop" ] || [ "$d" = "/" ] && break
    d=$(dirname "$d")
  done
  return 1
}

SCRIPT_DIR=$(cd "$(dirname "$0")" 2>/dev/null && pwd -P || true)
IS_SKILL_SOURCE=0
case "$SCRIPT_DIR" in
  ""|*/skills/*/continuous-work-mode|*/skills/continuous-work-mode) IS_SKILL_SOURCE=1 ;;
esac
HOOK_PARENT=""
if [ "$IS_SKILL_SOURCE" = 0 ]; then
  case "$SCRIPT_DIR" in
    */.agents/hooks|*/.claude/hooks)
      HOOK_PARENT=$(cd "$SCRIPT_DIR/../.." 2>/dev/null && pwd -P || true)
      ;;
  esac
fi

GIT_TOP=$(git rev-parse --show-toplevel 2>/dev/null || true)
[ -n "$GIT_TOP" ] && GIT_TOP=$(cd "$GIT_TOP" 2>/dev/null && pwd -P || true)

ROOT=""
if [ -n "$GIT_TOP" ]; then
  ROOT=$(find_sentinel_up "$PWD" "$GIT_TOP" || true)
elif [ -f "$PWD/.omnipowers/continuous-mode" ]; then
  ROOT=$(pwd -P 2>/dev/null || printf '%s' "$PWD")
fi
if [ -z "$ROOT" ] && [ -n "$HOOK_PARENT" ] && [ -f "$HOOK_PARENT/.omnipowers/continuous-mode" ]; then
  ROOT="$HOOK_PARENT"
fi
if [ -z "$ROOT" ]; then
  if [ -n "$GIT_TOP" ]; then
    ROOT="$GIT_TOP"
  elif [ "$IS_SKILL_SOURCE" = 0 ] && [ -n "$SCRIPT_DIR" ]; then
    ROOT=$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null || true)
    [ -n "$ROOT" ] && ROOT=$(cd "$ROOT" 2>/dev/null && pwd -P || true)
    [ -z "$ROOT" ] && [ -n "$HOOK_PARENT" ] && ROOT="$HOOK_PARENT"
  fi
fi
[ -n "$ROOT" ] || { [ "$MODE" = gate ] && gate_allow || exit 0; }
WORK_ROOT="$ROOT"
if [ ! -f "$ROOT/.omnipowers/continuous-mode" ]; then
  GIT_COMMON_DIR=$(git -C "$ROOT" rev-parse --git-common-dir 2>/dev/null || true)
  if [ -n "$GIT_COMMON_DIR" ]; then
    COMMON_ROOT=$(cd "$ROOT" && cd "$GIT_COMMON_DIR/.." 2>/dev/null && pwd -P || true)
    if [ -n "${COMMON_ROOT:-}" ] && [ -f "$COMMON_ROOT/.omnipowers/continuous-mode" ]; then
      ROOT="$COMMON_ROOT"
    fi
  fi
fi

SENTINEL="$ROOT/.omnipowers/continuous-mode"
MARKER="$ROOT/.omnipowers/continuous-gate.last"
OWNER="$ROOT/.omnipowers/continuous-mode.owner"

if [ "$MODE" = gate ] && [ ! -f "$SENTINEL" ]; then gate_allow; fi

IS_SUBAGENT_STOP=0
case "$(printf '%s' "$HOOK_EVENT" | tr '[:upper:]' '[:lower:]')" in
  subagentstop|subagent_stop) IS_SUBAGENT_STOP=1 ;;
esac

compute_digest() {
  local payload="$1" h=""
  [ -n "$payload" ] || return 1
  if command -v git >/dev/null 2>&1; then
    h=$(printf '%s' "$payload" | git hash-object --stdin 2>/dev/null || true)
  fi
  if [ -z "$h" ] && command -v shasum >/dev/null 2>&1; then
    h=$(printf '%s' "$payload" | shasum 2>/dev/null | awk '{print $1}')
  fi
  if [ -z "$h" ] && command -v sha1sum >/dev/null 2>&1; then
    h=$(printf '%s' "$payload" | sha1sum 2>/dev/null | awk '{print $1}')
  fi
  if [ -z "$h" ] && command -v cksum >/dev/null 2>&1; then
    h=$(printf '%s' "$payload" | cksum 2>/dev/null | awk '{print $1 "-" $2}')
  fi
  [ -n "$h" ] || return 1
  printf '%s' "$h"
}

hash_file() {
  local f="$1" h=""
  [ -f "$f" ] || return 0
  if command -v git >/dev/null 2>&1; then
    h=$(git hash-object --stdin < "$f" 2>/dev/null || true)
  fi
  if [ -z "$h" ] && command -v shasum >/dev/null 2>&1; then
    h=$(shasum "$f" 2>/dev/null | awk '{print $1}')
  fi
  if [ -z "$h" ] && command -v sha1sum >/dev/null 2>&1; then
    h=$(sha1sum "$f" 2>/dev/null | awk '{print $1}')
  fi
  if [ -z "$h" ] && command -v cksum >/dev/null 2>&1; then
    h=$(cksum "$f" 2>/dev/null | awk '{print $1 "-" $2}')
  fi
  [ -n "$h" ] && printf '%s\n' "$h"
  return 0
}

if [ "$IS_SUBAGENT_STOP" = 1 ]; then
  raw_sub_key="${HOOK_SESSION:-anon}-${AGENT_ID:-sub}"
  sub_key=$(printf '%s' "$raw_sub_key" | LC_ALL=C tr -c 'A-Za-z0-9._-' '_')
  sub_key="${sub_key#.}"
  sub_key="${sub_key:0:120}"
  [ -n "$sub_key" ] || sub_key="anon-sub"
  MARKER="$ROOT/.omnipowers/continuous-gate.sub-${sub_key}.last"
fi

# Block at most once per distinct state, so nothing the agent cannot clear can
# deadlock the session. Reset $MARKER on release so a subsequent turn cannot coast.
block_once() {
  [ -n "${1:-}" ] || return 1
  if [ -f "$MARKER" ] && [ "$(cat "$MARKER" 2>/dev/null)" = "$1" ]; then
    rm -f "$MARKER" 2>/dev/null || true
    return 1
  fi
  { mkdir -p "$(dirname "$MARKER")" && printf '%s' "$1" > "$MARKER"; } 2>/dev/null
}

trim() {
  local s="${1//$'\r'/}"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

strip_comment() {
  local s="${1//$'\r'/}"
  s=$(printf '%s\n' "$s" | sed -E 's/[[:space:]]+#.*$//')
  trim "$s"
}

add_repo() {
  local candidate="$1" top existing
  [ -n "$candidate" ] || return 0
  top=$(git -C "$candidate" rev-parse --show-toplevel 2>/dev/null || true)
  if [ -n "$top" ]; then
    candidate=$(cd "$top" 2>/dev/null && pwd -P || printf '%s' "$top")
  elif [ -d "$candidate" ]; then
    candidate=$(cd "$candidate" 2>/dev/null && pwd -P || printf '%s' "$candidate")
  fi
  for existing in ${REPOS[@]+"${REPOS[@]}"}; do
    [ "$existing" = "$candidate" ] && return 0
  done
  REPOS+=("$candidate")
}

BASE=""; GOAL=""; DEADLINE=""; REQUIRE_PUSH=0; DEFECTS=(); REPOS=()
add_repo "$ROOT"
[ "$WORK_ROOT" != "$ROOT" ] && add_repo "$WORK_ROOT"

if [ -f "$SENTINEL" ]; then
  while IFS='=' read -r k v || [ -n "$k" ]; do
    k="$(trim "$k")"
    case "$k" in
      ""|\#*|-*|\**) continue ;;
      goal)         GOAL="$(trim "${v:-}")" ;;
      base)         BASE="$(strip_comment "${v:-}")" ;;
      defects)      v="$(strip_comment "${v:-}")"; [ -n "$v" ] && DEFECTS+=("$v") ;;
      repo)
        v="$(strip_comment "${v:-}")"
        if [ -n "$v" ]; then
          case "$v" in
            /*) ;;
            *)  v="$(cd "$ROOT" && cd "$v" 2>/dev/null && pwd -P)" || v="$ROOT/$v" ;;
          esac
          add_repo "$v"
        fi
        ;;
      deadline)     DEADLINE="$(strip_comment "${v:-}")" ;;
      require_push)
        v="$(printf '%s' "$(strip_comment "${v:-}")" | tr '[:upper:]' '[:lower:]')"
        case "$v" in 1|true|yes|required) REQUIRE_PUSH=1 ;; esac
        ;;
      push)
        v="$(printf '%s' "$(strip_comment "${v:-}")" | tr '[:upper:]' '[:lower:]')"
        case "$v" in required|1|true|yes) REQUIRE_PUSH=1 ;; esac
        ;;
    esac
  done < "$SENTINEL"
fi

if [ -z "$DEADLINE" ] && [ -f "$ROOT/.omnipowers/managed-mode" ]; then
  while IFS='=' read -r k v || [ -n "$k" ]; do
    k="$(trim "$k")"
    if [ "$k" = "deadline" ]; then
      DEADLINE="$(strip_comment "${v:-}")"
    fi
  done < "$ROOT/.omnipowers/managed-mode"
fi

deadline_is_passed() {
  local dl="$1" now ts norm
  [ -n "$dl" ] || return 1
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$dl" <<'PY' >/dev/null 2>&1
import sys, time
from datetime import datetime, timezone
raw = sys.argv[1].strip()
now = time.time()
if raw.isdigit():
    ts = float(raw)
else:
    s = raw[:-1] + "+00:00" if raw.endswith(("Z", "z")) else raw
    dt = datetime.fromisoformat(s)
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    ts = dt.timestamp()
sys.exit(0 if now >= ts else 1)
PY
    return $?
  fi
  now=$(date -u +%s 2>/dev/null || echo 0)
  case "$dl" in
    *[!0-9]*)
      norm="$dl"
      case "$norm" in *z) norm="${norm%z}Z" ;; esac
      if [[ "$norm" =~ ^([0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2})\.[0-9]+Z$ ]]; then
        norm="${BASH_REMATCH[1]}Z"
      elif [[ "$norm" =~ ^([0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2})Z$ ]]; then
        norm="${BASH_REMATCH[1]}:00Z"
      fi
      ts=$(date -u -d "$norm" +%s 2>/dev/null) \
        || ts=$(date -u -j -f '%Y-%m-%dT%H:%M:%SZ' "$norm" +%s 2>/dev/null) \
        || return 1
      case "$ts" in ""|*[!0-9-]*) return 1 ;; esac
      [ "$now" -ge "$ts" ]
      ;;
    *) [ "$now" -ge "$dl" ] ;;
  esac
}

DEADLINE_PASSED=0
if [ -n "$DEADLINE" ] && deadline_is_passed "$DEADLINE"; then
  DEADLINE_PASSED=1
fi

# The mode belongs to the session that armed it; another session's stop is
# none of its business. Ownership is claimed atomically on the gate's first fire
# (never by SubagentStop).
if [ "$MODE" = gate ]; then
  if [ "$GATE_PROTO" = antigravity ]; then
    [ "$FULLY_IDLE" = "false" ] && gate_allow
    case "$TERM_REASON" in
      ""|NO_TOOL_CALL|model_stop) ;;
      *) gate_allow ;;
    esac
  fi
  if [ -n "$HOOK_SESSION" ]; then
    if [ "$IS_SUBAGENT_STOP" = 1 ]; then
      if [ -f "$OWNER" ] && [ "$(cat "$OWNER" 2>/dev/null)" != "$HOOK_SESSION" ]; then
        gate_allow
      fi
    else
      mkdir -p "$(dirname "$OWNER")"
      ( set -C; printf '%s' "$HOOK_SESSION" > "$OWNER" ) 2>/dev/null || true
      if [ "$(cat "$OWNER" 2>/dev/null)" != "$HOOK_SESSION" ]; then
        gate_allow
      fi
    fi
  fi
  [ "$DEADLINE_PASSED" = 1 ] && gate_allow
fi
[ -n "$BASE" ] || BASE=$(git -C "$ROOT" rev-parse HEAD 2>/dev/null || true)

FINDINGS=()
add() { FINDINGS+=("$1"); }

[ "$DEADLINE_PASSED" = 1 ] && add "deadline passed: $DEADLINE"

# 0. The acceptance list is what "delivered" means. Unchecked items outrank
#    everything else below: the mode is not done while one is open.
UNMET=0
MET=0
if [ -f "$SENTINEL" ]; then
  UNMET=$(grep -c '^[[:space:]]*[-*] \[ \]' "$SENTINEL" 2>/dev/null || true); UNMET=${UNMET:-0}
  MET=$(grep -c '^[[:space:]]*[-*] \[[xX]\]' "$SENTINEL" 2>/dev/null || true); MET=${MET:-0}
  unmet_lines=$(grep '^[[:space:]]*[-*] \[ \]' "$SENTINEL" 2>/dev/null || true)
  if [ -n "$unmet_lines" ]; then
    while IFS= read -r item; do
      item="${item%$'\r'}"
      [ -n "$item" ] && add "unmet: ${item#*] }"
    done <<< "$unmet_lines"
  fi
fi

# Per SKILL.md (Permitted Round Ends & Disarming), once every acceptance item is
# checked (at least one - [x] and zero - [ ]), delivery disarms in that same round.
if [ "$MODE" = gate ] && [ "$UNMET" -eq 0 ] && [ "$MET" -ge 1 ]; then
  gate_allow
fi

EXEMPT_STATUS_RE='(^|/)(\.omnipowers/|\.agents/hooks\.json$|\.agents/hooks/checkpoint\.sh$|\.claude/hooks/checkpoint\.sh$|\.claude/settings\.local\.json$|\.claude/settings\.json$)'
TEST_PATH_RE='(^|/)(tests?|__tests__|specs?)(/|$)|(\.|_)(test|spec)\.'

# 1. Uncommitted work, per top-level module.
for repo in ${REPOS[@]+"${REPOS[@]}"}; do
  git -C "$repo" rev-parse --is-inside-work-tree >/dev/null 2>&1 || continue
  label=$(basename "$repo")
  dirty=$(git -C "$repo" -c core.quotePath=false status --porcelain -uall 2>/dev/null \
          | awk -v exempt="$EXEMPT_STATUS_RE" '{
              xy = substr($0, 1, 2)
              p = substr($0, 4)
              if (xy ~ /[RC]/) sub(/^.* -> /, "", p)
              if (p ~ exempt) next
              sub("/.*", "", p); print p
            }' | sort | uniq -c \
          | awk '{ printf "%s(%s) ", $2, $1 }')
  [ -n "$dirty" ] && add "uncommitted in $label: $dirty"

  # 2. Commits that exist only locally — gated on explicit require_push=1 / push=required
  #    because committing-work keeps commits local by default.
  if [ "$REQUIRE_PUSH" = 1 ]; then
    if git -C "$repo" rev-parse '@{u}' >/dev/null 2>&1; then
      n=$(git -C "$repo" rev-list --count '@{u}..HEAD' 2>/dev/null)
      [ "${n:-0}" -gt 0 ] && add "unpushed in $label: $n commit(s)"
    else
      br=$(git -C "$repo" branch --show-current 2>/dev/null)
      [ -n "$br" ] && add "no upstream in $label: branch '$br' has never been pushed"
    fi
  fi

  # 3. Untracked files that committed code already references — run only when
  #    open acceptance items reach 0 so intermediate stops stay sub-second.
  if [ "$UNMET" -eq 0 ]; then
    untracked_scan=$(git -C "$repo" -c core.quotePath=false ls-files --others --exclude-standard 2>/dev/null | head -40)
    if [ -n "$untracked_scan" ]; then
      while IFS= read -r f; do
        [ -n "$f" ] || continue
        case "$f" in .omnipowers/*|*/.omnipowers/*|.agents/hooks/*|*/.agents/hooks/*|.claude/hooks/*|*/.claude/hooks/*) continue ;; esac
        case "$f" in
          *.rs|*.swift|*.c|*.h|*.cpp|*.hpp|*.mm|*.py|*.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs|*.go|*.sh|*.proto) ;;
          *) continue ;;
        esac
        stem=$(basename "$f"); stem="${stem%.*}"
        [ ${#stem} -ge 4 ] || continue
        esc_stem=$(printf '%s' "$stem" | sed -E 's/[][(){}.^$*+?|\\]/\\&/g')
        scope_args=("." ":!*.md" ":!*.txt")
        pat=""
        case "$f" in
          *.rs)
            pat="^ *(pub[^ ]* )?mod +${esc_stem} *;"
            d=$(dirname "$f")
            if [ "$d" = "." ]; then
              scope_args=("lib.rs" "main.rs")
            else
              scope_args=("${d}.rs" "${d}/mod.rs" "${d}/lib.rs" "${d}/main.rs")
            fi
            ;;
          *.py)
            pat="(^|[^.[:alnum:]_])(import[[:space:]]+${esc_stem}([^[:alnum:]_]|$)|from[[:space:]]+[A-Za-z0-9_.]*${esc_stem}[[:space:]]+import([^[:alnum:]_]|$)|from[[:space:]]+[A-Za-z0-9_.]+[[:space:]]+import([[:space:]]+|[^#]*[^[:alnum:]_#])${esc_stem}([^[:alnum:]_]|$))"
            ;;
          *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs)
            pat="(from[[:space:]]+|import[[:space:]]+|require\([[:space:]]*|import\([[:space:]]*)['\"]([^'\"]*/)?${esc_stem}(\.[A-Za-z0-9]+)?['\"]"
            ;;
          *.go)
            pat="\"([^\"]*/)?${esc_stem}(\.go)?\""
            ;;
          *.sh)
            pat="(^|[[:space:];&|])(source|\.)[[:space:]]+[^[:space:];]*${esc_stem}(\.sh)?([[:space:];&|]|$)"
            ;;
          *)
            pat="[\"<][^\"<>]*${esc_stem}\.[A-Za-z0-9_]+[\">]"
            ;;
        esac
        referenced=0
        if git -C "$repo" grep --no-color -l -E -- "$pat" HEAD -- "${scope_args[@]}" >/dev/null 2>&1; then
          referenced=1
        elif [[ "$f" == *.go ]] && [ -f "$repo/$f" ]; then
          d=$(dirname "$f")
          go_scope=(":(glob)*.go")
          [ "$d" != "." ] && go_scope=(":(glob)${d}/*.go")
          go_syms=$(sed -En 's/^[[:space:]]*(func([[:space:]]+\([^)]*\))?|type|var|const)[[:space:]]+([A-Za-z_][A-Za-z0-9_]*).*/\3/p' "$repo/$f" 2>/dev/null | head -15)
          if [ -n "$go_syms" ]; then
            while IFS= read -r gsym; do
              [ ${#gsym} -ge 4 ] || continue
              case "$gsym" in main|init) continue ;; esac
              if git -C "$repo" grep --no-color -l -w -- "$gsym" HEAD -- "${go_scope[@]}" >/dev/null 2>&1; then
                referenced=1
                break
              fi
            done <<< "$go_syms"
          fi
        fi
        if [ "$referenced" = 1 ]; then
          add "untracked but referenced by committed code: $f"
        fi
      done <<< "$untracked_scan"
    fi
  fi
done

# 4. Open items on the declared defect checklists.
for d in ${DEFECTS[@]+"${DEFECTS[@]}"}; do
  path=""
  if [ -f "$WORK_ROOT/$d" ]; then
    path="$WORK_ROOT/$d"
  elif [ -f "$ROOT/$d" ]; then
    path="$ROOT/$d"
  elif [ -f "$d" ]; then
    path="$d"
  else
    continue
  fi
  n=$(grep -c '^[[:space:]]*[-*] \[ \]' "$path" 2>/dev/null || true); n=${n:-0}
  [ "$n" -gt 0 ] && add "open items in $d: $n"
done

# 5. Capability built with no way in: a symbol added since $BASE, referenced
#    nowhere outside the file that defines it (run at delivery when UNMET == 0).
if [ "$UNMET" -eq 0 ] && [ -n "$BASE" ]; then
  for repo in ${REPOS[@]+"${REPOS[@]}"}; do
    git -C "$repo" rev-parse --is-inside-work-tree >/dev/null 2>&1 || continue
    repo_base="$BASE"
    git -C "$repo" rev-parse --verify "${repo_base}^{commit}" >/dev/null 2>&1 || continue
    changed=$({ git -C "$repo" -c core.quotePath=false diff --no-ext-diff --no-color --name-only "$repo_base"..HEAD 2>/dev/null
                git -C "$repo" -c core.quotePath=false diff --no-ext-diff --no-color --name-only "$repo_base" 2>/dev/null; } | sort -u | head -25)
    if [ -n "$changed" ]; then
      while IFS= read -r f; do
        [ -n "$f" ] && [ -f "$repo/$f" ] || continue
        case "$f" in *.md|*.txt|*.json|*.lock|*.toml|*.yaml|*.yml) continue ;; esac
        printf '%s\n' "$f" | grep -Eq -i "$TEST_PATH_RE" && continue
        is_go=0
        case "$f" in *.go) is_go=1 ;; esac
        added_syms=$(git -C "$repo" diff --no-ext-diff --no-color -U0 "$repo_base" -- "$f" 2>/dev/null \
          | awk '/^\+\+\+/{next} /^\+/{print substr($0, 2)}' \
          | grep -hoE '^[[:space:]]*(export[[:space:]]+(default[[:space:]]+)?)?(pub(\([^)]*\))?[[:space:]]+)?(async[[:space:]]+)?(function|const|class|def|fn|func|type|interface)[[:space:]]+[A-Za-z_][A-Za-z0-9_]*' 2>/dev/null \
          | awk -v is_go="$is_go" '{
              sym = $NF
              is_pub = 0
              if ($0 ~ /^[[:space:]]*export[[:space:]]+/ || $0 ~ /^[[:space:]]*pub([[:space:]]|\()/) is_pub = 1
              if (is_go == 1 && sym ~ /^[A-Z]/) is_pub = 1
              printf "%d\t%s\n", is_pub, sym
            }' | sort -t$'\t' -k2,2 -k1,1nr | awk -F'\t' '!seen[$2]++' | head -12)
        [ -n "$added_syms" ] || continue
        while IFS=$'\t' read -r is_exp sym; do
          [ ${#sym} -ge 4 ] || continue
          if [ "$is_exp" != "1" ]; then
            self_hits=$(grep -ow -- "$sym" "$repo/$f" 2>/dev/null | wc -l | tr -d ' ')
            [ "${self_hits:-0}" -le 1 ] || continue
          fi
          hits=$(git -C "$repo" -c core.quotePath=false grep --no-color -l -w -- "$sym" 2>/dev/null \
                 | grep -v -Fx -- "$f" \
                 | grep -Ev -i "$TEST_PATH_RE" \
                 | head -1)
          if [ -z "$hits" ]; then
            label_f="$f"
            [ "$repo" != "${REPOS[0]}" ] && label_f="$(basename "$repo")/$f"
            add "defined but never referenced outside $label_f: $sym"
          fi
        done <<< "$added_syms"
      done <<< "$changed"
    fi
  done
fi

if [ "${#FINDINGS[@]}" -eq 0 ]; then
  if [ "$MODE" = report ]; then
    echo "checkpoint: queue empty — nothing uncommitted, unreferenced, or open."
    [ -f "$SENTINEL" ] && [ "$MET" -ge 1 ] && echo "Every acceptance item is checked. Delivered → disarm now: remove the hook registration, installed checkpoint.sh, and rm -f $SENTINEL $OWNER \"$ROOT\"/.omnipowers/continuous-gate*.last"
    exit 0
  fi
  gate_allow
fi

report() {
  [ -n "$GOAL" ] && echo "Mode goal: $GOAL"
  echo "Continuous work mode — the queue is not empty:"
  printf '  - %s\n' "${FINDINGS[@]}"
  echo ""
  echo "Clear what is clearable now, dispatch what can run, and end the round only"
  echo "on what genuinely needs the user. Report last, not first."
  if [ "$UNMET" -gt 0 ]; then
    echo "$UNMET acceptance item(s) open — the mode is not delivered."
  elif [ -f "$SENTINEL" ] && [ "$MET" -ge 1 ]; then
    echo "Every acceptance item is checked. Delivered → disarm now (remove the hook"
    echo "registration, installed checkpoint.sh, and sentinel files), and report the rest"
    echo "as follow-up. Findings do not extend the mode."
  fi
}

if [ "$MODE" = report ]; then report; exit 0; fi

state_payload="$(
  printf '%s\n' "${FINDINGS[@]}"
  [ -f "$SENTINEL" ] && hash_file "$SENTINEL"
  for d in ${DEFECTS[@]+"${DEFECTS[@]}"}; do
    if [ -f "$WORK_ROOT/$d" ]; then hash_file "$WORK_ROOT/$d"
    elif [ -f "$ROOT/$d" ]; then hash_file "$ROOT/$d"
    elif [ -f "$d" ]; then hash_file "$d"
    fi
  done
  for repo in ${REPOS[@]+"${REPOS[@]}"}; do
    git -C "$repo" rev-parse --is-inside-work-tree >/dev/null 2>&1 || continue
    printf '== %s ==\n' "$repo"
    git -C "$repo" rev-parse HEAD 2>/dev/null || true
    git -C "$repo" -c core.quotePath=false status --porcelain -uall 2>/dev/null \
      | awk -v exempt="$EXEMPT_STATUS_RE" '{
          xy = substr($0, 1, 2)
          p = substr($0, 4)
          if (xy ~ /[RC]/) sub(/^.* -> /, "", p)
          if (p ~ exempt) next
          print $0
        }'
    git -C "$repo" diff --no-ext-diff --no-color 2>/dev/null | git hash-object --stdin 2>/dev/null || true
    git -C "$repo" diff --no-ext-diff --no-color --cached 2>/dev/null | git hash-object --stdin 2>/dev/null || true
    git -C "$repo" -c core.quotePath=false ls-files --others --exclude-standard 2>/dev/null \
      | awk -v exempt="$EXEMPT_STATUS_RE" '$0 !~ exempt' \
      | head -40 \
      | while IFS= read -r uf; do
          [ -n "$uf" ] || continue
          if [ -L "$repo/$uf" ]; then
            printf 'link:%s->%s\n' "$uf" "$(readlink "$repo/$uf" 2>/dev/null || true)"
          elif [ -f "$repo/$uf" ]; then
            printf 'file:%s:%s\n' "$uf" "$(git -C "$repo" hash-object --no-filters -- "$uf" 2>/dev/null || true)"
          fi
        done
  done
)"

digest="$(compute_digest "$state_payload" || true)"
block_once "$digest" || gate_allow
if [ "$GATE_PROTO" = antigravity ]; then
  REASON="$(report)"
  if command -v python3 >/dev/null 2>&1; then
    python3 -c 'import json, sys; print(json.dumps({"decision": "continue", "reason": sys.argv[1]}))' "$REASON"
  else
    escaped=$(printf '%s\n' "$REASON" | awk '
      {
        if (NR > 1) printf "\\n"
        for (i = 1; i <= length($0); i++) {
          c = substr($0, i, 1)
          if (c == "\\")      printf "\\\\"
          else if (c == "\"") printf "\\\""
          else if (c == "\r") printf "\\r"
          else if (c == "\t") printf "\\t"
          else if (c == "\b") printf "\\b"
          else if (c == "\f") printf "\\f"
          else                printf "%s", c
        }
      }')
    printf '{"decision":"continue","reason":"%s"}\n' "$escaped"
  fi
  exit 0
fi
report >&2
exit 2
