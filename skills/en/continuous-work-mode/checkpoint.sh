#!/usr/bin/env bash
# checkpoint.sh — the continuous-work-mode checkpoint, Stop gate (--gate), and
# PreToolUse sentinel-removal guard (--pre-tool). See installing-the-gate.md.

set -uo pipefail
unset CDPATH

MODE=report
[ "${1:-}" = "--gate" ] && MODE=gate
[ "${1:-}" = "--pre-tool" ] && MODE=pretool

STDIN_JSON=""
if [ "$MODE" = gate ] || [ "$MODE" = pretool ]; then
  [ ! -t 0 ] && STDIN_JSON=$(cat 2>/dev/null || true)
fi

HAS_CONV_ID=0
if [ "$MODE" = pretool ]; then
  case "$STDIN_JSON" in
    *continuous-mode*|*managed-mode*|*.omnipowers*|*checkpoint.sh*|*hooks.json*|*settings.local.json*) ;;
    *)
      case "$STDIN_JSON" in
        *'"session_id"'*) exit 0 ;;
        *'"conversationId"'*) printf '{}\n'; exit 0 ;;
        *) exit 0 ;;
      esac
      ;;
  esac
fi

HOOK_SESSION=""; ROOT_CONV_ID=""; AGENT_ID=""; HOOK_EVENT=""; TERM_REASON=""; FULLY_IDLE="true"
HOOK_CWD=""; TRANSCRIPT_PATH=""; LAST_USER_INPUT=""; TOOL_CMD=""; LAST_ASSISTANT_MSG=""

if { [ "$MODE" = gate ] || [ "$MODE" = pretool ]; } && [ -n "$STDIN_JSON" ]; then
  if command -v python3 >/dev/null 2>&1; then
    py_parsed=$(printf '%s' "$STDIN_JSON" | python3 -c '
import json, sys
try: d = json.loads(sys.stdin.read() or "{}"); d = d if isinstance(d, dict) else {}
except Exception: d = {}
cl = lambda v: str(v if v is not None else "").replace("\r", " ").replace("\n", " ")
tc = d.get("toolCall") if isinstance(d.get("toolCall"), dict) else {}
ta = tc.get("args") if isinstance(tc.get("args"), dict) else {}
ti = d.get("tool_input") if isinstance(d.get("tool_input"), dict) else {}
tcmd = str(ta.get("CommandLine") or ta.get("command") or ti.get("command") or "").replace("\r", " ; ").replace("\n", " ; ")
for out in (
    "1" if ("conversationId" in d and "session_id" not in d) else "0",
    cl(d.get("conversationId") or d.get("session_id") or ""),
    cl(d.get("rootConversationId") or d.get("root_conversation_id") or ""),
    cl(d.get("agent_id") or d.get("agentId") or ""),
    cl(d.get("hookEventName") or d.get("hook_event_name") or ""),
    cl(d.get("terminationReason") or ""),
    "false" if d.get("fullyIdle") is False else "true",
    cl(d.get("cwd") or ""),
    cl(d.get("transcriptPath") or d.get("transcript_path") or ""),
    cl(d.get("lastUserInput") or d.get("prompt") or ""),
    tcmd,
    cl(d.get("last_assistant_message") or d.get("lastAssistantMessage") or ""),
): print(out)
' 2>/dev/null || true)
    if [ -n "$py_parsed" ]; then
      {
        for _var in HAS_CONV_ID HOOK_SESSION ROOT_CONV_ID AGENT_ID HOOK_EVENT TERM_REASON \
                    FULLY_IDLE HOOK_CWD TRANSCRIPT_PATH LAST_USER_INPUT TOOL_CMD LAST_ASSISTANT_MSG; do
          IFS= read -r "$_var" || true
        done
      } <<< "$py_parsed"
    fi
  else
    if printf '%s' "$STDIN_JSON" | grep -qE '(^|[{,])[[:space:]]*"conversationId"[[:space:]]*:' \
      && ! printf '%s' "$STDIN_JSON" | grep -qE '(^|[{,])[[:space:]]*"session_id"[[:space:]]*:'; then
      HAS_CONV_ID=1
    fi
    HOOK_SESSION=$(printf '%s' "$STDIN_JSON" | sed -En 's/.*"conversationId"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p' | head -1)
    [ -n "$HOOK_SESSION" ] || HOOK_SESSION=$(printf '%s' "$STDIN_JSON" | sed -En 's/.*"session_id"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p' | head -1)
    ROOT_CONV_ID=$(printf '%s' "$STDIN_JSON" | sed -En 's/.*"(rootConversationId|root_conversation_id)"[[:space:]]*:[[:space:]]*"([^"]*)".*/\2/p' | head -1)
    AGENT_ID=$(printf '%s' "$STDIN_JSON" | sed -En 's/.*"(agent_id|agentId)"[[:space:]]*:[[:space:]]*"([^"]*)".*/\2/p' | head -1)
    HOOK_EVENT=$(printf '%s' "$STDIN_JSON" | sed -En 's/.*"(hookEventName|hook_event_name)"[[:space:]]*:[[:space:]]*"([^"]*)".*/\2/p' | head -1)
    TERM_REASON=$(printf '%s' "$STDIN_JSON" | sed -En 's/.*"terminationReason"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p' | head -1)
    HOOK_CWD=$(printf '%s' "$STDIN_JSON" | sed -En 's/.*"cwd"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)".*/\1/p' | head -1 | sed -E 's/\\(["\\/])/\1/g')
    TRANSCRIPT_PATH=$(printf '%s' "$STDIN_JSON" | sed -En 's/.*"(transcriptPath|transcript_path)"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)".*/\2/p' | head -1 | sed -E 's/\\(["\\/])/\1/g')
    LAST_USER_INPUT=$(printf '%s' "$STDIN_JSON" | sed -En 's/.*"(lastUserInput|prompt)"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)".*/\2/p' | head -1 | sed -E 's/\\(["\\/])/\1/g')
    TOOL_CMD=$(printf '%s' "$STDIN_JSON" | sed -En 's/.*"(CommandLine|command)"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)".*/\2/p' | head -1 | sed -E 's/\\[rn]/ ; /g; s/\\(["\\/])/\1/g')
    LAST_ASSISTANT_MSG=$(printf '%s' "$STDIN_JSON" | sed -En 's/.*"(last_assistant_message|lastAssistantMessage)"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)".*/\2/p' | head -1 | sed -E 's/\\[rn]/ /g; s/\\(["\\/])/\1/g')
    case "$STDIN_JSON" in *'"fullyIdle":false'*|*'"fullyIdle": false'*) FULLY_IDLE="false" ;; esac
  fi
