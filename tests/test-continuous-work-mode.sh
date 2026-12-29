#!/usr/bin/env bash
# Continuous-work-mode gate & installation contract tests (free, isolated temp repo).
set -uo pipefail
source "$(dirname "$0")/test-helpers.sh"

echo "== continuous-work-mode =="

CKPT="$OMNIPOWERS_ROOT/skills/en/continuous-work-mode/checkpoint.sh"
TMP_DIR="$(mktemp -d)"
trap 'chmod -R u+w "$TMP_DIR" 2>/dev/null || true; rm -rf "$TMP_DIR"' EXIT
export HOME="$TMP_DIR/home" XDG_CONFIG_HOME="$TMP_DIR/xdg" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME" "$XDG_CONFIG_HOME"

REMOTE="$TMP_DIR/remote.git"
REPO="$TMP_DIR/repo"
git init -q --bare "$REMOTE"
git clone -q "$REMOTE" "$REPO"
git -C "$REPO" config user.email t@example.com
git -C "$REPO" config user.name t
printf '.omnipowers/\n' > "$REPO/.gitignore"
git -C "$REPO" add .gitignore && git -C "$REPO" commit -qm init
git -C "$REPO" push -q -u origin HEAD

mkdir -p "$REPO/.agents/hooks" "$REPO/.omnipowers"
cp "$CKPT" "$REPO/.agents/hooks/checkpoint.sh"
printf '{"continuous-work-mode":{"Stop":[{"type":"command","command":"bash %s/.agents/hooks/checkpoint.sh --gate"}]}}\n' "$REPO" > "$REPO/.agents/hooks.json"

# 1. Inert when disarmed (Antigravity protocol returns decision=stop)
out_inert="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./hooks/checkpoint.sh --gate)"
[ "$out_inert" = '{"decision":"stop"}' ] && ok "disarmed Antigravity gate outputs decision=stop" || bad "disarmed Antigravity gate got: $out_inert"

# 2. SubagentStop before parent stops does NOT hijack $OWNER or touch parent's $MARKER
printf 'goal=fix login timeout\n- [ ] fix login timeout\n' > "$REPO/.omnipowers/continuous-mode"
printf 'parent-marker-state' > "$REPO/.omnipowers/continuous-gate.last"
(cd "$REPO" && printf '{"session_id":"sub-sess-1","hook_event_name":"SubagentStop"}' | bash "$CKPT" --gate >/dev/null 2>&1) || true
[ ! -f "$REPO/.omnipowers/continuous-mode.owner" ] \
  && ok 'SubagentStop does not claim $OWNER when unclaimed' \
  || bad 'SubagentStop hijacked $OWNER'
[ "$(cat "$REPO/.omnipowers/continuous-gate.last" 2>/dev/null)" = "parent-marker-state" ] \
  && ok 'SubagentStop does not touch parent $MARKER' \
  || bad 'SubagentStop altered parent $MARKER'
rm -f "$REPO/.omnipowers/continuous-gate.last"

# 3. Arm sentinel with one open item; run from .agents/ cwd as Antigravity does
out_block="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./hooks/checkpoint.sh --gate)"
rc_block=$?
[ "$rc_block" = 0 ] && ok "Antigravity gate exits 0 on block" || bad "Antigravity gate exited $rc_block"
assert_contains "$out_block" '"decision":[[:space:]]*"continue"' "Antigravity gate returns decision=continue JSON"
assert_contains "$out_block" 'unmet: fix login timeout' "Antigravity gate includes unmet item in reason"
[ "$(cat "$REPO/.omnipowers/continuous-mode.owner" 2>/dev/null)" = "conv-a" ] \
  && ok "claims conversationId ownership" || bad "failed to record conversationId owner"

# 4. Gate's own .agents/hooks.json, checkpoint.sh, and .claude/settings.json are not flagged
mkdir -p "$REPO/.claude"
printf '{"hooks":{}}\n' > "$REPO/.claude/settings.json"
rep_exempt="$(cd "$REPO" && bash "$CKPT")"
assert_not_contains "$rep_exempt" 'uncommitted in repo:' "gate and .claude/settings.json files do not trigger uncommitted finding"
rm -rf "$REPO/.claude"

# 5. block_once releases second identical stop AND deletes $MARKER so a third (new turn) stop blocks again
out_repeat="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./hooks/checkpoint.sh --gate)"
[ "$out_repeat" = '{"decision":"stop"}' ] && ok "block_once releases second identical stop" || bad "block_once did not release: $out_repeat"
[ ! -f "$REPO/.omnipowers/continuous-gate.last" ] && ok 'block_once deletes $MARKER on release' || bad 'block_once left stale $MARKER'
out_new_turn="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_new_turn" '"decision":[[:space:]]*"continue"' 'subsequent turn does not coast on stale $MARKER'

# 5b. Further edits in the same file/directory — including same-line-count edits (x=1 -> x=2)
#     and staged (--cached) same-stat edits — produce a fresh state hash and block again (C-3)
mkdir -p "$REPO/src"
printf 'x=0\n' > "$REPO/src/work.txt"
git -C "$REPO" add src/work.txt && git -C "$REPO" commit -qm "add work.txt"
rm -f "$REPO/.omnipowers/continuous-gate.last"
printf 'x=1\n' > "$REPO/src/work.txt"
out_edit_a="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_edit_a" '"decision":[[:space:]]*"continue"' "first dirty state blocks"
printf 'x=2\n' > "$REPO/src/work.txt"
out_edit_b="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_edit_b" '"decision":[[:space:]]*"continue"' "same-line-count edit (x=1 -> x=2) produces fresh diff hash and re-blocks (C-3)"
git -C "$REPO" add src/work.txt
out_staged_a="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_staged_a" '"decision":[[:space:]]*"continue"' "staged change produces fresh cached-diff hash and blocks"
printf 'x=3\n' > "$REPO/src/work.txt"
git -C "$REPO" add src/work.txt
out_staged_b="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_staged_b" '"decision":[[:space:]]*"continue"' "same-stat staged edit (x=2 -> x=3) re-blocks (C-3)"
git -C "$REPO" reset -q HEAD -- src/work.txt
git -C "$REPO" checkout -q -- src/work.txt
rm -f "$REPO/.omnipowers/continuous-gate.last"

# 5c. Project-local SubagentStop markers with distinct agent_id values & zero TMPDIR leaks (I-1)
SUB_TMP="$TMP_DIR/sub_tmp_canary"
mkdir -p "$SUB_TMP"
rm -f "$REPO"/.omnipowers/continuous-gate.sub-*.last
TMPDIR="$SUB_TMP" bash -c 'cd "$1" && printf '\''{"session_id":"conv-a","agent_id":"agent-alpha","hook_event_name":"SubagentStop"}'\'' | bash "$2" --gate >/dev/null 2>&1' _ "$REPO" "$CKPT"
rc_sub1=$?
TMPDIR="$SUB_TMP" bash -c 'cd "$1" && printf '\''{"session_id":"conv-a","agentId":"agent-beta","hook_event_name":"SubagentStop"}'\'' | bash "$2" --gate >/dev/null 2>&1' _ "$REPO" "$CKPT"
rc_sub2=$?
[ "$rc_sub1" = 2 ] && [ "$rc_sub2" = 2 ] \
  && ok "concurrent subagents with distinct agent_id values do not clear each other's marker (I-1)" \
  || bad "distinct subagent markers collided: rc1=$rc_sub1 rc2=$rc_sub2"
[ -f "$REPO/.omnipowers/continuous-gate.sub-conv-a-agent-alpha.last" ] && [ -f "$REPO/.omnipowers/continuous-gate.sub-conv-a-agent-beta.last" ] \
  && ok "SubagentStop markers live in project-local .omnipowers/continuous-gate.sub-*.last (I-1)" \
  || bad "expected project-local continuous-gate.sub-*.last markers missing"
[ -z "$(ls -A "$SUB_TMP" 2>/dev/null)" ] \
  && ok "SubagentStop writes zero files to TMPDIR (/tmp)" \
  || bad "SubagentStop leaked files into TMPDIR: $(ls -A "$SUB_TMP")"
rm -f "$REPO"/.omnipowers/continuous-gate*.last

# 6. Another conversationId is ignored
out_other="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-b","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./hooks/checkpoint.sh --gate)"
[ "$out_other" = '{"decision":"stop"}' ] && ok "foreign conversationId is allowed to stop" || bad "foreign conversationId blocked: $out_other"

# 7. Antigravity hooks.md compliance: MAX_INVOCATIONS, MAX_FORCED_INVOCATIONS, MAX_TOKEN_BUDGET_EXCEEDED,
#    ERROR, USER_CANCELED, TERMINAL_STEP_TYPE, TERMINAL_CUSTOM_HOOK, INJECTED_RESPONSE, and fullyIdle=false all stop
out_busy="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":false}' | bash ./hooks/checkpoint.sh --gate)"
[ "$out_busy" = '{"decision":"stop"}' ] && ok "fullyIdle=false lets agent await tracked background work" || bad "fullyIdle=false blocked: $out_busy"

for tr in MAX_INVOCATIONS MAX_FORCED_INVOCATIONS MAX_TOKEN_BUDGET_EXCEEDED ERROR USER_CANCELED TERMINAL_STEP_TYPE TERMINAL_CUSTOM_HOOK INJECTED_RESPONSE error max_steps_exceeded; do
  out_tr="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"%s","fullyIdle":true}' "$tr" | bash ./hooks/checkpoint.sh --gate)"
  if [ "$out_tr" != '{"decision":"stop"}' ]; then
    bad "terminationReason=$tr was blocked: $out_tr"
  fi
done
ok "all non-normal Antigravity terminationReason values (including MAX_INVOCATIONS) stop immediately"

# 7b. Large (>20KB) stdin payload and top-level JSON parsing accuracy
rm -f "$REPO/.omnipowers/continuous-gate.last"
big_pad="$(python3 -c 'print("x" * 22000)')"
out_big="$(cd "$REPO/.agents" && printf '{"lastUserInput":"%s","conversationId":"conv-a","terminationReason":"MAX_INVOCATIONS","fullyIdle":true}' "$big_pad" | bash ./hooks/checkpoint.sh --gate)"
[ "$out_big" = '{"decision":"stop"}' ] && ok "full stdin >16KB parsed without truncation" || bad ">16KB stdin failed: $out_big"

