#!/usr/bin/env bash
# Unit tests for scripts/fitness.py, scripts/compliance.py, scripts/optimize.py,
# and hardened test gates (free, zero real LLM/API calls, isolated temp dirs).
set -uo pipefail
source "$(dirname "$0")/test-helpers.sh"

echo "== scripts & gates =="

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# 1. Case-sensitivity of test-helpers.sh assertions & run-skill-tests.sh --test arg validation
if printf 'you must do this\n' | grep -qE -- 'MUST'; then
  bad "sanity: grep matched lowercase"
else
  ok "case-sensitive grep distinguishes MUST from must"
fi

bash "$OMNIPOWERS_ROOT/tests/run-skill-tests.sh" --test >/dev/null 2>&1
[ "$?" = 2 ] && ok "run-skill-tests.sh rejects missing --test argument with exit 2" || bad "run-skill-tests.sh --test missing arg did not exit 2"

# 2. compliance.py rejects using-omnipowers upfront referencing FITNESS.md
comp_guard="$(python3 "$OMNIPOWERS_ROOT/scripts/compliance.py" run --skill using-omnipowers 2>&1)"
rc_guard=$?
[ "$rc_guard" != 0 ] && ok "compliance.py rejects using-omnipowers with non-zero exit ($rc_guard)" || bad "compliance.py allowed using-omnipowers"
assert_contains "$comp_guard" "FITNESS\\.md" "compliance.py using-omnipowers error references FITNESS.md"

# 3. optimize.py CLI guards: --locale discovery & real-backend full-collection refusal without --all
opt_zh="$(python3 "$OMNIPOWERS_ROOT/scripts/optimize.py" --locale zh-CN list)"
assert_contains "$opt_zh" "locale: zh-CN" "optimize.py supports --locale zh-CN"
assert_contains "$opt_zh" "brainstorming" "optimize.py lists skills from skills/zh-CN"

opt_refuse="$(OMNIPOWERS_OPTIMIZE_MOCK=0 python3 "$OMNIPOWERS_ROOT/scripts/optimize.py" run --backend claude 2>&1)"
rc_refuse=$?
[ "$rc_refuse" != 0 ] && ok "optimize.py refuses unscoped real-backend run without --skill or --all" || bad "optimize.py allowed unscoped real-backend run"
assert_contains "$opt_refuse" "--all" "optimize.py refusal message explains --all / SKILL=all"

# 4. Comprehensive Python unit tests for fitness.py, compliance.py, optimize.py, style gates, and locale_parity.py
py_out="$(python3 - "$OMNIPOWERS_ROOT" "$TMP_DIR" <<'PY'
import importlib.util
import json
import os
import pathlib
import subprocess
import sys
from types import SimpleNamespace

root = pathlib.Path(sys.argv[1]).resolve()
tmp = pathlib.Path(sys.argv[2]).resolve()
sys.path.insert(0, str(root / "scripts"))
sys.path.insert(0, str(root / "tests"))

import fitness
import compliance
import optimize
import style_gate
import style_gate_zh
import locale_parity

failures = []
def check(cond: bool, msg: str):
    if cond:
        print(f"PASS: {msg}")
    else:
        print(f"FAIL: {msg}")
        failures.append(msg)

# ── A. fitness.py frontmatter parser ──
fm_dq = '---\nname: "demo"\ndescription: "Use when user says \\"fix it\\" — MUST act"\n---\n# Demo\n'
check(
    fitness._parse_frontmatter_text(fm_dq).get("description") == 'Use when user says "fix it" — MUST act',
    "fitness frontmatter parses double quotes with escaped inner quotes",
)
fm_sq = "---\nname: 'demo'\ndescription: 'It''s explicit — ''run now'''\n---\n"
check(
    fitness._parse_frontmatter_text(fm_sq).get("description") == "It's explicit — 'run now'",
    "fitness frontmatter parses single quotes with '' escapes",
)
fm_lit = "---\nname: demo\ndescription: |\n  line one\n  line two\n---\n"
check(
    fitness._parse_frontmatter_text(fm_lit).get("description") == "line one\nline two",
    "fitness frontmatter parses literal block scalar |",
)
fm_fold = "---\nname: demo\ndescription: >-\n  folded part one\n  and part two\n---\n"
check(
    fitness._parse_frontmatter_text(fm_fold).get("description") == "folded part one and part two",
    "fitness frontmatter parses folded block scalar >-",
)