fi

case "$TRANSCRIPT_PATH" in
  "~/"*) [ -n "${HOME:-}" ] && TRANSCRIPT_PATH="$HOME/${TRANSCRIPT_PATH#\~/}" ;;
esac

emit_antigravity_decision() {
  local dec="$1" reason="$2" escaped
  if command -v python3 >/dev/null 2>&1; then
    python3 -c 'import json, sys; print(json.dumps({"decision": sys.argv[1], "reason": sys.argv[2]}))' "$dec" "$reason"
  else
    escaped=$(printf '%s\n' "$reason" | LC_ALL=C awk '
      BEGIN {
        for (n = 1; n < 32; n++) ctrl[sprintf("%c", n)] = sprintf("\\u%04x", n)
        ctrl["\b"] = "\\b"; ctrl["\f"] = "\\f"; ctrl["\n"] = "\\n"; ctrl["\r"] = "\\r"; ctrl["\t"] = "\\t"
      }
      {
        if (NR > 1) printf "\\n"
        for (i = 1; i <= length($0); i++) {
          c = substr($0, i, 1)
          if (c == "\\")      printf "\\\\"
          else if (c == "\"") printf "\\\""
          else if (c in ctrl) printf "%s", ctrl[c]
          else                printf "%s", c
        }
      }')
    printf '{"decision":"%s","reason":"%s"}\n' "$dec" "$escaped"
  fi
}

GATE_PROTO=exit2
[ "${HAS_CONV_ID:-0}" = "1" ] && GATE_PROTO=antigravity

# Antigravity documents `decision` as required on Stop; PreToolUse defaults to allow on `{}`.
gate_allow() {
  if [ "$MODE" = pretool ]; then
    [ "$GATE_PROTO" = antigravity ] && printf '{}\n'
    exit 0
  fi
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
    if [ -f "$d/.omnipowers/continuous-mode" ] || [ -f "$d/.omnipowers/managed-mode" ]; then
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
PWD_P=$(pwd -P 2>/dev/null || printf '%s' "$PWD")

ROOT=""
if [ -n "$HOOK_PARENT" ]; then
  case "$PWD_P/" in
    "$HOOK_PARENT/"*)
      ROOT=$(find_sentinel_up "$PWD_P" "$HOOK_PARENT" || true)
      ;;
  esac
  [ -z "$ROOT" ] && ROOT="$HOOK_PARENT"
else
  if [ -n "$GIT_TOP" ]; then
    ROOT=$(find_sentinel_up "$PWD_P" "$GIT_TOP" || true)
  elif [ -f "$PWD_P/.omnipowers/continuous-mode" ] || [ -f "$PWD_P/.omnipowers/managed-mode" ]; then
    ROOT="$PWD_P"
  fi
  if [ -z "$ROOT" ]; then
    if [ -n "$GIT_TOP" ]; then
      ROOT="$GIT_TOP"
    elif [ "$IS_SKILL_SOURCE" = 0 ] && [ -n "$SCRIPT_DIR" ]; then
      ROOT=$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null || true)
      [ -n "$ROOT" ] && ROOT=$(cd "$ROOT" 2>/dev/null && pwd -P || true)
    fi
  fi
fi
[ -n "$ROOT" ] || { { [ "$MODE" = gate ] || [ "$MODE" = pretool ]; } && gate_allow || exit 0; }
WORK_ROOT="$ROOT"
if [ ! -f "$ROOT/.omnipowers/continuous-mode" ] && [ ! -f "$ROOT/.omnipowers/managed-mode" ]; then
  GIT_COMMON_DIR=$(git -C "$ROOT" rev-parse --git-common-dir 2>/dev/null || true)
  if [ -n "$GIT_COMMON_DIR" ]; then
    COMMON_ROOT=$(cd "$ROOT" && cd "$GIT_COMMON_DIR/.." 2>/dev/null && pwd -P || true)
    if [ -n "${COMMON_ROOT:-}" ] && { [ -f "$COMMON_ROOT/.omnipowers/continuous-mode" ] || [ -f "$COMMON_ROOT/.omnipowers/managed-mode" ]; }; then
      ROOT="$COMMON_ROOT"
    fi
  fi
fi

SENTINEL="$ROOT/.omnipowers/continuous-mode"
MANAGED_FILE="$ROOT/.omnipowers/managed-mode"
MARKER="$ROOT/.omnipowers/continuous-gate.last"
OWNER="$ROOT/.omnipowers/continuous-mode.owner"

EFFECTIVE_SESSION="$HOOK_SESSION"
IS_SUBAGENT_STOP=0
case "$(printf '%s' "$HOOK_EVENT" | tr '[:upper:]' '[:lower:]')" in
  subagentstop|subagent_stop) IS_SUBAGENT_STOP=1 ;;
esac
if [ -n "$ROOT_CONV_ID" ] && [ -n "$HOOK_SESSION" ] && [ "$ROOT_CONV_ID" != "$HOOK_SESSION" ]; then
  IS_SUBAGENT_STOP=1
  EFFECTIVE_SESSION="$ROOT_CONV_ID"
  [ -n "$AGENT_ID" ] || AGENT_ID="$HOOK_SESSION"
fi

hash_stdin() {
  local tmp h=""
  tmp=$(cat)
  if command -v git >/dev/null 2>&1; then h=$(printf '%s' "$tmp" | git hash-object --stdin 2>/dev/null || true); fi
  if [ -z "$h" ] && command -v shasum >/dev/null 2>&1; then h=$(printf '%s' "$tmp" | shasum 2>/dev/null | awk '{print $1}'); fi
  if [ -z "$h" ] && command -v sha1sum >/dev/null 2>&1; then h=$(printf '%s' "$tmp" | sha1sum 2>/dev/null | awk '{print $1}'); fi
  if [ -z "$h" ] && command -v cksum >/dev/null 2>&1; then h=$(printf '%s' "$tmp" | cksum 2>/dev/null | awk '{print $1 "-" $2}'); fi
  printf '%s' "$h"
}

compute_digest() {
  [ -n "${1:-}" ] || return 1
  local h; h=$(printf '%s' "$1" | hash_stdin)
  [ -n "$h" ] && printf '%s' "$h"
}

hash_file() {
  [ -f "${1:-}" ] || return 0
  local h; h=$(hash_stdin < "$1")
  [ -n "$h" ] && printf '%s\n' "$h"
  return 0
}

if [ "$IS_SUBAGENT_STOP" = 1 ]; then
  raw_sub_key="${EFFECTIVE_SESSION:-anon}-${AGENT_ID:-sub}"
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