# 7c. Documented normal finish (model_stop) is gated; outside-repo cwd resolves via script path
rm -f "$REPO/.omnipowers/continuous-gate.last"
out_model="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"model_stop","fullyIdle":true}' | bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_model" '"decision":[[:space:]]*"continue"' "terminationReason=model_stop is gated"

rm -f "$REPO/.omnipowers/continuous-gate.last"
out_far="$(cd "$TMP_DIR" && printf '{"conversationId":"conv-a","terminationReason":"model_stop","fullyIdle":true}' | bash "$REPO/.agents/hooks/checkpoint.sh" --gate)"
assert_contains "$out_far" 'unmet: fix login timeout' "gate resolves the project from its own path when cwd is outside it"

# 8. Claude Code protocol still works even if user text mentions "conversationId" (both python3 and no-python3 fallback)
rm -f "$REPO/.omnipowers/continuous-mode.owner" "$REPO/.omnipowers/continuous-gate.last"
claude_err="$(cd "$REPO" && printf '{"session_id":"sess-1","prompt":"check \\"conversationId\\" field"}' | bash "$CKPT" --gate 2>&1 >/dev/null)"
rc_claude=$?
[ "$rc_claude" = 2 ] && ok "Claude Code gate exits 2 and ignores nested/string conversationId text" || bad "Claude Code gate exited $rc_claude"
assert_contains "$claude_err" 'unmet: fix login timeout' "Claude Code gate writes findings to stderr"

# 9. local commits trigger unpushed finding by default; no_push=1 opts out; repo without remote is not a finding
#    (Repo currently has 1 unpushed local commit "add work.txt")
printf 'goal=fix login timeout\n- [ ] fix login timeout\n' > "$REPO/.omnipowers/continuous-mode"
rep_unpushed="$(cd "$REPO" && bash "$CKPT")"
assert_contains "$rep_unpushed" 'unpushed in repo: 1 commit' "unpushed local commits are flagged by default"

printf 'goal=fix login timeout\nno_push = 1   # explicit opt-out\n- [ ] fix login timeout\n' > "$REPO/.omnipowers/continuous-mode"
rep_nopush="$(cd "$REPO" && bash "$CKPT")"
assert_not_contains "$rep_nopush" 'unpushed in repo' "no_push=1 suppresses unpushed check and strips inline # comment"

NOREMOTE_REPO="$TMP_DIR/noremote"
git init -q "$NOREMOTE_REPO"
git -C "$NOREMOTE_REPO" config user.email t@example.com
git -C "$NOREMOTE_REPO" config user.name t
printf '.omnipowers/\n' > "$NOREMOTE_REPO/.gitignore"
git -C "$NOREMOTE_REPO" add .gitignore && git -C "$NOREMOTE_REPO" commit -qm init
mkdir -p "$NOREMOTE_REPO/.omnipowers"
printf 'goal=local only\n- [ ] work\n' > "$NOREMOTE_REPO/.omnipowers/continuous-mode"
rep_noremote="$(cd "$NOREMOTE_REPO" && bash "$CKPT")"
assert_not_contains "$rep_noremote" 'unpushed in |no upstream in ' "repository with no remote is not flagged for unpushed/no-upstream"
rm -rf "$NOREMOTE_REPO"
git -C "$REPO" push -q origin HEAD

# 10. --gate does NOT auto-allow when all acceptance items are checked (- [x]) if findings remain;
#     block_once still prevents deadlock on repeated identical state, and clean state releases immediately
rm -f "$REPO/.omnipowers/continuous-mode.owner" "$REPO/.omnipowers/continuous-gate.last"
printf 'goal=deliver feature\n- [x] feature landed\n' > "$REPO/.omnipowers/continuous-mode"
printf 'untracked_note\n' > "$REPO/notes_extra.txt"
out_delivered_dirty="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_delivered_dirty" '"decision":[[:space:]]*"continue"' "gate blocks even when all items are checked if uncommitted findings remain"
assert_contains "$out_delivered_dirty" 'uncommitted in repo: notes_extra\.txt\(1\)' "gate reports uncommitted finding when all items are checked"
out_delivered_repeat="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./hooks/checkpoint.sh --gate)"
[ "$out_delivered_repeat" = '{"decision":"stop"}' ] && ok "block_once still releases second identical stop when findings cannot be cleared" || bad "block_once failed on delivered dirty repeat: $out_delivered_repeat"
rm -f "$REPO/notes_extra.txt"
out_delivered_clean="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./hooks/checkpoint.sh --gate)"
[ "$out_delivered_clean" = '{"decision":"stop"}' ] && ok "gate releases when all acceptance items are checked and all checks are clean" || bad "gate blocked clean delivered state: $out_delivered_clean"

# 11. Sentinel deadline= support (expired deadline reports in report mode and allows stop in --gate)
printf 'goal=timed run\ndeadline=2020-01-01T00:00Z # past UTC\n- [ ] long backlog item\n' > "$REPO/.omnipowers/continuous-mode"
rep_dl="$(cd "$REPO" && bash "$CKPT")"
assert_contains "$rep_dl" 'deadline passed: 2020-01-01T00:00Z' "report mode surfaces passed deadline"
out_dl_gate="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./hooks/checkpoint.sh --gate)"
[ "$out_dl_gate" = '{"decision":"stop"}' ] && ok "expired deadline allows stop in --gate mode" || bad "expired deadline blocked stop: $out_dl_gate"

# 11b. Shell fallback (no python3 on PATH): ISO-8601 deadline= parsing + CRLF \r JSON escaping + Claude Code string conversationId (I-2)
NO_PY_BIN="$TMP_DIR/no_py_bin"
mkdir -p "$NO_PY_BIN"
for tool in bash sh git date grep sed awk tr sort uniq wc head cat rm mkdir dirname basename pwd readlink cksum shasum sha1sum locale; do
  tp="$(command -v "$tool" 2>/dev/null || true)"
  [ -n "$tp" ] && ln -sf "$tp" "$NO_PY_BIN/$tool"
done
rm -f "$REPO/.omnipowers/continuous-mode.owner" "$REPO/.omnipowers/continuous-gate.last"
printf 'goal=nopy claude check\n- [ ] fix nopy claude\n' > "$REPO/.omnipowers/continuous-mode"
claude_nopy_out="$(cd "$REPO" && printf '{"session_id":"sess-1","prompt":"inspect \\"conversationId\\" payload"}' | POSIXLY_CORRECT=1 PATH="$NO_PY_BIN" "$NO_PY_BIN/bash" "$CKPT" --gate 2>/dev/null)"
rc_claude_nopy=$?
[ "$rc_claude_nopy" = 2 ] && [ -z "$claude_nopy_out" ] \
  && ok "Claude Code shell fallback (no python3) exits 2 even when prompt quotes \"conversationId\"" \
  || bad "Claude Code shell fallback misdetected Antigravity protocol: rc=$rc_claude_nopy out=$claude_nopy_out"
printf 'conv-a' > "$REPO/.omnipowers/continuous-mode.owner"
rm -f "$REPO/.omnipowers/continuous-gate.last"
printf 'goal=timed run\ndeadline=2020-01-01T00:00Z # past UTC\n- [ ] long backlog item\n' > "$REPO/.omnipowers/continuous-mode"
out_dl_nopy_past="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | POSIXLY_CORRECT=1 PATH="$NO_PY_BIN" "$NO_PY_BIN/bash" ./hooks/checkpoint.sh --gate)"
[ "$out_dl_nopy_past" = '{"decision":"stop"}' ] \
  && ok "shell fallback (no python3, POSIXLY_CORRECT=1) parses expired ISO-8601 YYYY-MM-DDTHH:MMZ deadline (I-2)" \
  || bad "shell fallback failed on expired ISO-8601 deadline: $out_dl_nopy_past"

rm -f "$REPO"/.omnipowers/continuous-gate*.last
printf 'goal=crlf \\path "quoted"\ttab\r\ndeadline=2099-01-01T00:00Z\r\n- [ ] crlf C:\\foo\\bar item\r\n' > "$REPO/.omnipowers/continuous-mode"
out_nopy_crlf="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | POSIXLY_CORRECT=1 PATH="$NO_PY_BIN" "$NO_PY_BIN/bash" ./hooks/checkpoint.sh --gate)"
if printf '%s' "$out_nopy_crlf" | python3 -c 'import json, sys; d = json.loads(sys.stdin.read()); r = d.get("reason", ""); sys.exit(0 if d.get("decision") == "continue" and "unmet: crlf C:\\foo\\bar item" in r and "\\path \"quoted\"\ttab" in r and "\r" not in r else 1)'; then
  ok "shell fallback parses future ISO-8601 deadline, strips item CR, and escapes backslashes/quotes under POSIXLY_CORRECT awk"
else
  bad "shell fallback CRLF/backslash/future deadline produced invalid JSON: $out_nopy_crlf"
fi
rm -f "$REPO"/.omnipowers/continuous-gate*.last

# 11c. expired .omnipowers/managed-mode deadline has no effect on checkpoint.sh
printf 'deadline=2020-01-01T00:00Z\n' > "$REPO/.omnipowers/managed-mode"
printf 'goal=continue after managed\n- [ ] finish remaining work\n' > "$REPO/.omnipowers/continuous-mode"
rep_expired_managed="$(cd "$REPO" && bash "$CKPT")"
assert_not_contains "$rep_expired_managed" 'deadline passed' "expired .omnipowers/managed-mode deadline is ignored in report mode"
out_expired_managed_gate="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_expired_managed_gate" '"decision":[[:space:]]*"continue"' "expired .omnipowers/managed-mode deadline does not release --gate"
rm -f "$REPO/.omnipowers/managed-mode" "$REPO"/.omnipowers/continuous-gate*.last