# ── B. fitness.py stream-json trigger detector ──
target = ["fixing-bugs-skill-1234abcd"]
false_pos_read = {
    "type": "assistant",
    "message": {
        "content": [
            {"type": "text", "text": "I see fixing-bugs-skill-1234abcd in commands, let me read src/app.py first."},
            {"type": "tool_use", "name": "Read", "input": {"file_path": "src/app.py"}},
        ]
    },
}
check(
    not fitness._event_triggers_skill(false_pos_read, target),
    "fitness trigger detector rejects Read(src/app.py) + text mention false positive",
)
false_pos_other_skill = {
    "type": "assistant",
    "message": {
        "content": [
            {"type": "text", "text": "Not fixing-bugs-skill-1234abcd"},
            {"type": "tool_use", "name": "Skill", "input": {"skill": "brainstorming-skill-1234abcd"}},
        ]
    },
}
check(
    not fitness._event_triggers_skill(false_pos_other_skill, target),
    "fitness trigger detector rejects Skill invocation of a sibling skill",
)
false_pos_system = {
    "type": "system",
    "tools": ["Skill"],
    "slash_commands": ["fixing-bugs-skill-1234abcd"],
}
check(
    not fitness._event_triggers_skill(false_pos_system, target),
    "fitness trigger detector rejects system command-listing event",
)
true_skill = {
    "type": "assistant",
    "message": {
        "content": [
            {"type": "tool_use", "name": "Skill", "input": {"skill": "/fixing-bugs-skill-1234abcd"}},
        ]
    },
}
check(
    fitness._event_triggers_skill(true_skill, target),
    "fitness trigger detector accepts Skill tool_use matching target",
)
true_cmd_read = {
    "type": "assistant",
    "message": {
        "content": [
            {"type": "tool_use", "name": "Read", "input": {"file_path": "/tmp/scratch/.claude/commands/fixing-bugs-skill-1234abcd.md"}},
        ]
    },
}
check(
    fitness._event_triggers_skill(true_cmd_read, target),
    "fitness trigger detector accepts Read of .claude/commands/<target>.md",
)

# ── C. fitness.py 0-trigger n/a metrics & all-invalid count ──
m_zero = fitness._compute_trigger_metrics([
    {"should_trigger": True, "triggered": False, "pass": False},
    {"should_trigger": False, "triggered": False, "pass": True},
])
check(
    m_zero["precision"] is None and m_zero["recall"] == 0.0,
    "fitness 0-trigger reports precision=None (n/a) instead of bogus 1.00",
)
m_no_pos = fitness._compute_trigger_metrics([
    {"should_trigger": False, "triggered": False, "pass": True},
])
check(
    m_no_pos["precision"] is None and m_no_pos["recall"] is None,
    "fitness 0-positive/0-trigger reports both precision=None and recall=None",
)

# ── D. compliance.py trace builder, >24KB FINAL ANSWER preservation, judge parser, supporting-file staging ──
stream_lines = "\n".join([
    json.dumps({"type": "assistant", "message": {"content": [
        {"type": "text", "text": "Reproducing first"},
        {"type": "tool_use", "name": "Write", "input": {"file_path": "tests/repro.py", "content": "def test_bug(): assert 1 == 2"}},
        {"type": "tool_use", "name": "Edit", "input": {"file_path": "src/calc.py", "old_string": "return None", "new_string": "return 0"}},
        {"type": "tool_use", "name": "Agent", "input": {"description": "Audit", "prompt": "Review diff for regressions"}},
        {"type": "tool_use", "name": "Skill", "input": {"skill": "fixing-bugs"}},
    ]}}),
    json.dumps({"type": "user", "message": {"content": [
        {"type": "tool_result", "content": "1 passed"}
    ]}}),
    json.dumps({"type": "result", "is_error": False, "result": "FINAL_VERDICT_SENTINEL_XYZ"}),
])
trace_txt, trace_ok = compliance._parse_trace_stream(stream_lines)
check(
    trace_ok
    and "Write: tests/repro.py (def test_bug(): assert 1 == 2)" in trace_txt
    and "Edit: src/calc.py ('return None' -> 'return 0')" in trace_txt
    and "Agent: Audit: Review diff for regressions" in trace_txt
    and "Skill: fixing-bugs" in trace_txt
    and "FINAL_VERDICT_SENTINEL_XYZ" in trace_txt,
    "compliance trace builder extracts Write, Edit, Agent, Skill details and final answer",
)