GOAL=""; DEADLINE=""; NO_PUSH=0; SENTINEL_OWNER=""; DEFECTS=(); REPOS=(); SCOPE_DIRS=()
add_repo "$ROOT"
[ "$WORK_ROOT" != "$ROOT" ] && add_repo "$WORK_ROOT"

if [ -f "$SENTINEL" ]; then
  while IFS='=' read -r k v || [ -n "$k" ]; do
    k="$(trim "$k")"
    case "$k" in
      ""|\#*|-*|\**) continue ;;
      goal)         GOAL="$(trim "${v:-}")" ;;
      owner)        SENTINEL_OWNER="$(strip_comment "${v:-}")" ;;
      defects)      v="$(strip_comment "${v:-}")"; [ -n "$v" ] && DEFECTS+=("$v") ;;
      repo)
        v="$(strip_comment "${v:-}")"
        if [ -n "$v" ]; then
          case "$v" in
            /*) ;;
            *)  v="$(cd "$ROOT" && cd "$v" 2>/dev/null && pwd -P)" || v="$ROOT/$v" ;;
          esac
          [ -d "$v" ] && v="$(cd "$v" 2>/dev/null && pwd -P || printf '%s' "$v")"
          SCOPE_DIRS+=("$v")
          add_repo "$v"
        fi
        ;;
      deadline)     DEADLINE="$(strip_comment "${v:-}")" ;;
      no_push)
        v="$(printf '%s' "$(strip_comment "${v:-}")" | tr '[:upper:]' '[:lower:]')"
        case "$v" in 1|true|yes) NO_PUSH=1 ;; esac
        ;;
    esac
  done < "$SENTINEL"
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

MANAGED_ACTIVE=0
MANAGED_DEADLINE_PASSED=0
MANAGED_OWNER=""
MANAGED_DL=""
if [ -f "$MANAGED_FILE" ]; then
  while IFS='=' read -r mk mv || [ -n "$mk" ]; do
    mk="$(trim "$mk")"
    case "$mk" in
      deadline) MANAGED_DL="$(strip_comment "${mv:-}")" ;;
      owner)    MANAGED_OWNER="$(strip_comment "${mv:-}")" ;;
    esac
  done < "$MANAGED_FILE"
  if [ -z "$MANAGED_DL" ] || ! deadline_is_passed "$MANAGED_DL"; then
    MANAGED_ACTIVE=1
  else
    MANAGED_DEADLINE_PASSED=1
  fi
fi

EXPLICIT_OWNER="${SENTINEL_OWNER:-}"
if [ -n "$MANAGED_OWNER" ]; then
  if [ "$MANAGED_ACTIVE" = 1 ]; then
    if [ -z "$EXPLICIT_OWNER" ] || [ ! -f "$SENTINEL" ] || [ "$MANAGED_FILE" -nt "$SENTINEL" ]; then
      EXPLICIT_OWNER="$MANAGED_OWNER"
    fi
  elif [ -z "$EXPLICIT_OWNER" ] && { [ ! -f "$OWNER" ] || [ "$MANAGED_FILE" -nt "$OWNER" ]; }; then
    EXPLICIT_OWNER="$MANAGED_OWNER"
  fi
fi

MANAGED_ACTIVE_ORPHAN=0
[ ! -f "$SENTINEL" ] && [ "$MANAGED_ACTIVE" = 1 ] && MANAGED_ACTIVE_ORPHAN=1

transcript_armed_root() {
  local tr="$1" cand esc_cand
  [ -z "$tr" ] || [ ! -f "$tr" ] && return 0
  for cand in "$ROOT" "$WORK_ROOT" "${ROOT#/private}" "/private${ROOT#/private}" "${WORK_ROOT#/private}"; do
    [ -n "$cand" ] || continue
    if grep -Fq "$cand/.omnipowers/continuous-mode" "$tr" 2>/dev/null \
      || grep -Fq "$cand/.omnipowers/managed-mode" "$tr" 2>/dev/null; then
      return 0
    fi
    esc_cand=$(printf '%s' "$cand" | sed 's|/|\\/|g')
    if grep -Fq "$esc_cand\/.omnipowers\/continuous-mode" "$tr" 2>/dev/null \
      || grep -Fq "$esc_cand\/.omnipowers\/managed-mode" "$tr" 2>/dev/null; then
      return 0
    fi
  done
  if grep -qE '"(Path|file_path)"[[:space:]]*:[[:space:]]*"[^"]*/\.omnipowers/(continuous-mode|managed-mode)"' "$tr" 2>/dev/null; then
    return 1
  fi
  if grep -qE '(>|>>|(^|[[:space:];&|])tee[[:space:]]+(-a[[:space:]]+)?)[[:space:]"'\'']*(\./)?\.omnipowers/(continuous-mode|managed-mode)([[:space:]"'\'';&|)]|$)' "$tr" 2>/dev/null; then
    return 0
  fi
  return 1
}

cwd_in_scope() {
  local c="$1" cp parent sd root_top root_rel root_gc cwd_top cwd_gc wt_scope
  [ -z "$c" ] && return 0
  while [ -n "$c" ] && [ ! -d "$c" ]; do
    parent=$(dirname "$c" 2>/dev/null || true)
    [ -z "$parent" ] || [ "$parent" = "$c" ] && return 1
    c="$parent"
  done
  [ -d "$c" ] || return 1
  cp=$(cd "$c" 2>/dev/null && pwd -P || printf '%s' "$c")
  case "$cp/" in
    "$ROOT/"*|"$WORK_ROOT/"*) return 0 ;;
  esac
  for sd in ${SCOPE_DIRS[@]+"${SCOPE_DIRS[@]}"}; do
    case "$cp/" in "$sd/"*) return 0 ;; esac
  done
  root_top=$(git -C "$ROOT" rev-parse --show-toplevel 2>/dev/null || true)
  [ -n "$root_top" ] && root_top=$(cd "$root_top" 2>/dev/null && pwd -P || printf '%s' "$root_top")
  root_rel=""
  if [ -n "$root_top" ]; then
    case "$ROOT" in
      "$root_top") root_rel="" ;;
      "$root_top/"*) root_rel="${ROOT#"$root_top/"}" ;;
    esac
  fi
  root_gc=$(git -C "$ROOT" rev-parse --git-common-dir 2>/dev/null || true)
  cwd_gc=$(git -C "$cp" rev-parse --git-common-dir 2>/dev/null || true)
  if [ -n "$root_gc" ] && [ -n "$cwd_gc" ]; then
    root_gc=$(cd "$ROOT" && cd "$root_gc" 2>/dev/null && pwd -P || printf '%s' "$root_gc")
    cwd_gc=$(cd "$cp" && cd "$cwd_gc" 2>/dev/null && pwd -P || printf '%s' "$cwd_gc")
    if [ "$root_gc" = "$cwd_gc" ]; then
      cwd_top=$(git -C "$cp" rev-parse --show-toplevel 2>/dev/null || true)
      [ -n "$cwd_top" ] && cwd_top=$(cd "$cwd_top" 2>/dev/null && pwd -P || printf '%s' "$cwd_top")
      if [ -n "$cwd_top" ]; then
        wt_scope="$cwd_top${root_rel:+/$root_rel}"
        case "$cp/" in "$wt_scope/"*) return 0 ;; esac
      fi
    fi
  fi
  return 1
}