# 12. Worktree sentinel discovery via --git-common-dir + worktree defects= priority + relative repo= from .agents/ (I-3)
printf '## Defects\n- [ ] tracked defect item\n' > "$REPO/defects.md"
git -C "$REPO" add defects.md && git -C "$REPO" commit -qm "add defects.md"
WT_DIR="$TMP_DIR/wt-feature"
git -C "$REPO" worktree add -q -b wt-branch "$WT_DIR"
printf '## Defects\n- [x] tracked defect item\n' > "$WT_DIR/defects.md"
git -C "$WT_DIR" add defects.md && git -C "$WT_DIR" commit -qm "resolve defect in worktree"

printf 'goal=worktree goal\ndefects=defects.md\n- [x] finish wt item\n' > "$REPO/.omnipowers/continuous-mode"
rep_wt="$(cd "$WT_DIR" && bash "$CKPT")"
assert_contains "$rep_wt" 'Mode goal: worktree goal' "linked worktree discovers sentinel via --git-common-dir"
assert_not_contains "$rep_wt" 'open items in defects\.md' "linked worktree prioritizes its own updated defects= file over main checkout (I-3)"
rep_main_def="$(cd "$REPO" && bash "$CKPT")"
assert_contains "$rep_main_def" 'open items in defects\.md: 1' "main checkout still reports its own unresolved defects= file"
git -C "$REPO" worktree remove -f "$WT_DIR"
git -C "$REPO" branch -D wt-branch >/dev/null 2>&1 || true
printf '## Defects\n- [x] tracked defect item\n' > "$REPO/defects.md"
git -C "$REPO" add defects.md && git -C "$REPO" commit -qm "close defect on main"

PEER_REPO="$TMP_DIR/peer-repo"
git init -q "$PEER_REPO"
git -C "$PEER_REPO" config user.email t@example.com
git -C "$PEER_REPO" config user.name t
printf 'dirty peer\n' > "$PEER_REPO/peer.txt"
printf 'goal=multi-repo\nrepo=../peer-repo\n- [ ] check peer\n' > "$REPO/.omnipowers/continuous-mode"
rm -f "$REPO"/.omnipowers/continuous-gate*.last
out_rel_repo="$(cd "$REPO/.agents" && printf '{"conversationId":"conv-a","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_rel_repo" 'uncommitted in peer-repo: peer\.txt\(1\)' "relative repo= resolves against ROOT even when --gate runs from .agents/ cwd (I-3)"
rm -rf "$PEER_REPO"
rm -f "$REPO"/.omnipowers/continuous-gate*.last

# 13. Check #3: JS/TS and Python untracked referenced files + root Rust mod run every round even when UNMET > 0
printf "import { runHelper } from './js_untracked_mod';\nexport function entryMain() { return runHelper(); }\n" > "$REPO/src/app.ts"
printf "from pkg import py_untracked_helper\n" > "$REPO/src/app.py"
printf "pub mod rs_root_mod;\n" > "$REPO/lib.rs"
git -C "$REPO" add src/app.ts src/app.py lib.rs && git -C "$REPO" commit -qm "commit importers"

printf "export function runHelper() { return 1; }\n" > "$REPO/src/js_untracked_mod.ts"
printf "def call_it(): return 2\n" > "$REPO/src/py_untracked_helper.py"
printf "pub fn root_fn() {}\n" > "$REPO/rs_root_mod.rs"
printf 'goal=check untracked imports\n- [ ] still working\n' > "$REPO/.omnipowers/continuous-mode"
rep_untracked="$(cd "$REPO" && bash "$CKPT")"
assert_contains "$rep_untracked" 'untracked but referenced by committed code: src/js_untracked_mod\.ts' "detects untracked TS module imported by committed TS while items are open"
assert_contains "$rep_untracked" 'untracked but referenced by committed code: src/py_untracked_helper\.py' "detects untracked Python module imported via from-import while items are open"
assert_contains "$rep_untracked" 'untracked but referenced by committed code: rs_root_mod\.rs' "detects untracked root Rust module while items are open"
rm -f "$REPO/src/js_untracked_mod.ts" "$REPO/src/py_untracked_helper.py" "$REPO/rs_root_mod.rs"

# 14. Delivered empty-queue report disarm hint includes continuous-gate*.last (I-1)
git -C "$REPO" push -q origin HEAD
printf 'goal=all clean\n- [x] shipped\n' > "$REPO/.omnipowers/continuous-mode"
rep_disarm="$(cd "$REPO" && bash "$CKPT")"
assert_contains "$rep_disarm" 'checkpoint: queue empty — nothing uncommitted, unpushed, or open\.' "empty-queue message matches active checks"
assert_contains "$rep_disarm" 'continuous-gate\*\.last' "disarm hint cleans up continuous-gate*.last markers (I-1)"

# 15. Content checks on installing-the-gate.md (en & zh-CN)
en_gate="$(cat "$OMNIPOWERS_ROOT/skills/en/continuous-work-mode/installing-the-gate.md")"
zh_gate="$(cat "$OMNIPOWERS_ROOT/skills/zh-CN/continuous-work-mode/installing-the-gate.md")"
assert_contains "$en_gate" '\.agents/hooks\.json' "en installing-the-gate documents .agents/hooks.json"
assert_contains "$zh_gate" '\.agents/hooks\.json' "zh-CN installing-the-gate documents .agents/hooks.json"

# 16. block_once re-blocks when HEAD advances via a new commit while acceptance item stays open (Pass-3 I-1)
rm -f "$REPO/.omnipowers/continuous-gate"*.last "$REPO/.omnipowers/continuous-mode.owner"
printf 'goal=ship v2\n- [ ] finish v2\n' > "$REPO/.omnipowers/continuous-mode"
out_c1="$(cd "$REPO" && printf '{"conversationId":"c-head","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$CKPT" --gate)"
assert_contains "$out_c1" '"decision":[[:space:]]*"continue"' "stop #1 blocks on open item at commit 1"
printf 'pub fn v2_step() {}\n' > "$REPO/src/v2.rs"
git -C "$REPO" add src/v2.rs && git -C "$REPO" commit -qm "advance HEAD while item still open"
out_c2="$(cd "$REPO" && printf '{"conversationId":"c-head","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$CKPT" --gate)"
assert_contains "$out_c2" '"decision":[[:space:]]*"continue"' "stop #2 re-blocks after HEAD commit advances (not mistaken for unchanged state)"

# 17. Dangling untracked symlink sorted before untracked source file does not abort hash-object or bypass block_once (Pass-4 I-1)
rm -f "$REPO/.omnipowers/continuous-gate"*.last
ln -s /nonexistent/broken/target "$REPO/aaa_dangling_link"
printf 'x = 1\n' > "$REPO/zzz_untracked.py"
out_l1="$(cd "$REPO" && printf '{"conversationId":"c-head","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$CKPT" --gate)"
assert_contains "$out_l1" '"decision":[[:space:]]*"continue"' "stop #1 blocks with dangling symlink + untracked file"
printf 'x = 2\n' > "$REPO/zzz_untracked.py"
out_l2="$(cd "$REPO" && printf '{"conversationId":"c-head","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$CKPT" --gate)"
assert_contains "$out_l2" '"decision":[[:space:]]*"continue"' "stop #2 re-blocks when untracked file after dangling symlink changes"
rm -f "$REPO/aaa_dangling_link" "$REPO/zzz_untracked.py"

# 18. Global skill symlink invoked from a non-Git directory NEVER leaks back into omnipowers repo (Pass-7 I-1)
NONGIT_DIR="$TMP_DIR/non_git_workspace"
GLOBAL_SKILLS="$TMP_DIR/global_skills"
mkdir -p "$NONGIT_DIR" "$GLOBAL_SKILLS"
ln -s "$OMNIPOWERS_ROOT/skills/zh-CN/continuous-work-mode" "$GLOBAL_SKILLS/continuous-work-mode"
out_ng_rep="$(cd "$NONGIT_DIR" && bash "$GLOBAL_SKILLS/continuous-work-mode/checkpoint.sh")"
[ -z "$out_ng_rep" ] \
  && ok "global skill symlink invoked in disarmed non-Git directory does not leak omnipowers repo state" \
  || bad "global skill symlink leaked repo state in non-Git dir: $out_ng_rep"
out_ng_gate="$(cd "$NONGIT_DIR" && printf '{"conversationId":"c-ng","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$GLOBAL_SKILLS/continuous-work-mode/checkpoint.sh" --gate)"
[ "$out_ng_gate" = '{"decision":"stop"}' ] \
  && ok "global skill symlink --gate in disarmed non-Git directory allows stop without touching omnipowers repo" \
  || bad "global skill symlink --gate leaked repo state in non-Git dir: $out_ng_gate"

mkdir -p "$NONGIT_DIR/.omnipowers"
printf 'goal=non-git goal\n- [ ] non-git task\n' > "$NONGIT_DIR/.omnipowers/continuous-mode"
out_ng_armed="$(cd "$NONGIT_DIR" && bash "$GLOBAL_SKILLS/continuous-work-mode/checkpoint.sh")"
assert_contains "$out_ng_armed" "unmet: non-git task" "armed non-Git project directory reports its own sentinel via global skill symlink"
out_ng_armed_gate1="$(cd "$NONGIT_DIR" && printf '{"conversationId":"c-ng","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$GLOBAL_SKILLS/continuous-work-mode/checkpoint.sh" --gate)"
assert_contains "$out_ng_armed_gate1" '"decision":[[:space:]]*"continue"' "armed non-Git project directory --gate blocks on first stop"
out_ng_armed_gate2="$(cd "$NONGIT_DIR" && printf '{"conversationId":"c-ng","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$GLOBAL_SKILLS/continuous-work-mode/checkpoint.sh" --gate)"
[ "$out_ng_armed_gate2" = '{"decision":"stop"}' ] \
  && ok "armed non-Git project directory --gate releases second identical stop via block_once" \
  || bad "armed non-Git project directory --gate failed block_once release: $out_ng_armed_gate2"