huge_actions = "--- ACTIONS TAKEN, IN ORDER ---\n1. HEAD_ACTION_TOKEN\n" + ("2. step filler line\n" * 2000) + "9999. TAIL_ACTION_TOKEN"
final_ans = "FINAL_START_TOKEN " + ("verified detail " * 300) + "FINAL_END_TOKEN"
huge_transcript = f"{huge_actions}\n\n--- FINAL ANSWER ---\n{final_ans}"
check(len(huge_transcript) > 35000, "synthetic transcript exceeds 35KB")
budgeted = compliance._budget_transcript(huge_transcript, max_chars=24000)
check(
    len(budgeted) <= 24000
    and "HEAD_ACTION_TOKEN" in budgeted
    and "TAIL_ACTION_TOKEN" in budgeted
    and f"--- FINAL ANSWER ---\n{final_ans}" in budgeted,
    "compliance _budget_transcript preserves head + tail of ACTIONS and 100% of FINAL ANSWER",
)

judge_prose = 'Note: agent edited `function f() { return {}; }`.\nResult:\n{"passed": [1, 1, 2, 0, -1, 99, true, "3"], "reason": "met 1 and 2"}'
p_cnt, p_reason = compliance._parse_judge_output(judge_prose, n_expectations=3)
check(
    p_cnt == 2 and p_reason == "met 1 and 2",
    "compliance judge parser handles leading {} braces, deduplicates [1,1], and enforces 1..N integer bounds",
)

scratch_git = tmp / "compliance_scratch"
(scratch_git / ".git" / "info").mkdir(parents=True)
ref_dir = compliance._stage_supporting_files(str(root / "skills" / "zh-CN" / "continuous-work-mode"), str(scratch_git))
staged_ckpt = pathlib.Path(ref_dir) / "checkpoint.sh"
staged_gate = pathlib.Path(ref_dir) / "installing-the-gate.md"
prompt_built = compliance._build_skill_prompt("SKILL BODY", "USER TASK", ref_dir)
exclude_txt = (scratch_git / ".git" / "info" / "exclude").read_text(encoding="utf-8")
check(
    staged_ckpt.is_file()
    and not staged_ckpt.is_symlink()
    and staged_gate.is_file()
    and not os.access(ref_dir, os.W_OK)
    and f"Supporting files referenced via @<file> live in: {ref_dir}/" in prompt_built
    and "/.omnipowers-skill-ref/" in exclude_txt,
    "compliance stages supporting files (resolving locale symlinks) read-only with header path and git exclude",
)
compliance._rmtree_force(str(scratch_git))
check(not scratch_git.exists(), "compliance _rmtree_force cleans up read-only staged directory")

# ── E. optimize.py deterministic session_id split, relevance digest text, and candidate style gate ──
tasks_sample = [
    SimpleNamespace(id=f"task_{i}", source_sessions=[f"sess_{i // 3}"], origin="real", split="train")
    for i in range(18)
]
optimize.assign_session_splits(tasks_sample, holdout_fraction=0.34, seed=42)
by_sess = {}
for t in tasks_sample:
    by_sess.setdefault(t.source_sessions[0], set()).add(t.split)
first_assignment = [t.split for t in tasks_sample]
optimize.assign_session_splits(tasks_sample, holdout_fraction=0.34, seed=42)
second_assignment = [t.split for t in tasks_sample]
all_splits = set(first_assignment)
check(
    all(len(s) == 1 for s in by_sess.values())
    and "train" in all_splits and "val" in all_splits
    and first_assignment == second_assignment,
    "optimize assign_session_splits has zero intra-session leakage and is deterministic across runs",
)