IN_SCOPE=0
cwd_in_scope "${HOOK_CWD:-}" && IN_SCOPE=1

if [ "$MODE" = gate ] && [ ! -f "$SENTINEL" ] && [ "$MANAGED_ACTIVE_ORPHAN" = 0 ]; then
  if [ "$IS_SUBAGENT_STOP" = 0 ] && [ "$IN_SCOPE" = 1 ]; then
    rm -f "$OWNER" "$ROOT"/.omnipowers/continuous-gate*.last 2>/dev/null || true
  fi
  gate_allow
fi

DEADLINE_PASSED=0
INHERITED_MANAGED_DEADLINE=0
if [ -n "$DEADLINE" ] && [ -n "$MANAGED_DL" ] && [ "$DEADLINE" = "$MANAGED_DL" ]; then
  INHERITED_MANAGED_DEADLINE=1
fi
if [ -n "$DEADLINE" ] && [ "$MANAGED_ACTIVE" = 0 ] && [ "$INHERITED_MANAGED_DEADLINE" = 0 ] && deadline_is_passed "$DEADLINE"; then
  DEADLINE_PASSED=1
fi

split_sentences() {
  LC_ALL=C tr 'A-Z' 'a-z' | LC_ALL=C awk '
    function drop_meta_quotes(s, oq, cq,   out, p, rest, q, inner) {
      out = ""
      while ((p = index(s, oq)) > 0) {
        out = out substr(s, 1, p - 1); rest = substr(s, p + length(oq))
        q = index(rest, cq)
        if (q == 0) { out = out oq rest; s = ""; break }
        inner = substr(rest, 1, q - 1)
        if (inner !~ /(告诉我一声|((我|我们)(可(以)?|将|会)|即可)(立即|立刻|马上|同步)?(推进|开工|开始|启动)|(下一步|后续)(同步状态|(我|我们)?可)|你回|请回|请直接回|请你|请您|需要你|需要您|由你|由您|要不要|是不是|需不需要|用不用|是否|推进哪|裁定|拍板|let me know|((can|will)|'\''ll) (immediately )?(advance|start|begin)|next steps? (i|we) can|reply with|respond with|which part)/)
          out = out oq inner cq
        s = substr(rest, q + length(cq))
      }
      return out s
    }
    {
      line = drop_meta_quotes($0, "“", "”"); line = drop_meta_quotes(line, "‘", "’")
      line = drop_meta_quotes(line, "`", "`"); line = drop_meta_quotes(line, "\"", "\"")
      gsub(/(。|！|？|；|[.!?;])/, "\n", line); print line
    }'
}

user_requested_mode_exit() {
  local u="${1:-}" norm
  [ -n "$u" ] || return 1
  norm=$(printf '%s\n' "$u" | split_sentences | sed -E \
    -e 's/(不要|不用|不必|不可|不得|不许|不能|别|勿|切勿|绝不|决不|禁止|严禁|未|没|非).{0,36}(退出|结束|停止|停用|关闭|取消).{0,36}(托管模式|托管|连续工作模式|连续模式|managed[[:space:]-]*mode|continuous[[:space:]-]*(work[[:space:]-]*)?mode)//g' \
    -e 's/(do[[:space:]]+not|don'\''t|never|not|without|avoid).{0,36}(exit|stop|end|disarm|cancel|leave)(ing)?[[:space:]]+(the[[:space:]]+)?(managed|continuous)([[:space:]-]*(work)?[[:space:]-]*mode)?//g')
  printf '%s\n' "$norm" | grep -qE '(退出|结束|停止|停用|关闭|取消).{0,24}(托管模式|托管|连续工作模式|连续模式|managed[[:space:]-]*mode|continuous[[:space:]-]*(work[[:space:]-]*)?mode)|(exit|stop|end|disarm|cancel|leave)[[:space:]]+(the[[:space:]]+)?(managed[[:space:]-]*mode|continuous[[:space:]-]*(work[[:space:]-]*)?mode|(managed|continuous)([[:space:]]|$))'
}