# 19. Monorepo subdirectory <project-root> resolves its own sentinel, normalizes REPOS to Git worktree root,
#     exempts subdir gate files, and re-blocks on sibling-dir untracked edits (Pass-8/9)
rm -rf "$REPO/.omnipowers"
SUBPROJ="$REPO/apps/web"
mkdir -p "$SUBPROJ/.omnipowers" "$SUBPROJ/.agents/hooks" "$SUBPROJ/src" "$REPO/packages/shared"
cp "$CKPT" "$SUBPROJ/.agents/hooks/checkpoint.sh"
printf '{"continuous-work-mode":{"Stop":[]}}\n' > "$SUBPROJ/.agents/hooks.json"
printf 'goal=subproject goal\n- [ ] subproject item\n' > "$SUBPROJ/.omnipowers/continuous-mode"
out_sub_gate="$(cd "$SUBPROJ" && printf '{"conversationId":"c-sub","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./.agents/hooks/checkpoint.sh --gate)"
assert_contains "$out_sub_gate" "unmet: subproject item" "monorepo subdirectory <project-root> resolves its own sentinel instead of outer git root"
rm -f "$SUBPROJ/.omnipowers/continuous-gate"*.last
out_sub_far="$(cd "$TMP_DIR" && printf '{"conversationId":"c-sub","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$SUBPROJ/.agents/hooks/checkpoint.sh" --gate)"
assert_contains "$out_sub_far" "unmet: subproject item" "monorepo subdirectory hook resolves via HOOK_PARENT even when cwd is outside repo"
rep_sub="$(cd "$SUBPROJ" && bash ./.agents/hooks/checkpoint.sh)"
assert_not_contains "$rep_sub" "uncommitted in " "monorepo subdirectory hook and .omnipowers files are exempted from uncommitted report"

# Sibling directory untracked edit changes state digest and re-blocks block_once
rm -f "$SUBPROJ/.omnipowers/continuous-gate"*.last
printf 'v = 1\n' > "$REPO/packages/shared/sibling_untracked.py"
out_sib1="$(cd "$SUBPROJ" && printf '{"conversationId":"c-sub","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./.agents/hooks/checkpoint.sh --gate)"
assert_contains "$out_sib1" '"decision":[[:space:]]*"continue"' "monorepo stop #1 blocks with sibling untracked file"
printf 'v = 2\n' > "$REPO/packages/shared/sibling_untracked.py"
out_sib2="$(cd "$SUBPROJ" && printf '{"conversationId":"c-sub","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash ./.agents/hooks/checkpoint.sh --gate)"
assert_contains "$out_sib2" '"decision":[[:space:]]*"continue"' "monorepo stop #2 re-blocks when sibling-dir untracked file changes"
rm -f "$REPO/packages/shared/sibling_untracked.py"
rm -rf "$SUBPROJ" "$REPO/packages"

# 20. Disarmed repository with dirty files does not falsely print 'Every acceptance item is checked. Delivered -> disarm now' (Pass-8 I-2)
printf 'scratch_dirty\n' > "$REPO/dirty_disarmed.txt"
rep_disarmed="$(cd "$REPO" && bash "$CKPT")"
assert_not_contains "$rep_disarmed" "Every acceptance item is checked" "disarmed repo report omits misleading 'Every acceptance item is checked' footer"
rm -f "$REPO/dirty_disarmed.txt"

# 21. Read-only .omnipowers fail-opens cleanly when $MARKER cannot be persisted instead of deadlocking (Pass-10 M-1)
if [ "$(id -u 2>/dev/null || echo 1)" != "0" ]; then
  mkdir -p "$REPO/.omnipowers"
  printf 'goal=ro goal\n- [ ] ro open item\n' > "$REPO/.omnipowers/continuous-mode"
  printf 'c-ro' > "$REPO/.omnipowers/continuous-mode.owner"
  chmod 555 "$REPO/.omnipowers"
  out_ro="$(cd "$REPO" && printf '{"conversationId":"c-ro","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$CKPT" --gate)"
  chmod 755 "$REPO/.omnipowers"
  [ "$out_ro" = '{"decision":"stop"}' ] \
    && ok "read-only .omnipowers fail-opens cleanly when marker cannot be written" \
    || bad "read-only .omnipowers blocked without persisting marker: $out_ro"
  rm -rf "$REPO/.omnipowers"
fi

# 22. Detached HEAD unpushed check: all-remote detached HEAD is clean; local detached commit is flagged and gated
DETACH_REPO="$TMP_DIR/detach_repo"
git clone -q "$REMOTE" "$DETACH_REPO"
git -C "$DETACH_REPO" config user.email t@example.com
git -C "$DETACH_REPO" config user.name t
mkdir -p "$DETACH_REPO/.omnipowers"
printf 'goal=detached head check\n- [x] shipped\n' > "$DETACH_REPO/.omnipowers/continuous-mode"
git -C "$DETACH_REPO" checkout -q --detach HEAD
rep_detach_clean="$(cd "$DETACH_REPO" && bash "$CKPT")"
assert_not_contains "$rep_detach_clean" 'unpushed in |no upstream in ' "detached HEAD whose commits are all on a remote gives no unpushed finding"
out_detach_clean_gate="$(cd "$DETACH_REPO" && printf '{"conversationId":"c-detach","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$CKPT" --gate)"
[ "$out_detach_clean_gate" = '{"decision":"stop"}' ] \
  && ok "detached HEAD with all commits on remote allows stop in --gate" \
  || bad "detached HEAD with all commits on remote was blocked: $out_detach_clean_gate"

printf 'local detached change\n' > "$DETACH_REPO/detached_only.txt"
git -C "$DETACH_REPO" add detached_only.txt && git -C "$DETACH_REPO" commit -qm "detached local commit"
rep_detach_local="$(cd "$DETACH_REPO" && bash "$CKPT")"
assert_contains "$rep_detach_local" 'unpushed in detach_repo: 1 commit\(s\) on detached HEAD' "detached HEAD local unpushed commit is flagged in report mode"
out_detach_local_gate="$(cd "$DETACH_REPO" && printf '{"conversationId":"c-detach","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$CKPT" --gate)"
assert_contains "$out_detach_local_gate" '"decision":[[:space:]]*"continue"' "detached HEAD local unpushed commit blocks in --gate mode"
rm -rf "$DETACH_REPO"

# 23. Exempt regex literal dots: lookalike paths are neither exempted from uncommitted check nor dropped from state digest
EXEMPT_REPO="$TMP_DIR/exempt_repo"
git clone -q "$REMOTE" "$EXEMPT_REPO"
git -C "$EXEMPT_REPO" config user.email t@example.com
git -C "$EXEMPT_REPO" config user.name t
mkdir -p "$EXEMPT_REPO/.omnipowers" "$EXEMPT_REPO/xomnipowers" "$EXEMPT_REPO/Xagents"
printf 'goal=exempt literal dot check\n- [x] done\n' > "$EXEMPT_REPO/.omnipowers/continuous-mode"
printf 'important v1\n' > "$EXEMPT_REPO/xomnipowers/important.txt"
printf 'hooks v1\n' > "$EXEMPT_REPO/Xagents/hooksXjson"
rep_lookalike="$(cd "$EXEMPT_REPO" && bash "$CKPT")"
assert_contains "$rep_lookalike" 'uncommitted in exempt_repo:.*xomnipowers\(1\)' "lookalike xomnipowers/ path is not exempted from uncommitted check"
assert_contains "$rep_lookalike" 'uncommitted in exempt_repo:.*Xagents\(1\)' "lookalike Xagents/hooksXjson path is not exempted from uncommitted check"

# State digest coverage: editing untracked lookalike files changes state_payload and re-blocks block_once
printf 'goal=exempt digest check\n- [ ] keep working\n' > "$EXEMPT_REPO/.omnipowers/continuous-mode"
rm -f "$EXEMPT_REPO/.omnipowers/continuous-gate"*.last "$EXEMPT_REPO/.omnipowers/continuous-mode.owner"
out_ex1="$(cd "$EXEMPT_REPO" && printf '{"conversationId":"c-exempt","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$CKPT" --gate)"
assert_contains "$out_ex1" '"decision":[[:space:]]*"continue"' "stop #1 blocks with lookalike untracked files present"
printf 'important v2\n' > "$EXEMPT_REPO/xomnipowers/important.txt"
out_ex2="$(cd "$EXEMPT_REPO" && printf '{"conversationId":"c-exempt","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$CKPT" --gate)"
assert_contains "$out_ex2" '"decision":[[:space:]]*"continue"' "stop #2 re-blocks when untracked xomnipowers/important.txt changes in state digest"
printf 'hooks v2\n' > "$EXEMPT_REPO/Xagents/hooksXjson"
out_ex3="$(cd "$EXEMPT_REPO" && printf '{"conversationId":"c-exempt","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$CKPT" --gate)"
assert_contains "$out_ex3" '"decision":[[:space:]]*"continue"' "stop #3 re-blocks when untracked Xagents/hooksXjson changes in state digest"
rm -rf "$EXEMPT_REPO"

# 24. Empty-queue release clears $MARKER so re-entering the same open state blocks on first stop
REOPEN_REPO="$TMP_DIR/reopen_repo"
git clone -q "$REMOTE" "$REOPEN_REPO"
git -C "$REOPEN_REPO" config user.email t@example.com
git -C "$REOPEN_REPO" config user.name t
mkdir -p "$REOPEN_REPO/.omnipowers"
printf 'goal=reopen marker check\n- [ ] item A\n' > "$REOPEN_REPO/.omnipowers/continuous-mode"
out_ro1="$(cd "$REOPEN_REPO" && printf '{"conversationId":"c-reopen","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$CKPT" --gate)"
assert_contains "$out_ro1" '"decision":[[:space:]]*"continue"' "stop #1 blocks on open item A and writes marker"
printf 'goal=reopen marker check\n- [x] item A\n' > "$REOPEN_REPO/.omnipowers/continuous-mode"
out_ro2="$(cd "$REOPEN_REPO" && printf '{"conversationId":"c-reopen","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$CKPT" --gate)"
[ "$out_ro2" = '{"decision":"stop"}' ] \
  && ok "stop #2 releases when queue becomes empty" \
  || bad "stop #2 did not release on empty queue: $out_ro2"