digest_obj = SimpleNamespace(
    user_prompts=["fix login bug"],
    assistant_finals=["SECRET_ASSISTANT_FINAL_LEAK_TOKEN"],
    project="/work/myapp",
    git_branch="fix/auth",
    files_touched=["src/auth.py"],
    tools_used=["Bash"],
)
dtxt = optimize._digest_text(digest_obj)
check(
    "fix login bug" in dtxt and "SECRET_ASSISTANT_FINAL_LEAK_TOKEN" not in dtxt,
    "optimize _digest_text excludes assistant_finals from relevance pre-filter",
)

bad_cand = tmp / "bad_SKILL.md"
bad_cand.write_text(
    "---\nname: brainstorming\ndescription: Valid description\n---\n\n# Brainstorming\n\n"
    "> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.\n\n"
    "- Task starts → you MUST try to check files where appropriate, e.g. config.\n",
    encoding="utf-8",
)
ok_cand_flag, cand_errs = optimize.validate_candidate_skill(str(bad_cand), "en", "brainstorming")
check(not ok_cand_flag and len(cand_errs) >= 1, "optimize validate_candidate_skill rejects style-gate violations")

good_cand = root / "skills" / "en" / "brainstorming" / "SKILL.md"
ok_good_flag, good_errs = optimize.validate_candidate_skill(str(good_cand), "en", "brainstorming")
check(ok_good_flag and not good_errs, "optimize validate_candidate_skill accepts compliant live SKILL.md")

# ── F. Hardened style_gate.py, style_gate_zh.py, frontmatter, and locale_parity.py ──
en_fence_test = tmp / "en_fence.md"
en_fence_test.write_text(
    "---\nname: demo\ndescription: Demo\n---\n\n"
    "> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.\n\n"
    "````markdown\n"
    "```text\n"
    "Inside nested 3-backtick block: because e.g. try to where appropriate\n"
    "```\n"
    "Still inside outer 4-backtick fence: because i.e. good practice\n"
    "````\n\n"
    "> Arbitrary blockquote because this is narrative.\n"
    "- Condition → you MUST act, i.e. run tests.\n",
    encoding="utf-8",
)
en_hits = style_gate.scan(en_fence_test)
hit_words = [w.lower() for _, w, _ in en_hits]
check(
    len(en_hits) == 2 and "because" in hit_words and "i.e." in hit_words,
    "style_gate tracks 4-backtick outer fences, flags non-BCP14 blockquotes, and catches i.e.",
)

zh_test = tmp / "zh_test.md"
zh_test.write_text(
    '---\nname: demo\ndescription: "当用户说 \\"必须修复\\" 时使用 — 你必须先复现"\n---\n\n'
    "> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。\n\n"
    "第一行以逗号结尾，\n"
    "第二行继续写中文句子。\n",
    encoding="utf-8",
)
zh_hits = style_gate_zh.scan(zh_test)
zh_words = [w for _, w, _ in zh_hits]
check(
    "必须" in zh_words and "mid-sentence wrap" in zh_words and zh_words.count("必须") == 1,
    "style_gate_zh flags unquoted modal in frontmatter description (exempting quoted trigger) and comma-ending wrap",
)

# Synthetic locale_parity check: dangling @helper.sh, abbreviated BCP 14 note, missing README & skill-map entries
fake_tree = tmp / "parity_repo"
(fake_tree / "skills" / "en" / "using-omnipowers").mkdir(parents=True)
(fake_tree / "skills" / "en" / "alpha").mkdir(parents=True)
(fake_tree / "README.md").write_text("# test\n[u](skills/en/using-omnipowers/SKILL.md)\n", encoding="utf-8")
(fake_tree / "skills" / "en" / "using-omnipowers" / "SKILL.md").write_text(
    "---\nname: using-omnipowers\ndescription: d\n---\n> Normative keywords — MUST … BCP 14\n",
    encoding="utf-8",
)
(fake_tree / "skills" / "en" / "using-omnipowers" / "skill-map.md").write_text(
    "> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.\n",
    encoding="utf-8",
)
(fake_tree / "skills" / "en" / "alpha" / "SKILL.md").write_text(
    "---\nname: alpha\ndescription: d\n---\n"
    "> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.\n"
    "Run `@missing.sh`.\n",
    encoding="utf-8",
)
p_proc = subprocess.run(
    [sys.executable, str(root / "tests" / "locale_parity.py"), "--root", str(fake_tree)],
    capture_output=True, text=True,
)
check(
    p_proc.returncode == 1
    and "@missing.sh" in p_proc.stdout
    and "abbreviated BCP 14 note" in p_proc.stdout
    and "missing skill in skill-map.md: alpha" in p_proc.stdout
    and "README.md missing link to skills/en/alpha/SKILL.md" in p_proc.stdout,
    "locale_parity detects @script.sh dangling pointer, abbreviated BCP 14 note, missing skill-map entry, and missing README link",
)