classify_pretool_cmd() {
  LC_ALL=C awk -v root="$ROOT" -v wroot="$WORK_ROOT" -v hdir="${HOME:-}" '
    function strip_priv(x) { sub(/^\/private/, "", x); return x }
    function is_own_ws(ws) { return (strip_priv(ws) == strip_priv(root) || strip_priv(ws) == strip_priv(wroot)) }
    function glob_match(target, pat,   re, i, ch) {
      if (target == pat) return 1
      if (index(pat, "*") == 0 && index(pat, "?") == 0) return 0
      re = "^"
      for (i = 1; i <= length(pat); i++) {
        ch = substr(pat, i, 1)
        if (ch == "*") re = re ".*"; else if (ch == "?") re = re "."
        else if (ch ~ /[.+^$(){}|\\\[\]]/) re = re "\\" ch; else re = re ch
      }
      return (target ~ (re "$"))
    }
    function norm_path(raw, use_rel,   p, n, i, m, segs, out, is_abs) {
      p = raw; gsub(/^["'\'']|["'\'']$/, "", p)
      if (p == "") return ""
      if (p ~ /^(\$\{?PWD\}?|\$\{?CLAUDE_PROJECT_DIR\}?)(\/|$)/) sub(/^(\$\{?PWD\}?|\$\{?CLAUDE_PROJECT_DIR\}?)/, wroot, p)
      else if (hdir != "" && p ~ /^~(\/|$)/) sub(/^~/, hdir, p)
      if (use_rel && substr(p, 1, 1) != "/" && rel_cwd != "" && !foreign_cwd) p = rel_cwd "/" p
      is_abs = (substr(p, 1, 1) == "/"); n = split(p, segs, "/"); m = 0
      for (i = 1; i <= n; i++) {
        if (segs[i] == "" || segs[i] == ".") continue
        if (segs[i] == "..") { if (m > 0 && out[m] != "..") m--; else if (!is_abs) out[++m] = ".." }
        else out[++m] = segs[i]
      }
      p = is_abs ? "/" : ""
      for (i = 1; i <= m; i++) p = p (i > 1 ? "/" : "") out[i]
      return p
    }
    function check_op(op,   p, idx, ws, subp) {
      p = norm_path(op, 1); if (p == "") return
      if (substr(p, 1, 1) == "/") {
        idx = index(p, "/.omnipowers"); if (idx == 0) idx = index(p, "/.agents"); if (idx == 0) idx = index(p, "/.claude")
        if (idx > 1) { ws = substr(p, 1, idx - 1); if (!is_own_ws(ws)) return; p = substr(p, idx + 1) }
        else return
      } else if (foreign_cwd) return
      if (p == ".omnipowers" || p == ".*" || glob_match(".omnipowers", p)) { rcwm = 1; rmm = 1; return }
      if (index(p, ".omnipowers/") == 1) {
        subp = substr(p, 13)
        if (index(subp, "/") == 0) {
          if (glob_match("continuous-mode", subp)) rcwm = 1
          if (glob_match("managed-mode", subp)) rmm = 1
        }
        return
      }
      if (p == ".*" || glob_match(".agents", p) || glob_match(".claude", p) || p ~ /^\.(agents|claude)(\/hooks(\/checkpoint\.sh|\/\*)?|\/hooks\.json|\/settings\.local\.json|\/\*)$/) { rhook = 1; return }
    }
    BEGIN { rcwm = 0; rmm = 0; rhook = 0; rel_cwd = ""; foreign_cwd = 0 }
    {
      s = $0; seg = ""; q = ""; esc = 0; nseg = 0
      for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (esc) { seg = seg c; esc = 0; continue }
        if (c == "\\" && q != "\x27") { seg = seg c; esc = 1; continue }
        if (q != "") { if (c == q) q = ""; seg = seg c; continue }
        if (c == "\"" || c == "\x27") { q = c; seg = seg c; continue }
        if (c ~ /[;&|()`]/) { segs[++nseg] = seg; seg = ""; continue }
        seg = seg c
      }
      segs[++nseg] = seg
      for (si = 1; si <= nseg; si++) {
        line = segs[si]; nt = 0; tok = ""; q = ""; esc = 0
        for (i = 1; i <= length(line); i++) {
          c = substr(line, i, 1)
          if (esc) { tok = tok c; esc = 0; continue }
          if (c == "\\" && q != "\x27") { esc = 1; continue }
          if (q != "") { if (c == q) q = ""; else tok = tok c; continue }
          if (c == "\"" || c == "\x27") { q = c; continue }
          if (c ~ /[ \t]/) { if (tok != "") { toks[++nt] = tok; tok = "" }; continue }
          tok = tok c
        }
        if (tok != "") toks[++nt] = tok
        ti = 1
        while (ti <= nt && (toks[ti] ~ /^(command|builtin|sudo|env|nohup)$/ || toks[ti] ~ /^[A-Za-z_][A-Za-z0-9_]*=/)) ti++
        if (ti > nt) continue
        cmd = toks[ti]; sub(/^.*\//, "", cmd)
        if (cmd == "cd") {
          d = (ti + 1 <= nt) ? norm_path(toks[ti + 1], 1) : ""
          if (d == "") { rel_cwd = ""; foreign_cwd = 0 }
          else if (substr(d, 1, 1) == "/") {
            rnp = strip_priv(root); dnp = strip_priv(d)
            if (dnp == rnp) { rel_cwd = ""; foreign_cwd = 0 }
            else if (index(dnp, rnp "/") == 1) { rel_cwd = substr(dnp, length(rnp) + 2); foreign_cwd = 0 }
            else { rel_cwd = ""; foreign_cwd = 1 }
          } else if (!foreign_cwd) { rel_cwd = d }
          continue
        }
        if (cmd == "git") {
          if (ti + 1 <= nt && toks[ti + 1] == "clean" && !foreign_cwd)
            for (k = ti + 2; k <= nt; k++) if (toks[k] ~ /^-[^-]*[xX]/) { rcwm = 1; rmm = 1 }
          continue
        }
        if (cmd ~ /^(rm|unlink|rmdir|trash)$/) {
          dd = 0
          for (k = ti + 1; k <= nt; k++) {
            if (!dd && toks[k] == "--") { dd = 1; continue }
            if (dd || substr(toks[k], 1, 1) != "-") check_op(toks[k])
          }
        } else if (cmd ~ /^(mv|rename)$/) {
          no = 0; dd = 0; tdir = 0
          for (k = ti + 1; k <= nt; k++) {
            if (!dd && toks[k] == "--") { dd = 1; continue }
            if (!dd && (toks[k] == "-t" || toks[k] == "--target-directory")) { tdir = 1; k++; continue }
            if (!dd && toks[k] ~ /^--target-directory=/) { tdir = 1; continue }
            if (dd || substr(toks[k], 1, 1) != "-") ops[++no] = toks[k]
          }
          for (k = 1; k <= (tdir ? no : no - 1); k++) check_op(ops[k])
        } else if (cmd == "find" && !foreign_cwd) {
          has_del = 0; has_tgt = 0; has_nf = 0; nf_hit = 0
          for (k = ti + 1; k <= nt; k++) {
            if (toks[k] ~ /^-(i)?(name|path)$/ && k + 1 <= nt) {
              has_nf = 1; np = toks[++k]; sub(/^.*\//, "", np)
              if (glob_match("continuous-mode", np) || glob_match("managed-mode", np) || glob_match("checkpoint.sh", np) || glob_match("hooks.json", np) || glob_match("settings.local.json", np) || glob_match(".omnipowers", np)) nf_hit = 1
              continue
            }
            if (toks[k] ~ /^(-delete|rm|unlink)$/) has_del = 1
            if (toks[k] == "." || toks[k] ~ /(\.omnipowers|\.agents|\.claude|checkpoint\.sh)/) has_tgt = 1
          }
          if (has_del && has_tgt && (!has_nf || nf_hit)) { rcwm = 1; rmm = 1 }
        } else if (cmd ~ /^(python|node|perl|ruby)/ && !foreign_cwd) {
          if (line ~ /(unlink|remove|rmtree|rmSync|rmdir)/) {
            if (line ~ /(continuous-mode|\.omnipowers)/) rcwm = 1
            if (line ~ /(managed-mode|\.omnipowers)/) rmm = 1
            if (line ~ /(checkpoint\.sh|hooks\.json|settings\.local\.json)/) rhook = 1
          }
        }
      }
    }
    END { printf "%d %d %d\n", rcwm, rmm, rhook }
  ' <<< "$1"
}

if [ "$MODE" = pretool ]; then
  [ ! -f "$SENTINEL" ] && [ "$MANAGED_ACTIVE" = 0 ] && gate_allow
  if [ "$IS_SUBAGENT_STOP" = 0 ] && [ -n "$EXPLICIT_OWNER" ]; then
    { mkdir -p "$(dirname "$OWNER")" && printf '%s' "$EXPLICIT_OWNER" > "$OWNER"; } 2>/dev/null || true
  fi
  if [ -n "$EFFECTIVE_SESSION" ]; then
    if [ -n "$EXPLICIT_OWNER" ] && [ "$EXPLICIT_OWNER" != "$EFFECTIVE_SESSION" ]; then
      gate_allow
    fi
    if [ -z "$EXPLICIT_OWNER" ] && [ -f "$OWNER" ] && [ "$(cat "$OWNER" 2>/dev/null)" != "$EFFECTIVE_SESSION" ]; then
      gate_allow
    fi
  fi
  if [ "$IN_SCOPE" = 0 ] && [ ! -f "$OWNER" ] && [ -z "$EXPLICIT_OWNER" ]; then
    gate_allow
  fi
  read -r removes_cwm removes_mm removes_hook <<< "$(classify_pretool_cmd "$TOOL_CMD")"
  removes_cwm=${removes_cwm:-0}; removes_mm=${removes_mm:-0}; removes_hook=${removes_hook:-0}
  [ "$removes_cwm" = 0 ] && [ "$removes_mm" = 0 ] && [ "$removes_hook" = 0 ] && gate_allow
  if [ "$removes_cwm" = 0 ] && [ "$removes_hook" = 0 ] && [ "$removes_mm" = 1 ] && [ "$MANAGED_DEADLINE_PASSED" = 1 ]; then
    gate_allow
  fi
  [ "$DEADLINE_PASSED" = 1 ] && gate_allow
  if user_requested_mode_exit "$LAST_USER_INPUT"; then
    gate_allow
  fi
fi

# The mode belongs to the session in this workspace that armed it; a foreign
# workspace session in a multi-root project must neither hijack $OWNER nor be
# blocked. Claim ownership before early fullyIdle=false exit so Turn 1 binds it.
if [ "$MODE" = gate ]; then
  if [ "$IS_SUBAGENT_STOP" = 0 ] && [ -n "$EXPLICIT_OWNER" ]; then
    { mkdir -p "$(dirname "$OWNER")" && printf '%s' "$EXPLICIT_OWNER" > "$OWNER"; } 2>/dev/null || true
  fi
  if [ "$IN_SCOPE" = 0 ]; then
    if [ -z "$EFFECTIVE_SESSION" ] || [ ! -f "$OWNER" ] || [ "$(cat "$OWNER" 2>/dev/null)" != "$EFFECTIVE_SESSION" ]; then
      gate_allow
    fi
  fi
  if [ "$IS_SUBAGENT_STOP" = 0 ] && [ -z "$EXPLICIT_OWNER" ] && [ "$MANAGED_ACTIVE" = 1 ] && [ -f "$OWNER" ] && [ "$MANAGED_FILE" -nt "$OWNER" ]; then
    if transcript_armed_root "$TRANSCRIPT_PATH"; then
      rm -f "$OWNER" 2>/dev/null || true
    fi
  fi
  if [ -n "$EFFECTIVE_SESSION" ]; then
    if [ "$IS_SUBAGENT_STOP" = 1 ]; then
      [ -n "$EXPLICIT_OWNER" ] && [ "$EXPLICIT_OWNER" != "$EFFECTIVE_SESSION" ] && gate_allow
      [ -f "$OWNER" ] && [ "$(cat "$OWNER" 2>/dev/null)" != "$EFFECTIVE_SESSION" ] && gate_allow
      if [ -z "$EXPLICIT_OWNER" ] && [ ! -f "$OWNER" ] && [ -n "$ROOT_CONV_ID" ]; then
        transcript_armed_root "$TRANSCRIPT_PATH" || gate_allow
      fi
    else
      if [ ! -f "$OWNER" ]; then
        transcript_armed_root "$TRANSCRIPT_PATH" || gate_allow
        mkdir -p "$(dirname "$OWNER")"
        ( set -C; printf '%s' "$EFFECTIVE_SESSION" > "$OWNER" ) 2>/dev/null || true
      fi
      if [ "$(cat "$OWNER" 2>/dev/null)" != "$EFFECTIVE_SESSION" ]; then
        gate_allow
      fi
    fi
  fi
  if [ "$GATE_PROTO" = antigravity ]; then
    [ "$FULLY_IDLE" = "false" ] && gate_allow
    case "$TERM_REASON" in
      ""|NO_TOOL_CALL|model_stop) ;;
      *) gate_allow ;;
    esac
  fi
  [ "$DEADLINE_PASSED" = 1 ] && gate_allow
fi

FINDINGS=()
add() { FINDINGS+=("$1"); }

[ "$DEADLINE_PASSED" = 1 ] && add "deadline passed: $DEADLINE"
[ "$MANAGED_ACTIVE_ORPHAN" = 1 ] && add "managed-mode active without .omnipowers/continuous-mode sentinel — restore .omnipowers/continuous-mode or exit managed-mode only after full delivery or deadline"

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

# Delivery is released only when all checks below produce zero findings
# (per-state block_once still prevents deadlock if a finding cannot be cleared).
EXEMPT_STATUS_RE='(^|/)(\.omnipowers/|\.agents/hooks\.json$|\.agents/hooks/checkpoint\.sh$|\.claude/hooks/checkpoint\.sh$|\.claude/settings\.local\.json$|\.claude/settings\.json$)'

# 1. Uncommitted work, per top-level module.
for repo in ${REPOS[@]+"${REPOS[@]}"}; do
  git -C "$repo" rev-parse --is-inside-work-tree >/dev/null 2>&1 || continue
  label=$(basename "$repo")
  dirty=$(git -C "$repo" -c core.quotePath=false status --porcelain -uall 2>/dev/null \
          | EXEMPT_STATUS_RE="$EXEMPT_STATUS_RE" awk '{
              exempt = ENVIRON["EXEMPT_STATUS_RE"]
              xy = substr($0, 1, 2)
              p = substr($0, 4)
              if (xy ~ /[RC]/) sub(/^.* -> /, "", p)
              if (p ~ exempt) next
              sub("/.*", "", p); print p
            }' | sort | uniq -c \
          | awk '{ printf "%s(%s) ", $2, $1 }')
  [ -n "$dirty" ] && add "uncommitted in $label: $dirty"

  # 2. Commits that exist only locally — enabled by default unless no_push=1 is set;
  #    a repository with no configured remote is not a finding.
  if [ "$NO_PUSH" != 1 ] && [ -n "$(git -C "$repo" remote 2>/dev/null)" ]; then
    if git -C "$repo" rev-parse '@{u}' >/dev/null 2>&1; then
      n=$(git -C "$repo" rev-list --count '@{u}..HEAD' 2>/dev/null)
      [ "${n:-0}" -gt 0 ] && add "unpushed in $label: $n commit(s)"
    elif git -C "$repo" rev-parse --verify HEAD >/dev/null 2>&1; then
      br=$(git -C "$repo" branch --show-current 2>/dev/null)
      if [ -n "$br" ]; then
        add "no upstream in $label: branch '$br' has never been pushed"
      else
        n=$(git -C "$repo" rev-list --count HEAD --not --remotes 2>/dev/null)
        [ "${n:-0}" -gt 0 ] && add "unpushed in $label: $n commit(s) on detached HEAD"
      fi
    fi
  fi

  # 3. Untracked files that committed code already references — run every round.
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
          pat="^ *(pub[^ ]* )?mod +${esc_stem} *;"; d=$(dirname "$f")
          [ "$d" = "." ] && scope_args=("lib.rs" "main.rs") || scope_args=("${d}.rs" "${d}/mod.rs" "${d}/lib.rs" "${d}/main.rs") ;;
        *.py) pat="(^|[^.[:alnum:]_])(import[[:space:]]+${esc_stem}([^[:alnum:]_]|$)|from[[:space:]]+[A-Za-z0-9_.]*${esc_stem}[[:space:]]+import([^[:alnum:]_]|$)|from[[:space:]]+[A-Za-z0-9_.]+[[:space:]]+import([[:space:]]+|[^#]*[^[:alnum:]_#])${esc_stem}([^[:alnum:]_]|$))" ;;
        *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs) pat="(from[[:space:]]+|import[[:space:]]+|require\([[:space:]]*|import\([[:space:]]*)['\"]([^'\"]*/)?${esc_stem}(\.[A-Za-z0-9]+)?['\"]" ;;
        *.go) pat="\"([^\"]*/)?${esc_stem}(\.go)?\"" ;;
        *.sh) pat="(^|[[:space:];&|])(source|\.)[[:space:]]+[^[:space:];]*${esc_stem}(\.sh)?([[:space:];&|]|$)" ;;
        *)    pat="[\"<][^\"<>]*${esc_stem}\.[A-Za-z0-9_]+[\">]" ;;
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
done

# 4. Open items on the declared defect checklists.
for d in ${DEFECTS[@]+"${DEFECTS[@]}"}; do
  path=""
  for cand_d in "$WORK_ROOT/$d" "$ROOT/$d" "$d"; do [ -f "$cand_d" ] && { path="$cand_d"; break; }; done
  [ -n "$path" ] || continue
  n=$(grep -c '^[[:space:]]*[-*] \[ \]' "$path" 2>/dev/null || true); n=${n:-0}
  [ "$n" -gt 0 ] && add "open items in $d: $n"
done

# 5. Active managed-mode physical reply check: block stopping to ask the user for an A/B ruling or passive go-ahead.
REPLY_VIOLATION_TAIL=""
if [ "$MODE" = gate ] && [ "$MANAGED_ACTIVE" = 1 ] && [ "$DEADLINE_PASSED" = 0 ]; then
  reply_tail="$LAST_ASSISTANT_MSG"
  if [ -z "$reply_tail" ] && [ -n "$TRANSCRIPT_PATH" ] && [ -f "$TRANSCRIPT_PATH" ]; then
    if command -v python3 >/dev/null 2>&1; then
      reply_tail=$(python3 - "$TRANSCRIPT_PATH" <<'PY' 2>/dev/null || true
import json, sys
last = ""
for raw in reversed(open(sys.argv[1], encoding="utf-8", errors="replace").read().splitlines()):
    try: o = json.loads(raw)
    except Exception: continue
    t = o.get("type")
    if t in ("USER_INPUT", "TOOL_RESULT", "user"): break
    if t == "PLANNER_RESPONSE":
        if not o.get("tool_calls"): last = str(o.get("response") or o.get("content") or "")
        break
    if t == "assistant" and isinstance(o.get("message"), dict):
        content = o["message"].get("content") or []
        if isinstance(content, list):
            if any(isinstance(c, dict) and c.get("type") == "tool_use" for c in content): break
            parts = [c.get("text", "") for c in content if isinstance(c, dict) and c.get("type") == "text"]
            if parts: last = "\n".join(parts); break
sys.stdout.write(last)
PY
)
    else
      reply_tail=$(LC_ALL=C awk '
        function unesc_q(rest,   out, i, c, esc) {
          out = ""; esc = 0; Q_END = 0
          for (i = 1; i <= length(rest); i++) {
            c = substr(rest, i, 1)
            if (esc) { out = out ((c == "n" || c == "r") ? "\n" : (c == "t" ? "\t" : c)); esc = 0; continue }
            if (c == "\\") { esc = 1; continue }
            if (c == "\"") { Q_END = i; break }
            out = out c
          }
          return out
        }
        function extract_key(line, key) {
          return match(line, "\"" key "\"[ \t]*:[ \t]*\"") ? unesc_q(substr(line, RSTART + RLENGTH)) : ""
        }
        function extract_texts(line,   rest, out, seg) {
          rest = line; out = ""
          while (match(rest, "\"text\"[ \t]*:[ \t]*\"")) {
            rest = substr(rest, RSTART + RLENGTH); seg = unesc_q(rest)
            rest = (Q_END > 0) ? substr(rest, Q_END + 1) : ""
            out = (out == "") ? seg : (out "\n" seg)
          }
          return out
        }
        /"type"[ \t]*:[ \t]*"(USER_INPUT|TOOL_RESULT|user)"/ { last = ""; next }
        /"type"[ \t]*:[ \t]*"PLANNER_RESPONSE"/ {
          if ($0 ~ /"tool_calls"[ \t]*:[ \t]*\[[ \t]*\{/) { last = ""; next }
          v = extract_key($0, "response"); if (v == "") v = extract_key($0, "content")
          last = v; next
        }
        /"type"[ \t]*:[ \t]*"assistant"/ {
          if ($0 ~ /"type"[ \t]*:[ \t]*"tool_use"/) { last = ""; next }
          v = extract_texts($0); if (v != "") last = v; next
        }
        END { printf "%s", last }
      ' "$TRANSCRIPT_PATH" 2>/dev/null || true)
    fi
  fi
  if [ -n "$reply_tail" ]; then
    reply_sanitized=$(printf '%s\n' "$reply_tail" | split_sentences | sed -E \
      -e 's/(待|等).{1,180}(推进|开始|开工|启动).{0,60}(记为|记入).{0,36}推迟(的)?操作//g; s/(记为|记入).{0,36}推迟(的)?操作.{0,60}(待|等).{1,180}(推进|开始|开工|启动)//g; s/(^|[^a-z0-9_])once[[:space:]].{1,180}(advance|start|begin).{0,60}recorded[[:space:]]+as[[:space:]]+a[[:space:]]+deferred[[:space:]]+action//g' \
      -e 's/要不要/是否要/g; s/是不是/是否/g; s/需不需要/是否需要/g; s/用不用/是否要/g; s/(不要|不用|不必|无需|无须|不需要|不请|不让|没有让|未让|没有请|未请|免去|切勿|绝不|决不|并非|不是|不会|并未).{0,180}(裁定|拍板|回(复)?[[:space:]\*`"]*([a-d1-9]|方案|选项|一个字母|两个字母)|告诉我一声|开始|开工|推进|启动)//g' \
      -e 's/(do[[:space:]]+not|don'\''t|did[[:space:]]+not|didn'\''t|will[[:space:]]+not|won'\''t|need[[:space:]]+not|no[[:space:]]+need[[:space:]]+to|without[[:space:]]+asking|never).{0,140}(reply|respond|let[[:space:]]+me[[:space:]]+know|(i|we)([[:space:]]+(can|will)|'\''ll)[[:space:]]+(immediately[[:space:]]+)?(advance|start|begin)|next[[:space:]]+steps?)([[:space:]]+with[[:space:]]+(option[[:space:]]+)?[a-d])?//g')
    if printf '%s\n' "$reply_sanitized" | grep -qE '(你回|请(直接)?回(复)?)[[:space:]\*`"]*(((方案|选项)[[:space:]\*`"]*)*)([a-d1-9]|一个字母|两个字母)|(请你|请您|需要你|需要您|由你|由您|交由你|烦请你|麻烦你)(来|先)?(裁定|拍板)|告诉我一声.{0,90}(开工|开始|推进|启动)|(待|等).{1,180}后.{0,48}((我|我们)(可(以)?|将|会)(立即|立刻|马上|同步).{0,90}(推进|开始|开工|启动)|即可(立即|立刻|马上|同步)?.{0,60}(推进|开工))|(下一步|后续)(同步状态.{0,90}(待|等)|(我|我们)?可(以)?(立即|立刻|马上|同步)?推进)|(要不要|是否(需要|希望|要)?)[[:space:]]*(我[[:space:]]*)?(现在|立刻|马上)?[[:space:]]*.{0,48}(开始|开工|推进)|(先|现在|要)?(开工)?推进哪(几块|些工作|些模块|一部分)|(reply|respond)[[:space:]]+with[[:space:]]+(option[[:space:]]+)?[a-d]([^a-z0-9_]|$)|let[[:space:]]+me[[:space:]]+know[[:space:]]+(if|when)[[:space:]]+you.{0,80}(start|begin)|(^|[^a-z0-9_])once[[:space:]].{1,180}[^a-z0-9_](i|we)([[:space:]]+(can|will)|'\''ll)[[:space:]]+(immediately[[:space:]]+)?(advance|start|begin)([^a-z0-9_]|$)|(^|[^a-z0-9_])next[[:space:]]+steps?[[:space:]]+(i|we)[[:space:]]+can[[:space:]]+(immediately[[:space:]]+)?(advance|start|begin)([^a-z0-9_]|$)|which[[:space:]]+parts?[[:space:]]+(should[[:space:]]+i|to)[[:space:]]+(start|work[[:space:]]+on)'; then
      REPLY_VIOLATION_TAIL="$reply_tail"
      add "managed-mode active: reply asks the user for a ruling or go-ahead — decide by research, record M<n>, and execute in-goal work directly without asking"
    fi
  fi
fi

if [ "${#FINDINGS[@]}" -eq 0 ]; then
  if [ "$MODE" = report ]; then
    echo "checkpoint: queue empty — nothing uncommitted, unpushed, or open."
    [ -f "$SENTINEL" ] && [ "$MET" -ge 1 ] && echo "Every acceptance item is checked and all checks are clean. Delivered → disarm now: remove the hook registration, installed checkpoint.sh, and rm -f $SENTINEL $OWNER \"$ROOT\"/.omnipowers/continuous-gate*.last"
    exit 0
  fi
  [ "$MODE" = gate ] && rm -f "$MARKER" 2>/dev/null || true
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
    echo "Every acceptance item is checked, but findings remain — clear what is"
    echo "clearable before disarming."
  fi
}

if [ "$MODE" = report ]; then report; exit 0; fi

if [ "$MODE" = pretool ]; then
  REASON="Premature sentinel removal blocked while open acceptance items or checkpoint findings remain:
$(report)"
  if [ "$GATE_PROTO" = antigravity ]; then
    emit_antigravity_decision "deny" "$REASON"
    exit 0
  fi
  printf '%s\n' "$REASON" >&2
  exit 2
fi

state_payload="$(
  printf '%s\n' "${FINDINGS[@]}"
  [ -n "$REPLY_VIOLATION_TAIL" ] && printf 'reply:%s\n' "$REPLY_VIOLATION_TAIL"
  [ -f "$SENTINEL" ] && hash_file "$SENTINEL"
  [ -f "$MANAGED_FILE" ] && hash_file "$MANAGED_FILE"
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
      | EXEMPT_STATUS_RE="$EXEMPT_STATUS_RE" awk '{
          exempt = ENVIRON["EXEMPT_STATUS_RE"]
          xy = substr($0, 1, 2)
          p = substr($0, 4)
          if (xy ~ /[RC]/) sub(/^.* -> /, "", p)
          if (p ~ exempt) next
          print $0
        }'
    git -C "$repo" diff --no-ext-diff --no-color 2>/dev/null | git hash-object --stdin 2>/dev/null || true
    git -C "$repo" diff --no-ext-diff --no-color --cached 2>/dev/null | git hash-object --stdin 2>/dev/null || true
    git -C "$repo" -c core.quotePath=false ls-files --others --exclude-standard 2>/dev/null \
      | EXEMPT_STATUS_RE="$EXEMPT_STATUS_RE" awk '$0 !~ ENVIRON["EXEMPT_STATUS_RE"]' \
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
  emit_antigravity_decision "continue" "$(report)"
  exit 0
fi
report >&2
exit 2