[ ! -f "$REOPEN_REPO/.omnipowers/continuous-gate.last" ] \
  && ok 'empty-queue release removes stale $MARKER' \
  || bad 'empty-queue release left stale $MARKER behind'
printf 'goal=reopen marker check\n- [ ] item A\n' > "$REOPEN_REPO/.omnipowers/continuous-mode"
out_ro3="$(cd "$REOPEN_REPO" && printf '{"conversationId":"c-reopen","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' | bash "$CKPT" --gate)"
assert_contains "$out_ro3" '"decision":[[:space:]]*"continue"' "stop #3 blocks again when item A is re-opened after empty-queue release"
rm -rf "$REOPEN_REPO"

# 25. Multi-workspace Antigravity isolation: foreign workspace cwd does NOT hijack $OWNER when arming session stops with fullyIdle=false first
MW_REPO="$TMP_DIR/ws_primary_repo"
OTHER_WS="$TMP_DIR/ws_sibling_repo"
git clone -q "$REMOTE" "$MW_REPO"
git -C "$MW_REPO" config user.email t@example.com
git -C "$MW_REPO" config user.name t
mkdir -p "$MW_REPO/.agents/hooks" "$MW_REPO/.omnipowers" "$OTHER_WS"
cp "$CKPT" "$MW_REPO/.agents/hooks/checkpoint.sh"
printf 'goal=24h managed goal\n- [ ] wire feature UI and tests\n' > "$MW_REPO/.omnipowers/continuous-mode"
# Step A: Primary session finishes Turn 1 with background tasks running (fullyIdle=false, cwd=MW_REPO)
out_mw_p1="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-primary","cwd":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":false}' "$MW_REPO" | bash ./hooks/checkpoint.sh --gate)"
[ "$out_mw_p1" = '{"decision":"stop"}' ] && ok "arming session with fullyIdle=false is allowed to await background tasks" || bad "fullyIdle=false blocked: $out_mw_p1"
# Step B: Sibling workspace session finishes a turn (fullyIdle=true, cwd=OTHER_WS) while hooks.json runs from MW_REPO/.agents
out_mw_serv="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-sibling","cwd":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$OTHER_WS" | bash ./hooks/checkpoint.sh --gate)"
[ "$out_mw_serv" = '{"decision":"stop"}' ] \
  && ok "foreign workspace cwd session is NOT blocked by another workspace's continuous-mode hook" \
  || bad "foreign workspace session was falsely blocked: $out_mw_serv"
[ "$(cat "$MW_REPO/.omnipowers/continuous-mode.owner" 2>/dev/null)" != "conv-sibling" ] \
  && ok "foreign workspace session did NOT hijack continuous-mode.owner" \
  || bad "foreign workspace session hijacked continuous-mode.owner"
# Step C: Primary session stops idle (fullyIdle=true, cwd=MW_REPO) and MUST be gated
out_mw_p2="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-primary","cwd":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" | bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_mw_p2" '"decision":[[:space:]]*"continue"' "owning workspace session is gated after foreign workspace stop"
[ "$(cat "$MW_REPO/.omnipowers/continuous-mode.owner" 2>/dev/null)" = "conv-primary" ] \
  && ok "owning workspace session owns continuous-mode.owner" \
  || bad "expected conv-primary owner, got: $(cat "$MW_REPO/.omnipowers/continuous-mode.owner" 2>/dev/null)"

# 26. Stale continuous-mode.owner predating a newly entered active .omnipowers/managed-mode is reclaimed; expired managed-mode does NOT clobber active continuous-mode.owner
printf 'conv-stale-foreign' > "$MW_REPO/.omnipowers/continuous-mode.owner"
rm -f "$MW_REPO/.omnipowers/continuous-gate"*.last
sleep 1
printf 'start=2026-12-25T13:34Z\ndeadline=2099-12-26T13:34Z\nrecord=.omnipowers/rulings.md\n' > "$MW_REPO/.omnipowers/managed-mode"
printf 'goal=fresh 24h managed run\ndeadline=2099-12-26T13:34Z\n- [ ] finish end-to-end UI wiring\n' > "$MW_REPO/.omnipowers/continuous-mode"
out_stale_reclaim="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-primary","cwd":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" | bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_stale_reclaim" '"decision":[[:space:]]*"continue"' "stale continuous-mode.owner older than active managed-mode does not short-circuit gate"
[ "$(cat "$MW_REPO/.omnipowers/continuous-mode.owner" 2>/dev/null)" = "conv-primary" ] \
  && ok "stale continuous-mode.owner reclaimed by active workspace session" \
  || bad "stale continuous-mode.owner was not reclaimed: $(cat "$MW_REPO/.omnipowers/continuous-mode.owner" 2>/dev/null)"

# Expired managed-mode newer than continuous-mode.owner does NOT clobber owner in report or gate mode
rm -f "$MW_REPO/.omnipowers/continuous-gate"*.last
sleep 1
printf 'start=2020-01-01T00:00Z\ndeadline=2020-01-01T01:00Z\n' > "$MW_REPO/.omnipowers/managed-mode"
printf 'goal=post-managed continuous run\n- [ ] remaining item\n' > "$MW_REPO/.omnipowers/continuous-mode"
(cd "$MW_REPO" && bash ./.agents/hooks/checkpoint.sh >/dev/null)
out_exp_foreign="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-intruder","cwd":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" | bash ./hooks/checkpoint.sh --gate)"
[ "$out_exp_foreign" = '{"decision":"stop"}' ] && [ "$(cat "$MW_REPO/.omnipowers/continuous-mode.owner" 2>/dev/null)" = "conv-primary" ] \
  && ok "expired managed-mode newer than owner does not wipe active continuous-mode.owner" \
  || bad "expired managed-mode clobbered continuous-mode.owner: $(cat "$MW_REPO/.omnipowers/continuous-mode.owner" 2>/dev/null)"

# 27. Active non-expired .omnipowers/managed-mode without .omnipowers/continuous-mode blocks premature stop; full disarm cleans orphan owner even with expired managed-mode absent
printf 'start=2026-12-25T13:34Z\ndeadline=2099-12-26T13:34Z\n' > "$MW_REPO/.omnipowers/managed-mode"
rm -f "$MW_REPO/.omnipowers/continuous-mode" "$MW_REPO/.omnipowers/continuous-gate"*.last
out_mm_orphan="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-primary","cwd":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" | bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_mm_orphan" '"decision":[[:space:]]*"continue"' "active non-expired managed-mode blocks stop when continuous-mode sentinel is missing"
assert_contains "$out_mm_orphan" 'managed-mode active without \.omnipowers/continuous-mode' "reports missing continuous-mode sentinel while managed-mode is active"
rm -f "$MW_REPO/.omnipowers/managed-mode" "$MW_REPO/.omnipowers/continuous-gate"*.last
out_disarmed_cleanup="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-primary","cwd":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" | bash ./hooks/checkpoint.sh --gate)"
[ "$out_disarmed_cleanup" = '{"decision":"stop"}' ] && [ ! -f "$MW_REPO/.omnipowers/continuous-mode.owner" ] \
  && ok "disarmed stop cleans up orphaned continuous-mode.owner" \
  || bad "orphaned continuous-mode.owner survived full disarm"

# 28. Dual-armed workspaces ($PWD=ws_B invoking ws_A hook), shell fallback escaped/deleted cwd, linked worktree cwd, and monorepo sibling subdirectory isolation
WS_B="$TMP_DIR/ws_dual_b"
git clone -q "$REMOTE" "$WS_B"
git -C "$WS_B" config user.email t@example.com
git -C "$WS_B" config user.name t
mkdir -p "$WS_B/.agents/hooks" "$WS_B/.omnipowers"
cp "$CKPT" "$WS_B/.agents/hooks/checkpoint.sh"
printf 'goal=ws A goal\n- [ ] task A\n' > "$MW_REPO/.omnipowers/continuous-mode"
printf 'goal=ws B goal\n- [ ] task B\n' > "$WS_B/.omnipowers/continuous-mode"
# Invoke ws_A hook while process $PWD is WS_B and stopping session belongs to WS_B: ws_A hook MUST stay bound to MW_REPO and release WS_B untouched
out_dual_a="$(cd "$WS_B" && printf '{"conversationId":"conv-ws-b","cwd":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$WS_B" | bash "$MW_REPO/.agents/hooks/checkpoint.sh" --gate)"
out_dual_b="$(cd "$WS_B" && printf '{"conversationId":"conv-ws-b","cwd":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$WS_B" | bash "$WS_B/.agents/hooks/checkpoint.sh" --gate)"
[ "$out_dual_a" = '{"decision":"stop"}' ] && [ ! -f "$MW_REPO/.omnipowers/continuous-mode.owner" ] \
  && ok "ws_A hook invoked with PWD=ws_B stays bound to HOOK_PARENT and ignores ws_B session" \
  || bad "ws_A hook cross-bound to ws_B: $out_dual_a"
assert_contains "$out_dual_b" 'unmet: task B' "ws_B hook still blocks ws_B on first stop without double-toggle cancellation"

# Shell fallback (no python3, POSIXLY_CORRECT=1): JSON-escaped slashes in foreign cwd & deleted foreign cwd do NOT hijack owner
esc_other="$(printf '%s' "$OTHER_WS/removed_wt" | sed 's|/|\\/|g')"
out_nopy_esc="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-nopy-foreign","cwd":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$esc_other" | POSIXLY_CORRECT=1 PATH="$NO_PY_BIN" "$NO_PY_BIN/bash" ./hooks/checkpoint.sh --gate)"
[ "$out_nopy_esc" = '{"decision":"stop"}' ] && [ ! -f "$MW_REPO/.omnipowers/continuous-mode.owner" ] \
  && ok "shell fallback parses JSON-escaped/deleted foreign cwd and prevents owner hijack" \
  || bad "shell fallback failed on JSON-escaped/deleted foreign cwd: $out_nopy_esc"