sys.exit(1 if failures else 0)
PY
)"
py_rc=$?
while IFS= read -r line; do
  case "$line" in
    PASS:*) ok "${line#PASS: }" ;;
    FAIL:*) bad "${line#FAIL: }" ;;
  esac
done <<< "$py_out"
[ "$py_rc" = 0 ] || bad "python unit test block exited $py_rc"

# 5. Frontmatter stdlib parser hardening tests (forcing PyYAML absence via sys.modules['yaml']=None)
fm_bad_cases="$(python3 - "$TMP_DIR" <<'PY'
import pathlib, subprocess, sys
tmp = pathlib.Path(sys.argv[1]) / "fm_cases"

cases = {
    "unclosed_dq": '---\nname: demo\ndescription: "unclosed quote\n---\n',
    "unescaped_inner": '---\nname: demo\ndescription: "hello "world" bad"\n---\n',
    "garbage_line": '---\nname: demo\nnot a key value line\ndescription: ok\n---\n',
    "trailing_colon": '---\nname: demo\ndescription: trailing bare colon:\n---\n',
    "empty_quoted_desc": '---\nname: demo\ndescription: ""\n---\n',
}

# Extract the stdlib validation logic by running a fake skills tree through test-frontmatter.sh
all_caught = True
for cname, content in cases.items():
    fake_root = tmp / cname
    sk_dir = fake_root / "skills" / "zh-CN" / "demo"
    (fake_root / "tests").mkdir(parents=True)
    sk_dir.mkdir(parents=True)
    (sk_dir / "SKILL.md").write_text(content, encoding="utf-8")
    # Copy test-frontmatter.sh and force --no-pyyaml inside validate_one
    tf_src = pathlib.Path("tests/test-frontmatter.sh").read_text(encoding="utf-8")
    tf_no_yaml = tf_src.replace('validate_one "$md" "$name"', 'validate_one "$md" "$name" --no-pyyaml')
    tf_path = fake_root / "tests" / "test-frontmatter.sh"
    tf_path.write_text(tf_no_yaml, encoding="utf-8")
    proc = subprocess.run(["bash", str(tf_path)], capture_output=True, text=True)
    if proc.returncode == 0 or "zh-CN/demo" not in proc.stdout:
        print(f"FAIL:{cname}:rc={proc.returncode}:out={proc.stdout.strip()}")
        all_caught = False
    else:
        print(f"PASS:{cname}")
sys.exit(0 if all_caught else 1)
PY
)"
while IFS= read -r line; do
  case "$line" in
    PASS:*) ok "frontmatter stdlib parser (no PyYAML) rejects ${line#PASS:} and prints locale/name" ;;
    FAIL:*) bad "frontmatter stdlib parser missed ${line#FAIL:}" ;;
  esac
done <<< "$fm_bad_cases"

# 6. End-to-end subprocess tests with a stub `claude` binary (zero network/API calls)
FAKE_BIN="$TMP_DIR/fake_bin"
FAKE_HOME="$TMP_DIR/fake_home"
mkdir -p "$FAKE_BIN" "$FAKE_HOME"
ARGS_LOG="$TMP_DIR/claude_args.log"

cat > "$FAKE_BIN/claude" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${FAKE_CLAUDE_LOG}"
if [ "${FAKE_CLAUDE_MODE:-ok}" = "error" ]; then
  printf '{"type":"result","is_error":true,"result":"api failure"}\n'
  exit 0