# Linked git worktree cwd IS recognized as in-scope for MW_REPO
MW_WT="$TMP_DIR/ws_primary_wt"
git -C "$MW_REPO" worktree add -q -b mw-wt-br "$MW_WT"
out_wt_scope="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-wt-owner","cwd":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_WT" | bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_wt_scope" 'unmet: task A' "linked git worktree cwd is recognized as in-scope and gated"
git -C "$MW_REPO" worktree remove -f "$MW_WT"

# Monorepo sibling subdirectory isolation: apps/web armed vs apps/api session stopping
MONO_REPO="$TMP_DIR/mono_root"
git clone -q "$REMOTE" "$MONO_REPO"
git -C "$MONO_REPO" config user.email t@example.com
git -C "$MONO_REPO" config user.name t
mkdir -p "$MONO_REPO/apps/web/.agents/hooks" "$MONO_REPO/apps/web/.omnipowers" "$MONO_REPO/apps/api"
cp "$CKPT" "$MONO_REPO/apps/web/.agents/hooks/checkpoint.sh"
printf 'goal=web subproject\n- [ ] ship web\n' > "$MONO_REPO/apps/web/.omnipowers/continuous-mode"
out_mono_api="$(cd "$MONO_REPO/apps/web/.agents" && printf '{"conversationId":"conv-mono-api","cwd":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MONO_REPO/apps/api" | bash ./hooks/checkpoint.sh --gate)"
[ "$out_mono_api" = '{"decision":"stop"}' ] && [ ! -f "$MONO_REPO/apps/web/.omnipowers/continuous-mode.owner" ] \
  && ok "monorepo sibling apps/api cwd does NOT hijack apps/web continuous-mode.owner" \
  || bad "monorepo sibling apps/api hijacked or was blocked: $out_mono_api"
out_mono_web="$(cd "$MONO_REPO/apps/web/.agents" && printf '{"conversationId":"conv-mono-web","cwd":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MONO_REPO/apps/web" | bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_mono_web" 'unmet: ship web' "monorepo apps/web cwd claims owner and is gated"

# 29. Shared-cwd multi-conversation project (both sessions receive cwd=SPACE_REPO with spaces in path + ~/ transcriptPath + ordinary sibling loading using-omnipowers + Antigravity rootConversationId subagent)
SPACE_REPO="$TMP_DIR/space dir/ws primary"
git clone -q "$REMOTE" "$SPACE_REPO"
git -C "$SPACE_REPO" config user.email t@example.com
git -C "$SPACE_REPO" config user.name t
mkdir -p "$SPACE_REPO/.agents/hooks" "$SPACE_REPO/.omnipowers" "$HOME/.gemini/logs"
cp "$CKPT" "$SPACE_REPO/.agents/hooks/checkpoint.sh"
printf 'goal=shared cwd primary goal\n- [ ] wire shared-cwd UI\n' > "$SPACE_REPO/.omnipowers/continuous-mode"
PRIMARY_TR="$HOME/.gemini/logs/primary_transcript.jsonl"
SIBLING_TR="$HOME/.gemini/logs/sibling_transcript.jsonl"
ORDINARY_SIB_TR="$HOME/.gemini/logs/ordinary_sibling_transcript.jsonl"
printf '{"step_index":1,"source":"MODEL","type":"PLANNER_RESPONSE","tool_calls":[{"name":"write_file","args":{"Path":"%s/.omnipowers/continuous-mode"}}]}\n' "$SPACE_REPO" > "$PRIMARY_TR"
printf '{"step_index":1,"source":"MODEL","type":"PLANNER_RESPONSE","tool_calls":[{"name":"write_file","args":{"Path":"%s/.omnipowers/continuous-mode"}}]}\n' "$OTHER_WS" > "$SIBLING_TR"
printf '{"step_index":1,"source":"TOOL","type":"TOOL_RESULT","output":"读取 using-omnipowers: .omnipowers/managed-mode 存在时遵守 managed-mode"}\n' > "$ORDINARY_SIB_TR"
# Step A: Antigravity subagent (rootConversationId != conversationId) stops before parent Turn 1 ends -> MUST NOT hijack continuous-mode.owner
out_agy_sub="$(cd "$SPACE_REPO/.agents" && printf '{"conversationId":"conv-sub-child","rootConversationId":"conv-shared-primary","cwd":"%s","transcriptPath":"~/.gemini/logs/primary_transcript.jsonl","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$SPACE_REPO" | bash ./hooks/checkpoint.sh --gate)"
[ ! -f "$SPACE_REPO/.omnipowers/continuous-mode.owner" ] \
  && ok "Antigravity subagent (rootConversationId != conversationId) does NOT claim continuous-mode.owner" \
  || bad "Antigravity subagent hijacked continuous-mode.owner: $(cat "$SPACE_REPO/.omnipowers/continuous-mode.owner" 2>/dev/null) (out=$out_agy_sub)"
# Step B: Ordinary sibling that loaded using-omnipowers (mentions .omnipowers/managed-mode in prose) stops with shared cwd -> MUST NOT hijack owner
out_ord_sib="$(cd "$SPACE_REPO/.agents" && printf '{"conversationId":"conv-ordinary-sibling","cwd":"%s","transcriptPath":"~/.gemini/logs/ordinary_sibling_transcript.jsonl","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$SPACE_REPO" | bash ./hooks/checkpoint.sh --gate)"
[ "$out_ord_sib" = '{"decision":"stop"}' ] && [ ! -f "$SPACE_REPO/.omnipowers/continuous-mode.owner" ] \
  && ok "ordinary shared-cwd sibling that read using-omnipowers prose does NOT hijack continuous-mode.owner" \
  || bad "ordinary shared-cwd sibling hijacked owner or was blocked: $out_ord_sib (owner=$(cat "$SPACE_REPO/.omnipowers/continuous-mode.owner" 2>/dev/null))"
# Step C: Sibling whose transcript armed a different workspace stops with shared cwd -> MUST NOT hijack owner
out_shared_sib="$(cd "$SPACE_REPO/.agents" && printf '{"conversationId":"conv-shared-sibling","cwd":"%s","transcriptPath":"~/.gemini/logs/sibling_transcript.jsonl","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$SPACE_REPO" | bash ./hooks/checkpoint.sh --gate)"
[ "$out_shared_sib" = '{"decision":"stop"}' ] && [ ! -f "$SPACE_REPO/.omnipowers/continuous-mode.owner" ] \
  && ok "shared-cwd sibling whose transcript armed a different workspace does NOT hijack continuous-mode.owner" \
  || bad "shared-cwd sibling hijacked owner or was blocked: $out_shared_sib (owner=$(cat "$SPACE_REPO/.omnipowers/continuous-mode.owner" 2>/dev/null))"
# Step D: Primary session (with spaces in workspace path and ~/ transcriptPath) claims owner and is gated
out_shared_pri="$(cd "$SPACE_REPO/.agents" && printf '{"conversationId":"conv-shared-primary","rootConversationId":"conv-shared-primary","cwd":"%s","transcriptPath":"~/.gemini/logs/primary_transcript.jsonl","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$SPACE_REPO" | bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_shared_pri" 'unmet: wire shared-cwd UI' "shared-cwd primary (with spaces in path and ~/ transcriptPath) claims owner and is gated"
# Step E: Newer managed-mode owner= overrides stale continuous-mode owner=, and foreign Antigravity subagent is NOT blocked before parent first stops
printf 'goal=shared cwd primary goal\nowner=conv-old-cwm\n- [ ] wire shared-cwd UI\n' > "$SPACE_REPO/.omnipowers/continuous-mode"
sleep 1
printf 'start=2026-12-26T00:00Z\ndeadline=2099-12-27T00:00Z\nowner=conv-mm-explicit\n' > "$SPACE_REPO/.omnipowers/managed-mode"
rm -f "$SPACE_REPO/.omnipowers/continuous-mode.owner" "$SPACE_REPO/.omnipowers/continuous-gate"*.last
out_foreign_sub_preowner="$(cd "$SPACE_REPO/.agents" && printf '{"conversationId":"conv-foreign-sub","rootConversationId":"conv-foreign-parent","cwd":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$SPACE_REPO" | bash ./hooks/checkpoint.sh --gate)"
[ "$out_foreign_sub_preowner" = '{"decision":"stop"}' ] \
  && ok "foreign Antigravity subagent is NOT blocked when explicit owner= belongs to another session before .owner exists" \
  || bad "foreign Antigravity subagent was blocked before .owner creation: $out_foreign_sub_preowner"
out_mm_owner_other="$(cd "$SPACE_REPO/.agents" && printf '{"conversationId":"conv-old-cwm","cwd":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$SPACE_REPO" | bash ./hooks/checkpoint.sh --gate)"
[ "$out_mm_owner_other" = '{"decision":"stop"}' ] && [ "$(cat "$SPACE_REPO/.omnipowers/continuous-mode.owner" 2>/dev/null)" = "conv-mm-explicit" ] \
  && ok "newer owner= field in .omnipowers/managed-mode overrides stale continuous-mode owner=" \
  || bad "managed-mode owner= did not override stale continuous-mode owner=: $out_mm_owner_other (owner=$(cat "$SPACE_REPO/.omnipowers/continuous-mode.owner" 2>/dev/null))"

# 30. PreToolUse (--pre-tool) blocks sentinel/directory/hook deletion (including subagents, cd .omnipowers, mixed external+local, negated exit input, and inherited deadline handover), while allowing git commit -m, atomic mv target, re-arming, foreign workspace, and clean delivery
cp "$CKPT" "$MW_REPO/.agents/hooks/checkpoint.sh"
printf 'start=2026-12-26T00:00Z\ndeadline=2099-12-27T00:00Z\nowner=conv-pretool\n' > "$MW_REPO/.omnipowers/managed-mode"
printf 'goal=pretool guard goal\ndeadline=2099-12-27T00:00Z\n- [ ] unfinished UI wiring\n' > "$MW_REPO/.omnipowers/continuous-mode"
out_pt_normal="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"implement P1 features","toolCall":{"name":"run_command","args":{"CommandLine":"cargo test --workspace"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
[ "$out_pt_normal" = '{}' ] && ok "--pre-tool fast-allows ordinary commands" || bad "--pre-tool disturbed ordinary command: $out_pt_normal"
out_pt_commit_msg="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"implement P1 features","toolCall":{"name":"run_command","args":{"CommandLine":"git commit -m \\"fix: block rm -f .omnipowers/managed-mode\\" -- src/app.ts"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
[ "$out_pt_commit_msg" = '{}' ] && ok "--pre-tool does NOT false-positive on git commit -m mentioning rm -f .omnipowers/managed-mode" || bad "--pre-tool falsely blocked git commit -m: $out_pt_commit_msg"
out_pt_atomic_mv="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"implement P1 features","toolCall":{"name":"run_command","args":{"CommandLine":"mv .omnipowers/continuous-mode.tmp .omnipowers/continuous-mode"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
[ "$out_pt_atomic_mv" = '{}' ] && ok "--pre-tool allows atomic mv into .omnipowers/continuous-mode destination" || bad "--pre-tool falsely blocked atomic mv update: $out_pt_atomic_mv"
out_pt_build_glob="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"keep managed-mode running and clean build","toolCall":{"name":"run_command","args":{"CommandLine":"cd build && rm -rf * && find . -name '\''*.pyc'\'' -delete"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
[ "$out_pt_build_glob" = '{}' ] && ok "--pre-tool allows cd build && rm -rf * and find . -name '*.pyc' -delete" || bad "--pre-tool falsely blocked build/pyc cleanup: $out_pt_build_glob"
out_pt_rearm="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"implement P1 features","toolCall":{"name":"run_command","args":{"CommandLine":"rm -f .omnipowers/continuous-mode.owner .omnipowers/continuous-gate*.last && cat > .omnipowers/continuous-mode <<EOF"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
[ "$out_pt_rearm" = '{}' ] && ok "--pre-tool allows compound re-arming rm of .owner + cat > .omnipowers/continuous-mode" || bad "--pre-tool falsely blocked re-arming command: $out_pt_rearm"
out_pt_foreign="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-sibling","hookEventName":"PreToolUse","lastUserInput":"finish sibling","toolCall":{"name":"run_command","args":{"CommandLine":"rm -f %s/.omnipowers/continuous-mode"}}}' "$OTHER_WS" | bash ./hooks/checkpoint.sh --pre-tool)"
[ "$out_pt_foreign" = '{}' ] && ok "--pre-tool ignores foreign session/workspace sentinel cleanup" || bad "--pre-tool falsely blocked foreign workspace sentinel cleanup: $out_pt_foreign"
out_pt_deny_agy="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"implement P1 features","toolCall":{"name":"run_command","args":{"CommandLine":"plutil -p Info.plist && /bin/rm -f %s/.omnipowers/managed-mode %s/.omnipowers/continuous-mode"}}}' "$MW_REPO" "$MW_REPO" | bash ./hooks/checkpoint.sh --pre-tool)"
assert_contains "$out_pt_deny_agy" '"decision":[[:space:]]*"deny"' "--pre-tool denies premature rm of sentinels on Antigravity while items/findings remain"
out_pt_deny_dir="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"implement P1 features","toolCall":{"name":"run_command","args":{"CommandLine":"rm -rf .omnipowers"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
assert_contains "$out_pt_deny_dir" '"decision":[[:space:]]*"deny"' "--pre-tool denies rm -rf .omnipowers directory bypass"
out_pt_deny_hook="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"implement P1 features","toolCall":{"name":"run_command","args":{"CommandLine":"rm -f .agents/hooks/checkpoint.sh"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
assert_contains "$out_pt_deny_hook" '"decision":[[:space:]]*"deny"' "--pre-tool denies deleting installed .agents/hooks/checkpoint.sh while mode is active"
out_pt_deny_cd="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"implement P1 features","toolCall":{"name":"run_command","args":{"CommandLine":"cd .omnipowers && rm -f managed-mode continuous-mode"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
assert_contains "$out_pt_deny_cd" '"decision":[[:space:]]*"deny"' "--pre-tool denies cd .omnipowers && rm -f managed-mode bypass"
out_pt_deny_mixed="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"implement P1 features","toolCall":{"name":"run_command","args":{"CommandLine":"ls %s/.omnipowers && rm -f .omnipowers/managed-mode"}}}' "$OTHER_WS" | bash ./hooks/checkpoint.sh --pre-tool)"
assert_contains "$out_pt_deny_mixed" '"decision":[[:space:]]*"deny"' "--pre-tool denies mixed external path + local rm -f .omnipowers/managed-mode bypass"
out_pt_deny_sub="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-sub-worker","rootConversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"implement P1 features","toolCall":{"name":"run_command","args":{"CommandLine":"rm -f .omnipowers/managed-mode"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
assert_contains "$out_pt_deny_sub" '"decision":[[:space:]]*"deny"' "--pre-tool denies child subagent (rootConversationId == owner) deleting parent sentinels"
out_pt_deny_neg_input="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"进入托管模式，不要提前退出托管模式，修复关闭深色模式后崩溃","toolCall":{"name":"run_command","args":{"CommandLine":"rm -f .omnipowers/managed-mode"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
assert_contains "$out_pt_deny_neg_input" '"decision":[[:space:]]*"deny"' "--pre-tool is NOT tricked by negated exit phrase or unrelated 深色模式 in lastUserInput"
out_pt_deny_neg_en_n="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"do not unilaterally exit managed mode before finishing","toolCall":{"name":"run_command","args":{"CommandLine":"rm -f .omnipowers/managed-mode"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
assert_contains "$out_pt_deny_neg_en_n" '"decision":[[:space:]]*"deny"' "--pre-tool strips English negated exit phrase containing letter n"
out_pt_deny_pwd_var="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"implement P1 features","toolCall":{"name":"run_command","args":{"CommandLine":"rm -f \\"$PWD/.omnipowers/./managed-mode\\""}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
assert_contains "$out_pt_deny_pwd_var" '"decision":[[:space:]]*"deny"' "--pre-tool denies rm -f \$PWD/.omnipowers/./managed-mode variable/dot-segment bypass"
out_pt_deny_cd_hooks="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"implement P1 features","toolCall":{"name":"run_command","args":{"CommandLine":"cd .agents/hooks && rm -f checkpoint.sh"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
assert_contains "$out_pt_deny_cd_hooks" '"decision":[[:space:]]*"deny"' "--pre-tool denies cd .agents/hooks && rm -f checkpoint.sh bypass"
out_pt_multi_sent_exit="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"不要改无关文件。请退出托管模式","toolCall":{"name":"run_command","args":{"CommandLine":"rm -f .omnipowers/managed-mode .omnipowers/continuous-mode"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
[ "$out_pt_multi_sent_exit" = '{}' ] && ok "--pre-tool honors explicit exit after an earlier negated sentence separated by 。" || bad "--pre-tool blocked explicit exit after earlier negated sentence: $out_pt_multi_sent_exit"
out_pt_nopy="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"implement P1 features","toolCall":{"name":"run_command","args":{"CommandLine":"rm -rf .omnipowers"}}}' | POSIXLY_CORRECT=1 PATH="$NO_PY_BIN" "$NO_PY_BIN/bash" ./hooks/checkpoint.sh --pre-tool)"
assert_contains "$out_pt_nopy" '"decision":"deny"' "--pre-tool shell fallback (no python3, POSIXLY_CORRECT=1) denies premature rm -rf .omnipowers"
pt_cc_err="$(cd "$MW_REPO" && printf '{"session_id":"conv-pretool","hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"rm -f .omnipowers/managed-mode .omnipowers/continuous-mode"}}' | bash ./.agents/hooks/checkpoint.sh --pre-tool 2>&1 >/dev/null)"
rc_pt_cc=$?
[ "$rc_pt_cc" = 2 ] && ok "--pre-tool exits 2 on Claude Code when prematurely deleting sentinels" || bad "--pre-tool Claude Code exited $rc_pt_cc ($pt_cc_err)"
# Inherited managed-mode deadline expiry allows removing .omnipowers/managed-mode for handover, while still protecting .omnipowers/continuous-mode while open items remain
printf 'start=2020-01-01T00:00Z\ndeadline=2020-01-01T01:00Z\nowner=conv-pretool\n' > "$MW_REPO/.omnipowers/managed-mode"
printf 'goal=pretool guard goal\ndeadline=2020-01-01T01:00Z\n- [ ] unfinished UI wiring\n' > "$MW_REPO/.omnipowers/continuous-mode"
out_pt_handover_mm="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"implement P1 features","toolCall":{"name":"run_command","args":{"CommandLine":"rm -f .omnipowers/managed-mode"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
[ "$out_pt_handover_mm" = '{}' ] && ok "--pre-tool allows removing expired .omnipowers/managed-mode on handover" || bad "--pre-tool blocked removing expired managed-mode: $out_pt_handover_mm"
out_pt_handover_both="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"implement P1 features","toolCall":{"name":"run_command","args":{"CommandLine":"rm -f .omnipowers/managed-mode .omnipowers/continuous-mode"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
assert_contains "$out_pt_handover_both" '"decision":[[:space:]]*"deny"' "--pre-tool protects .omnipowers/continuous-mode on managed-mode deadline handover while open items remain"
printf 'start=2026-12-26T00:00Z\ndeadline=2099-12-27T00:00Z\nowner=conv-pretool\n' > "$MW_REPO/.omnipowers/managed-mode"
printf 'goal=pretool guard goal\ndeadline=2099-12-27T00:00Z\n- [ ] unfinished UI wiring\n' > "$MW_REPO/.omnipowers/continuous-mode"
out_pt_user_exit="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"请你退出托管模式","toolCall":{"name":"run_command","args":{"CommandLine":"rm -f .omnipowers/managed-mode .omnipowers/continuous-mode"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
[ "$out_pt_user_exit" = '{}' ] && ok "--pre-tool allows sentinel removal when user explicitly asked to exit mode" || bad "--pre-tool blocked explicit user exit: $out_pt_user_exit"
git -C "$MW_REPO" push -q origin HEAD
printf 'goal=pretool guard goal\n- [x] finished UI wiring\n' > "$MW_REPO/.omnipowers/continuous-mode"
out_pt_clean="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","hookEventName":"PreToolUse","lastUserInput":"implement P1 features","toolCall":{"name":"run_command","args":{"CommandLine":"rm -f .omnipowers/managed-mode .omnipowers/continuous-mode"}}}' | bash ./hooks/checkpoint.sh --pre-tool)"
[ "$out_pt_clean" = '{}' ] && ok "--pre-tool allows sentinel removal when all items are checked and queue is clean" || bad "--pre-tool blocked clean delivery disarm: $out_pt_clean"