fi
case "$*" in
  *stream-json*)
    printf '{"type":"assistant","message":{"content":[{"type":"text","text":"working"}]}}\n'
    printf '{"type":"result","is_error":false,"result":"completed task"}\n'
    ;;
  *)
    printf '{"is_error":false,"result":"{\\"passed\\": [1, 1], \\"reason\\": \\"ok\\"}"}\n'
    ;;
esac
EOF
chmod +x "$FAKE_BIN/claude"

EVAL_JSON="$TMP_DIR/triggers.json"
printf '[{"query":"fix bug","should_trigger":true}]\n' > "$EVAL_JSON"

# 6a. fitness.py triggers exits 1 when all runs are invalid, and passes --setting-sources project --max-turns 6
: > "$ARGS_LOG"
HOME="$FAKE_HOME" PATH="$FAKE_BIN:$PATH" FAKE_CLAUDE_LOG="$ARGS_LOG" FAKE_CLAUDE_MODE="error" \
  python3 "$OMNIPOWERS_ROOT/scripts/fitness.py" triggers --skill fixing-bugs --eval-set "$EVAL_JSON" --runs 1 --workers 1 --skip-warmup >/dev/null 2>&1
rc_trig_inv=$?
[ "$rc_trig_inv" = 1 ] && ok "fitness.py triggers exits 1 when len(rows_v) == 0 (all runs invalid)" || bad "fitness.py triggers exited $rc_trig_inv on all-invalid"
logged_trig="$(cat "$ARGS_LOG")"
assert_contains "$logged_trig" "--setting-sources project" "fitness.py passes --setting-sources project to claude -p"
assert_contains "$logged_trig" "--max-turns 6" "fitness.py passes --max-turns 6 to claude -p"

# 6b. compliance.py passes --allowedTools, --setting-sources project, --max-turns 20, drops --include-partial-messages,
#     warns [UNDERPOWERED] when scenarios < 3 / total < 15, and exits 1 when all runs are invalid.
SCEN_JSON="$TMP_DIR/compliance.json"
printf '[{"prompt":"fix bug","expectations":["reproduced first","ran tests"]}]\n' > "$SCEN_JSON"

: > "$ARGS_LOG"
comp_ok_out="$(HOME="$FAKE_HOME" PATH="$FAKE_BIN:$PATH" FAKE_CLAUDE_LOG="$ARGS_LOG" FAKE_CLAUDE_MODE="ok" \
  python3 "$OMNIPOWERS_ROOT/scripts/compliance.py" run --skill fixing-bugs --scenarios "$SCEN_JSON" --runs 1 --workers 1 --skip-warmup 2>&1)"
rc_comp_ok=$?
[ "$rc_comp_ok" = 0 ] && ok "compliance.py exits 0 on valid stubbed A/B run" || bad "compliance.py exited $rc_comp_ok"
assert_contains "$comp_ok_out" "\\[UNDERPOWERED\\]" "compliance.py warns [UNDERPOWERED] when total < 15 or scenarios < 3"
logged_comp="$(cat "$ARGS_LOG")"
assert_contains "$logged_comp" "--allowedTools Bash,Read,Edit,Write,Glob,Grep" "compliance.py passes --allowedTools to claude -p"
assert_contains "$logged_comp" "--setting-sources project" "compliance.py passes --setting-sources project to claude -p"
assert_contains "$logged_comp" "--max-turns 20" "compliance.py passes --max-turns 20 to claude -p"
assert_not_contains "$logged_comp" "--include-partial-messages" "compliance.py drops --include-partial-messages"

HOME="$FAKE_HOME" PATH="$FAKE_BIN:$PATH" FAKE_CLAUDE_LOG="$ARGS_LOG" FAKE_CLAUDE_MODE="error" \
  python3 "$OMNIPOWERS_ROOT/scripts/compliance.py" run --skill fixing-bugs --scenarios "$SCEN_JSON" --runs 1 --workers 1 --skip-warmup >/dev/null 2>&1
rc_comp_inv=$?
[ "$rc_comp_inv" = 1 ] && ok "compliance.py exits 1 when all runs are invalid" || bad "compliance.py exited $rc_comp_inv on all-invalid"

summary