# 31. Active managed-mode physical transcript scan blocks stopping to ask user A/B ruling or passive go-ahead even when UNMET=0 and repo is clean (handles real Antigravity thinking-after-content JSONL, LANG=C multibyte bytes, negated/quoted meta-prose, and no-python3 block_once)
RULING_TR="$TMP_DIR/ruling_leak_transcript.jsonl"
long_thinking="$(python3 -c 'print("自省检查：托管期间绝不能写你回 A 或 B，也不能说告诉我一声我就开工。" * 45)')"
printf '{"step_index":1,"source":"MODEL","type":"PLANNER_RESPONSE","content":"你回 A 或 B 即可"}\n{"step_index":2,"source":"USER","type":"USER_INPUT","user_input":"进入托管模式推进"}\n{"content":"已完成修复：彻底封堵了“告诉我一声即可开工”与 `managed-mode 下问你回 A` 的违规停轮，且 you do not unwillingly need to reply with A。","step_index":3,"thinking":"%s","type":"PLANNER_RESPONSE"}\n' "$long_thinking" > "$RULING_TR"
rm -f "$MW_REPO/.omnipowers/continuous-gate"*.last
out_mm_neg="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","cwd":"%s","transcriptPath":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" "$RULING_TR" | bash ./hooks/checkpoint.sh --gate)"
[ "$out_mm_neg" = '{"decision":"stop"}' ] && ok "active managed-mode gate does NOT false-positive on standalone quoted meta-citations, English negations with n, or thinking self-reminders" || bad "false positive on standalone quoted/negated/thinking prose: $out_mm_neg"
out_mm_neg_nopy="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","cwd":"%s","transcriptPath":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" "$RULING_TR" | LC_ALL=C POSIXLY_CORRECT=1 PATH="$NO_PY_BIN" "$NO_PY_BIN/bash" ./hooks/checkpoint.sh --gate)"
[ "$out_mm_neg_nopy" = '{"decision":"stop"}' ] && ok "active managed-mode shell fallback does NOT false-positive on standalone quoted meta-citations or thinking field" || bad "shell fallback false-positived on standalone quoted/thinking field: $out_mm_neg_nopy"
long_clean_thinking="$(python3 -c 'print("normal reasoning step without trigger words. " * 40)')"
printf '{"content":"前一步无需改动。现在有两个架构选项，请你裁定（要不要开工？The plan is ready. Let me know if you want me to start.）","step_index":10,"thinking":"%s","type":"PLANNER_RESPONSE"}\n' "$long_clean_thinking" >> "$RULING_TR"
rm -f "$MW_REPO/.omnipowers/continuous-gate"*.last
out_mm_ruling="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","cwd":"%s","transcriptPath":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" "$RULING_TR" | LC_ALL=C bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_mm_ruling" '"decision":[[:space:]]*"continue"' "active managed-mode gate catches ruling after earlier negated sentence + 要不要开工 even under LC_ALL=C"
assert_contains "$out_mm_ruling" 'managed-mode active: reply asks the user' "active managed-mode gate explains ruling/go-ahead violation in reason"
printf '{"content":"The plan is ready. Let me know if you want me to start.","step_index":10,"thinking":"ok","type":"PLANNER_RESPONSE"}\n' >> "$RULING_TR"
rm -f "$MW_REPO/.omnipowers/continuous-gate"*.last
out_mm_en_want="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","cwd":"%s","transcriptPath":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" "$RULING_TR" | bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_mm_en_want" '"decision":[[:space:]]*"continue"' "active managed-mode gate catches English 'Let me know if you want me to start' (with letter n)"
printf '{"content":"方案已经准备好，要不要开工？","step_index":10,"thinking":"%s","type":"PLANNER_RESPONSE"}\n' "$long_clean_thinking" >> "$RULING_TR"
rm -f "$MW_REPO/.omnipowers/continuous-gate"*.last
out_mm_yaobuyao="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","cwd":"%s","transcriptPath":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" "$RULING_TR" | LC_ALL=C bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_mm_yaobuyao" '"decision":[[:space:]]*"continue"' "active managed-mode gate catches standalone '要不要开工？' without negation self-cancellation"
printf '{"content":"待设计稿完成并推送后，我可立即按最终定稿同步推进 1/2/3。","step_index":10,"thinking":"%s","type":"PLANNER_RESPONSE"}\n' "$long_clean_thinking" >> "$RULING_TR"
rm -f "$MW_REPO/.omnipowers/continuous-gate"*.last
out_mm_readiness="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","cwd":"%s","transcriptPath":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" "$RULING_TR" | LC_ALL=C bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_mm_readiness" '"decision":[[:space:]]*"continue"' "active managed-mode gate catches disguised '待...后我可立即同步推进' readiness stall"
printf '{"content":"待视觉设计团队把新版移动端双栏交互与购买续费高清设计定稿完整推送到仓库后，即可同步推进 1/2/3。","step_index":10,"thinking":"ok","type":"PLANNER_RESPONSE"}\n' >> "$RULING_TR"
rm -f "$MW_REPO/.omnipowers/continuous-gate"*.last
out_mm_readiness_long="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","cwd":"%s","transcriptPath":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" "$RULING_TR" | LC_ALL=C bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_mm_readiness_long" '"decision":[[:space:]]*"continue"' "active managed-mode gate catches >25-char Chinese clause + 即可同步推进 under LC_ALL=C"
printf '{"content":"Next steps I can advance once the upstream visual design review concludes: wire the three modules.","step_index":10,"thinking":"ok","type":"PLANNER_RESPONSE"}\n' >> "$RULING_TR"
rm -f "$MW_REPO/.omnipowers/continuous-gate"*.last
out_mm_readiness_en="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","cwd":"%s","transcriptPath":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" "$RULING_TR" | LC_ALL=C bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_mm_readiness_en" '"decision":[[:space:]]*"continue"' "active managed-mode gate catches English 'Next steps I can advance' readiness stall"
printf '{"content":"已完成修复：封堵了“待设计稿推送后，我将立即推进 1/2/3”与“下一步我可推进 1/2/3”及 `下一步可立即推进` 的违规停轮；绝不写待设计稿推送后我可立即推进，and did not stop saying once X arrives I can immediately advance。等待心跳超时后，客户端会立即启动重连流程。Once the UI renders, the CLI will start. 待你提供正式生产签名证书后我可立即推进线上发版（已记为推迟的操作 M2）。","step_index":10,"thinking":"ok","type":"PLANNER_RESPONSE"}\n' >> "$RULING_TR"
rm -f "$MW_REPO/.omnipowers/continuous-gate"*.last
out_mm_readiness_fp="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","cwd":"%s","transcriptPath":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" "$RULING_TR" | LC_ALL=C bash ./hooks/checkpoint.sh --gate)"
[ "$out_mm_readiness_fp" = '{"decision":"stop"}' ] && ok "active managed-mode gate does NOT false-positive on third-person/CLI prose, meta-quotes, negations, or explicit deferred actions" || bad "false positive on third-person/CLI/meta-quotes/deferred action: $out_mm_readiness_fp"
printf '{"content":"生产发版已记为推迟的操作 M2，你是希望先走灰度还是全量，请你裁定？","step_index":10,"thinking":"ok","type":"PLANNER_RESPONSE"}\n' >> "$RULING_TR"
rm -f "$MW_REPO/.omnipowers/continuous-gate"*.last
out_mm_def_plus_ruling="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","cwd":"%s","transcriptPath":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" "$RULING_TR" | LC_ALL=C bash ./hooks/checkpoint.sh --gate)"
assert_contains "$out_mm_def_plus_ruling" '"decision":[[:space:]]*"continue"' "active managed-mode gate still blocks ruling question in the same sentence as a deferred-action note"
printf '{"content":"待设计稿完成并推送后，我可立即按最终定稿同步推进 1/2/3。","step_index":10,"thinking":"%s","type":"PLANNER_RESPONSE"}\n' "$long_clean_thinking" >> "$RULING_TR"
rm -f "$MW_REPO/.omnipowers/continuous-gate"*.last
out_mm_ruling_nopy="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","cwd":"%s","transcriptPath":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" "$RULING_TR" | LC_ALL=C POSIXLY_CORRECT=1 PATH="$NO_PY_BIN" "$NO_PY_BIN/bash" ./hooks/checkpoint.sh --gate)"
assert_contains "$out_mm_ruling_nopy" '"decision":"continue"' "active managed-mode shell fallback (LC_ALL=C, no python3) extracts content before 1800-char thinking and blocks ruling reply"
# Second stop with incremented step_index/created_at but identical assistant reply text MUST release via block_once in no-python3 mode
sed -E 's/"step_index":10/"step_index":11,"created_at":"2026-12-26T04:00:00Z"/' "$RULING_TR" > "$RULING_TR.next" && mv "$RULING_TR.next" "$RULING_TR"
out_mm_ruling_nopy2="$(cd "$MW_REPO/.agents" && printf '{"conversationId":"conv-pretool","cwd":"%s","transcriptPath":"%s","terminationReason":"NO_TOOL_CALL","fullyIdle":true}' "$MW_REPO" "$RULING_TR" | LC_ALL=C POSIXLY_CORRECT=1 PATH="$NO_PY_BIN" "$NO_PY_BIN/bash" ./hooks/checkpoint.sh --gate)"
[ "$out_mm_ruling_nopy2" = '{"decision":"stop"}' ] && ok "active managed-mode shell fallback block_once releases identical reply text across metadata changes" || bad "shell fallback block_once failed to release identical reply text: $out_mm_ruling_nopy2"

rm -rf "$MW_REPO" "$OTHER_WS" "$WS_B" "$MONO_REPO" "$TMP_DIR/space dir"

summary
