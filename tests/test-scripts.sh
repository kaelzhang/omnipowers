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

# ── C2. fitness.py watchdog post-turn-1 timeout returning None (C-1) + fixture setup.sh check=True + round/warmup safety (I-8) ──
import tempfile as _tempfile
import time as _time

stall_bin = tmp / "stall_bin"
stall_bin.mkdir(parents=True, exist_ok=True)
stall_claude = stall_bin / "claude"
stall_claude.write_text(
    "#!/usr/bin/env python3\n"
    "import json, sys, time\n"
    'print(json.dumps({"type": "assistant", "message": {"content": [{"type": "text", "text": "turn 1 thinking"}]}}), flush=True)\n'
    "time.sleep(15)\n",
    encoding="utf-8",
)
stall_claude.chmod(0o755)
old_path = os.environ.get("PATH", "")
os.environ["PATH"] = f"{stall_bin}{os.pathsep}{old_path}"
try:
    t0 = _time.monotonic()
    res_stall = fitness._run_one_trigger("fix bug", "desc", "fixing-bugs", timeout=1, model="")
    elapsed = _time.monotonic() - t0
finally:
    os.environ["PATH"] = old_path
check(
    res_stall is None and elapsed < 6.0,
    f"fitness _run_one_trigger watchdog kills stalled process and returns None (not False) after turn-1 assistant (elapsed={elapsed:.2f}s)",
)

bad_fx_root = tmp / "bad_fixtures"
bad_fx = bad_fx_root / "broken"
bad_fx.mkdir(parents=True, exist_ok=True)
(bad_fx / "setup.sh").write_text("#!/usr/bin/env bash\nexit 1\n", encoding="utf-8")
res_bad_fx = fitness._run_one_trigger("fix bug", "desc", "fixing-bugs", timeout=5, model="", fixture_dir=str(bad_fx))
check(res_bad_fx is None, "fitness _run_one_trigger returns None when fixture setup.sh exits non-zero (I-8)")

# cmd_triggers warmup safety on FileNotFoundError & model forwarding
warm_eval = tmp / "warm_triggers.json"
warm_eval.write_text('[{"query": "q", "should_trigger": false}]', encoding="utf-8")
empty_bin = tmp / "empty_bin"
empty_bin.mkdir(exist_ok=True)
os.environ["PATH"] = str(empty_bin)
try:
    rc_no_cli = fitness.cmd_triggers(SimpleNamespace(
        skill="fixing-bugs", eval_set=str(warm_eval), runs=1, timeout=2,
        workers=1, fixtures_root="", model="claude-sonnet-test", skip_warmup=False,
    ))
finally:
    os.environ["PATH"] = old_path
check(rc_no_cli == 1, "fitness cmd_triggers warmup handles missing claude binary (FileNotFoundError) cleanly (I-8)")

warm_log = tmp / "warm_model.log"
warm_bin = tmp / "warm_bin"
warm_bin.mkdir(exist_ok=True)
(warm_bin / "claude").write_text(
    "#!/usr/bin/env python3\n"
    "import json, os, sys\n"
    f"open({str(warm_log)!r}, 'a', encoding='utf-8').write(' '.join(sys.argv[1:]) + '\\n')\n"
    "if 'stream-json' in sys.argv:\n"
    '    print(json.dumps({"type": "assistant", "message": {"content": [{"type": "text", "text": "ok"}]}}))\n'
    '    print(json.dumps({"type": "result", "is_error": False, "result": "ok"}))\n'
    "else:\n"
    '    print(json.dumps({"is_error": False, "result": "OK"}))\n',
    encoding="utf-8",
)
(warm_bin / "claude").chmod(0o755)
os.environ["PATH"] = f"{warm_bin}{os.pathsep}{old_path}"
try:
    rc_warm_ok = fitness.cmd_triggers(SimpleNamespace(
        skill="fixing-bugs", eval_set=str(warm_eval), runs=1, timeout=5,
        workers=1, fixtures_root="", model="custom-warmup-model", skip_warmup=False,
    ))
finally:
    os.environ["PATH"] = old_path
warm_lines = warm_log.read_text(encoding="utf-8").splitlines()
check(
    rc_warm_ok == 0 and any("Reply OK" in ln and "--model custom-warmup-model" in ln for ln in warm_lines),
    "fitness cmd_triggers warmup forwards --model when args.model is set (I-8)",
)

# cmd_round upfront --skills validation BEFORE preflight_cli
preflight_called = False
orig_preflight = fitness.preflight_cli
def _spy_preflight(model=""):
    global preflight_called
    preflight_called = True
    return True, "ok"
fitness.preflight_cli = _spy_preflight
try:
    rc_bad_round = fitness.cmd_round(SimpleNamespace(
        skills="fixing-bugs,not-a-real-skill",
        fitness_root=str(tmp),
        phase="all", runs=1, timeout=5, compliance_timeout=5, workers=1, model="", locale="en",
    ))
finally:
    fitness.preflight_cli = orig_preflight
check(
    rc_bad_round == 2 and not preflight_called,
    "fitness cmd_round validates --skills and exits 2 BEFORE calling preflight_cli (I-8)",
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

# ── D2. compliance.py safe --baseline supporting-file staging (C-2) & _fixture_scratch cleanup (I-8) ──
c_skill_dir = str(root / "skills" / "en" / "continuous-work-mode")
loose_dir = tmp / "loose_baseline_dir"
loose_dir.mkdir(parents=True, exist_ok=True)
(loose_dir / "prev.md").write_text("# Old variant\n", encoding="utf-8")
(loose_dir / "proposed_SKILL.md").write_text("# Staged variant\n", encoding="utf-8")
(loose_dir / "SECRET_SIBLING_CANARY.txt").write_text("do not copy", encoding="utf-8")

ded_dir = tmp / "dedicated_baseline_skill"
ded_dir.mkdir(parents=True, exist_ok=True)
(ded_dir / "SKILL.md").write_text("# Dedicated SKILL.md\n", encoding="utf-8")
(ded_dir / "custom_support.md").write_text("custom support", encoding="utf-8")

tmp_root_skill = pathlib.Path(_tempfile.gettempdir()) / f"SKILL.md"
# Also test path directly inside tempfile.gettempdir() without leaving files behind
check(
    compliance._resolve_baseline_support_dir(str(loose_dir / "prev.md"), c_skill_dir) == c_skill_dir
    and compliance._resolve_baseline_support_dir(str(loose_dir / "proposed_SKILL.md"), c_skill_dir) == c_skill_dir
    and compliance._resolve_baseline_support_dir(str(tmp_root_skill), c_skill_dir) == c_skill_dir
    and compliance._resolve_baseline_support_dir("/tmp/SKILL.md", c_skill_dir) == c_skill_dir
    and compliance._resolve_baseline_support_dir("/tmp/prev.md", c_skill_dir) == c_skill_dir
    and compliance._resolve_baseline_support_dir(str(ded_dir / "SKILL.md"), c_skill_dir) == str(ded_dir),
    "compliance _resolve_baseline_support_dir falls back to skill_dir for non-SKILL.md or /tmp root baselines (C-2)",
)

scratch_base = tmp / "baseline_stage_check"
scratch_base.mkdir(parents=True, exist_ok=True)
resolved_sup = compliance._resolve_baseline_support_dir(str(loose_dir / "prev.md"), c_skill_dir)
ref_base = compliance._stage_supporting_files(resolved_sup, str(scratch_base))
check(
    (pathlib.Path(ref_base) / "checkpoint.sh").is_file()
    and (pathlib.Path(ref_base) / "installing-the-gate.md").is_file()
    and not (pathlib.Path(ref_base) / "SECRET_SIBLING_CANARY.txt").exists(),
    "compliance --baseline prev.md stages real skill_dir supporting files and never copies sibling files (C-2)",
)
compliance._rmtree_force(str(scratch_base))

# _fixture_scratch check=True & zero /tmp/omnipowers_compliance_* leaks on broken setup.sh
before_leaks = set(pathlib.Path(_tempfile.gettempdir()).glob("omnipowers_compliance_*"))
raised_fx = False
try:
    compliance._fixture_scratch(str(bad_fx_root), "broken")
except subprocess.CalledProcessError:
    raised_fx = True
after_leaks = set(pathlib.Path(_tempfile.gettempdir()).glob("omnipowers_compliance_*")) - before_leaks
check(
    raised_fx and not after_leaks,
    "compliance _fixture_scratch raises on failing setup.sh (check=True) and cleans up scratch dir without leaking (I-8)",
)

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

# ── E2. optimize.py 3-session val/test rebalance preserving train (I-5) + full candidate validation & stale index pop (I-6) ──
three_sess_ok = True
for s_seed in range(60):
    t3 = [SimpleNamespace(id=f"t_{i}", session_id=f"s_{i}", origin="real", split="train") for i in range(3)]
    optimize.assign_session_splits(t3, val_fraction=0.34, test_fraction=0.20, holdout_fraction=0.34, seed=s_seed)
    if {t.split for t in t3} != {"train", "val", "test"}:
        three_sess_ok = False
        break
check(
    three_sess_ok,
    "optimize assign_session_splits with 3 sessions and val_fraction>0, test_fraction>0 never empties train across 60 seeds (I-5)",
)

t_no_val = [SimpleNamespace(id=f"nv_{i}", session_id=f"nv_s_{i}", origin="real", split="train") for i in range(4)]
optimize.assign_session_splits(t_no_val, val_fraction=0.0, test_fraction=0.5, holdout_fraction=0.34, seed=42)
nv_splits = {t.split for t in t_no_val}
check(
    "val" not in nv_splits and "train" in nv_splits and "test" in nv_splits,
    "optimize assign_session_splits respects explicit val_fraction=0.0 without holdout_fraction overriding it (I-5)",
)

# Candidate validation: duplicate keys, YAML indicators, BCP 14 note, and @<file> pointer check against skills_dir
BCP14_EN = "> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized."

dup_cand = tmp / "dup_SKILL.md"
dup_cand.write_text(f"---\nname: brainstorming\nname: brainstorming\ndescription: Valid\n---\n\n{BCP14_EN}\n", encoding="utf-8")
ok_dup, errs_dup = optimize.validate_candidate_skill(str(dup_cand), "en", "brainstorming")
check(not ok_dup and any("duplicate" in e for e in errs_dup), "optimize rejects duplicate frontmatter keys (I-6)")

ind_ok = True
for ind in ("[", "{", "*", "&", "!", "|", ">", "%", "@", "`"):
    ind_cand = tmp / "ind_SKILL.md"
    ind_cand.write_text(f"---\nname: brainstorming\ndescription: {ind}unquoted\n---\n\n{BCP14_EN}\n", encoding="utf-8")
    ok_i, _ = optimize.validate_candidate_skill(str(ind_cand), "en", "brainstorming")
    if ok_i:
        ind_ok = False
        break
check(ind_ok, "optimize rejects unquoted leading YAML indicators [ { * & ! | > % @ ` (I-6)")

no_bcp_cand = tmp / "nobcp_SKILL.md"
no_bcp_cand.write_text("---\nname: brainstorming\ndescription: Valid\n---\n\n- Task starts → you MUST act.\n", encoding="utf-8")
ok_nb, errs_nb = optimize.validate_candidate_skill(str(no_bcp_cand), "en", "brainstorming")
check(not ok_nb and any("BCP 14" in e for e in errs_nb), "optimize rejects candidate missing canonical 10-keyword BCP 14 note (I-6)")

ptr_bad_cand = tmp / "ptr_bad_SKILL.md"
ptr_bad_cand.write_text(
    f"---\nname: brainstorming\ndescription: Valid\n---\n\n{BCP14_EN}\n\n- Condition → read `@nonexistent-helper.md` and apply it.\n",
    encoding="utf-8",
)
ok_pb, errs_pb = optimize.validate_candidate_skill(str(ptr_bad_cand), "en", "brainstorming")
ptr_good_cand = tmp / "ptr_good_SKILL.md"
ptr_good_cand.write_text(
    f"---\nname: brainstorming\ndescription: Valid\n---\n\n{BCP14_EN}\n\n- Condition → read `@design-it-twice.md` and apply it.\n",
    encoding="utf-8",
)
ok_pg, errs_pg = optimize.validate_candidate_skill(str(ptr_good_cand), "en", "brainstorming")
check(
    not ok_pb and any("@nonexistent-helper.md" in e for e in errs_pb) and ok_pg and not errs_pg,
    "optimize validates candidate @<file> pointers against skills/<locale>/<skill>/ directory (I-6)",
)

# Stale driver-index.json cleanup in cmd_run when candidate is rejected or unaccepted (I-6) + config fraction forwarding (I-5)
import types as _types
fake_so_dir = tmp / "fake_skillopt"
fake_eval_dir = tmp / "fake_eval" / "brainstorming"
fake_art_dir = tmp / "fake_skillopt_art"
fake_eval_dir.mkdir(parents=True, exist_ok=True)
fake_art_dir.mkdir(parents=True, exist_ok=True)
(fake_eval_dir / "config.json").write_text('{"val_fraction": 0.34, "test_fraction": 0.20, "backend": "mock"}', encoding="utf-8")
(fake_eval_dir / "tasks.json").write_text('{"reviewed": true, "tasks": []}', encoding="utf-8")

captured_splits = {}
pkg_so = _types.ModuleType("skillopt_sleep")
mod_cfg = _types.ModuleType("skillopt_sleep.config")
mod_cfg.load_config = lambda **kw: dict({"holdout_fraction": 0.34, "seed": 42, "max_tasks_per_night": 40}, **kw)
mod_tf = _types.ModuleType("skillopt_sleep.tasks_file")
mod_tf.load_tasks_file = lambda tf, holdout_fraction=0.34, seed=42: (
    [SimpleNamespace(id=f"ct_{i}", session_id=f"cs_{i}", origin="real", split="train") for i in range(3)],
    {"reviewed": True},
)
mod_mine = _types.ModuleType("skillopt_sleep.mine")
mod_mine.filter_tasks_for_target = lambda pool, txt, p: pool
mod_cyc = _types.ModuleType("skillopt_sleep.cycle")
bad_stage_dir = fake_art_dir / "new_bad_staging"
bad_stage_dir.mkdir(parents=True, exist_ok=True)
(bad_stage_dir / "proposed_SKILL.md").write_text("---\nname: brainstorming\ndescription: Valid\n---\n# missing BCP14\n", encoding="utf-8")
def _fake_cycle(scfg, seed_tasks, dry_run=False):
    captured_splits["splits"] = {t.split for t in seed_tasks}
    return SimpleNamespace(
        staging_dir=str(bad_stage_dir),
        report=SimpleNamespace(gate_action="accepted", accepted=True, n_tasks=len(seed_tasks), baseline_score=0.5, candidate_score=0.8),
    )
mod_cyc.run_sleep_cycle = _fake_cycle

saved_mods = {k: sys.modules.get(k) for k in ("skillopt_sleep", "skillopt_sleep.config", "skillopt_sleep.tasks_file", "skillopt_sleep.mine", "skillopt_sleep.cycle")}
orig_idx_path, orig_art_dir, orig_mock_env = optimize.INDEX_PATH, optimize.ARTIFACT_DIR, os.environ.get("OMNIPOWERS_OPTIMIZE_MOCK")
try:
    sys.modules["skillopt_sleep"] = pkg_so
    sys.modules["skillopt_sleep.config"] = mod_cfg
    sys.modules["skillopt_sleep.tasks_file"] = mod_tf
    sys.modules["skillopt_sleep.mine"] = mod_mine
    sys.modules["skillopt_sleep.cycle"] = mod_cyc
    optimize.ARTIFACT_DIR = str(fake_art_dir)
    optimize.INDEX_PATH = str(fake_art_dir / "driver-index.json")
    os.environ["OMNIPOWERS_OPTIMIZE_MOCK"] = "1"
    optimize._write_index({"brainstorming": "/stale/old/staging", "fixing-bugs": "/keep/other"})
    rc_opt_run = optimize.cmd_run(SimpleNamespace(
        locale="en", eval_root=str(tmp / "fake_eval"), all_skills=False,
        skill="brainstorming", backend="mock", model="", dry=False,
        source="", lookback_hours=None, max_tasks=None, jobs=1, pool="", progress=False, json=True,
    ))
    updated_idx = optimize._read_index()
finally:
    optimize.INDEX_PATH, optimize.ARTIFACT_DIR = orig_idx_path, orig_art_dir
    if orig_mock_env is None:
        os.environ.pop("OMNIPOWERS_OPTIMIZE_MOCK", None)
    else:
        os.environ["OMNIPOWERS_OPTIMIZE_MOCK"] = orig_mock_env
    for k, v in saved_mods.items():
        if v is None:
            sys.modules.pop(k, None)
        else:
            sys.modules[k] = v

check(
    rc_opt_run == 0
    and "brainstorming" not in updated_idx
    and updated_idx.get("fixing-bugs") == "/keep/other"
    and not bad_stage_dir.exists()
    and captured_splits.get("splits") == {"train", "val", "test"},
    "optimize cmd_run forwards val/test fractions to assign_session_splits and pops stale driver-index entry on rejected candidate (I-5, I-6)",
)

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

# Inline ```code``` non-fence, multi-backtick code spans, and escaped quotes (I-9)
en_inline_bt = tmp / "en_inline_bt.md"
en_inline_bt.write_text(
    f"---\nname: demo\ndescription: Demo\n---\n\n{BCP14_EN}\n\n"
    "```inline_triple``` must not open a fence because we flag this line.\n"
    'Use ``double `because` span`` and "escaped \\"try to\\" quote" where appropriate.\n',
    encoding="utf-8",
)
bt_hits = style_gate.scan(en_inline_bt)
bt_words = [w.lower() for _, w, _ in bt_hits]
check(
    len(bt_hits) == 2 and bt_words == ["because", "where appropriate"],
    "style_gate treats inline ```code``` as non-fence and exempts multi-backtick spans + escaped quotes (I-9)",
)

zh_bq_wrap = tmp / "zh_bq_wrap.md"
zh_bq_wrap.write_text(
    "---\nname: demo\ndescription: 触发描述\n---\n\n"
    "> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。\n\n"
    "> 引用第一行结束于代码 `foo()`\n"
    "> 引用第二行继续写中文。\n\n"
    "普通行结束于引号 \"ok\"，\n"
    "下一行继续写中文。\n",
    encoding="utf-8",
)
zh_bq_hits = style_gate_zh.scan(zh_bq_wrap)
check(
    [w for _, w, _ in zh_bq_hits] == ["mid-sentence wrap", "mid-sentence wrap"],
    "style_gate_zh detects mid-sentence wraps inside blockquotes and after lines ending with inline code/quotes (I-9)",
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

# 5. Frontmatter stdlib parser hardening tests (forcing PyYAML absence via OMNIPOWERS_NO_PYYAML=1, plus en CJK rejection)
fm_bad_cases="$(python3 - "$OMNIPOWERS_ROOT" "$TMP_DIR" <<'PY'
import os, pathlib, subprocess, sys
root = pathlib.Path(sys.argv[1]).resolve()
tmp = pathlib.Path(sys.argv[2]).resolve() / "fm_cases"

cases = {
    "unclosed_dq": ("zh-CN", '---\nname: demo\ndescription: "unclosed quote\n---\n'),
    "unescaped_inner": ("zh-CN", '---\nname: demo\ndescription: "hello "world" bad"\n---\n'),
    "garbage_line": ("zh-CN", '---\nname: demo\nnot a key value line\ndescription: ok\n---\n'),
    "trailing_colon": ("zh-CN", '---\nname: demo\ndescription: trailing bare colon:\n---\n'),
    "empty_quoted_desc": ("zh-CN", '---\nname: demo\ndescription: ""\n---\n'),
    "duplicate_key": ("en", '---\nname: demo\nname: demo\ndescription: ok\n---\n'),
    "en_cjk_desc": ("en", '---\nname: demo\ndescription: "Trigger when user says 修复"\n---\n'),
}

tf_src = (root / "tests" / "test-frontmatter.sh").read_text(encoding="utf-8")
all_caught = True
for cname, (loc, content) in cases.items():
    fake_root = tmp / cname
    sk_dir = fake_root / "skills" / loc / "demo"
    (fake_root / "tests").mkdir(parents=True)
    sk_dir.mkdir(parents=True)
    (sk_dir / "SKILL.md").write_text(content, encoding="utf-8")
    tf_path = fake_root / "tests" / "test-frontmatter.sh"
    tf_path.write_text(tf_src, encoding="utf-8")
    for no_yaml in ("0", "1"):
        env = dict(os.environ)
        if no_yaml == "1":
            env["OMNIPOWERS_NO_PYYAML"] = "1"
        else:
            env.pop("OMNIPOWERS_NO_PYYAML", None)
        proc = subprocess.run(["bash", str(tf_path)], capture_output=True, text=True, env=env)
        expected_label = f"{loc}/demo"
        if proc.returncode == 0 or expected_label not in proc.stdout:
            print(f"FAIL:{cname}(no_yaml={no_yaml}):rc={proc.returncode}:out={proc.stdout.strip()}")
            all_caught = False
            break
    else:
        print(f"PASS:{cname}")
sys.exit(0 if all_caught else 1)
PY
)"
fm_rc=$?
while IFS= read -r line; do
  case "$line" in
    PASS:*) ok "frontmatter validator rejects ${line#PASS:} and prints locale/name" ;;
    FAIL:*) bad "frontmatter validator missed ${line#FAIL:}" ;;
  esac
done <<< "$fm_bad_cases"
[ "$fm_rc" = 0 ] || bad "frontmatter python test block exited $fm_rc"

# 6. End-to-end subprocess tests with a stub `claude` binary (zero network/API calls)
FAKE_BIN="$TMP_DIR/fake_bin"
FAKE_HOME="$TMP_DIR/fake_home"
mkdir -p "$FAKE_BIN" "$FAKE_HOME"
ARGS_LOG="$TMP_DIR/claude_args.log"

cat > "$FAKE_BIN/claude" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${FAKE_CLAUDE_LOG}"
if [ -n "${FAKE_REF_LOG:-}" ] && [ -d ".omnipowers-skill-ref" ]; then
  ls -1 ".omnipowers-skill-ref" | paste -sd ',' - >> "${FAKE_REF_LOG}"
fi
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

# 6c. fitness.py round --skills bogus exits 2 before preflight_cli invokes claude
: > "$ARGS_LOG"
HOME="$FAKE_HOME" PATH="$FAKE_BIN:$PATH" FAKE_CLAUDE_LOG="$ARGS_LOG" \
  python3 "$OMNIPOWERS_ROOT/scripts/fitness.py" round --skills "fixing-bugs,bogus-nonexistent" --fitness-root "$TMP_DIR" >/dev/null 2>&1
rc_round_bad=$?
[ "$rc_round_bad" = 2 ] && [ ! -s "$ARGS_LOG" ] \
  && ok "fitness.py round exits 2 on unknown --skills without calling preflight_cli" \
  || bad "fitness.py round exited $rc_round_bad or invoked claude ($(wc -c < "$ARGS_LOG") bytes)"

# 6d. compliance.py --baseline <tmp>/prev.md stages real skill_dir supporting files without copying sibling tmp files
PREV_BASE="$TMP_DIR/prev.md"
REF_LOG="$TMP_DIR/ref_files.log"
printf '# Baseline variant referencing @checkpoint.sh\n' > "$PREV_BASE"
: > "$REF_LOG"
HOME="$FAKE_HOME" PATH="$FAKE_BIN:$PATH" FAKE_CLAUDE_LOG="$ARGS_LOG" FAKE_REF_LOG="$REF_LOG" FAKE_CLAUDE_MODE="ok" \
  python3 "$OMNIPOWERS_ROOT/scripts/compliance.py" run --skill continuous-work-mode --baseline "$PREV_BASE" --scenarios "$SCEN_JSON" --runs 1 --workers 1 --skip-warmup >/dev/null 2>&1
rc_base_ok=$?
ref_logged="$(cat "$REF_LOG")"
[ "$rc_base_ok" = 0 ] \
  && assert_contains "$ref_logged" "checkpoint\\.sh" "compliance.py --baseline prev.md stages checkpoint.sh in control arm (C-2)" \
  || bad "compliance.py --baseline prev.md exited $rc_base_ok"
assert_not_contains "$ref_logged" "triggers\\.json|compliance\\.json|prev\\.md" "compliance.py --baseline prev.md does not copy sibling directory files (C-2)"

# 7. Pass-3 regression checks: test-helpers.sh skipped as standalone --test, trailing YAML # comment in style_gate_zh, and non-error "rate limit"/"delimiter" text
bash "$OMNIPOWERS_ROOT/tests/run-skill-tests.sh" --test test-helpers.sh >/dev/null 2>&1
rc_helpers=$?
[ "$rc_helpers" = 2 ] && ok "run-skill-tests.sh skips test-helpers.sh and exits 2 when targeted" || bad "run-skill-tests.sh --test test-helpers.sh exited $rc_helpers"

python3 - "$OMNIPOWERS_ROOT" "$TMP_DIR" <<'PY'
import os, sys
root, tmp = sys.argv[1], sys.argv[2]
sys.path.insert(0, os.path.join(root, "tests"))
sys.path.insert(0, os.path.join(root, "scripts"))
import style_gate_zh, compliance

p_bad = os.path.join(tmp, "zh_comment_modal.md")
open(p_bad, "w", encoding="utf-8").write('---\nname: x\ndescription: "当用户要求时使用——你必须执行" # trailing comment\n---\n\n> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。\n')
assert any(w == "必须" for _, w, _ in style_gate_zh.scan(style_gate_zh.pathlib.Path(p_bad))), "quoted description with # comment must still catch modal"

p_good = os.path.join(tmp, "zh_comment_clean.md")
open(p_good, "w", encoding="utf-8").write('---\nname: x\ndescription: 仅在用户要求时使用——你 MUST 执行 # 这里可以注释\n---\n\n> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。\n')
assert style_gate_zh.scan(style_gate_zh.pathlib.Path(p_good)) == [], "YAML comment modal must not false-flag clean description"

stream_ok = '\n'.join([
    '{"type":"assistant","message":{"content":[{"type":"text","text":"Checking rate limiter delimiter."}]}}',
    '{"type":"result","is_error":false,"result":"Fixed the rate limit and delimiter handling."}'
])
tr, ok_flag = compliance._parse_trace_stream(stream_ok)
assert ok_flag is True and "Fixed the rate limit" in tr, "ordinary 'rate limit' / 'delimiter' result text must not be discarded as quota error"

import fitness, subprocess
orig_run = subprocess.run
try:
    class _FakeProc:
        def __init__(self, stdout): self.stdout = stdout; self.returncode = 0
    subprocess.run = lambda *a, **k: _FakeProc('{"type":"result","is_error":false,"result":"Claude AI usage limit reached|123"}\n')
    ok_pf, msg_pf = fitness.preflight_cli()
    assert ok_pf is False and "usage limit reached" in msg_pf.lower(), "preflight_cli must reject quota banner even when is_error is false"
    subprocess.run = lambda *a, **k: _FakeProc('{"type":"result","is_error":false,"result":"   "}\n')
    ok_empty, _ = fitness.preflight_cli()
    assert ok_empty is False, "preflight_cli must reject empty result"
finally:
    subprocess.run = orig_run
PY
rc_p3=$?
[ "$rc_p3" = 0 ] && ok "style_gate_zh YAML # comments and compliance non-error 'rate limit' text handled accurately" || bad "Pass-3 Python regression checks failed ($rc_p3)"

# Pass-5 regressions: CDPATH isolation, 0-file frontmatter false-green rejection, and OMNIPOWERS_* env isolation
(cd "$OMNIPOWERS_ROOT/tests" && CDPATH=. bash ./test-frontmatter.sh >/dev/null 2>&1) \
  && ok "test-frontmatter.sh succeeds when CDPATH=. is exported" \
  || bad "test-frontmatter.sh failed under CDPATH=."

EMPTY_FM_ROOT="$TMP_DIR/empty_fm_repo"
mkdir -p "$EMPTY_FM_ROOT/tests" "$EMPTY_FM_ROOT/skills"
cp "$OMNIPOWERS_ROOT/tests/test-frontmatter.sh" "$EMPTY_FM_ROOT/tests/test-frontmatter.sh"
bash "$EMPTY_FM_ROOT/tests/test-frontmatter.sh" >/dev/null 2>&1
[ "$?" != 0 ] \
  && ok "test-frontmatter.sh exits non-zero when 0 SKILL.md files match" \
  || bad "test-frontmatter.sh falsely exited 0 with checked=0"

(cd "$OMNIPOWERS_ROOT" && CDPATH=. OMNIPOWERS_TARGETS=claude OMNIPOWERS_LOCALE=bogus FORCE=1 TARGETS=claude LOCALE=bogus bash ./tests/test-install-skills.sh >/dev/null 2>&1) \
  && ok "test-install-skills.sh isolates caller CDPATH and OMNIPOWERS_* / TARGETS / LOCALE env vars" \
  || bad "test-install-skills.sh leaked caller env vars or CDPATH"

# Pass-6 regressions: CDPATH=. on test-fixing-bugs.sh, GIT_DIR hook isolation in test-helpers.sh, and Makefile optimize SKILLS=all
(cd "$OMNIPOWERS_ROOT" && CDPATH=. bash ./tests/test-fixing-bugs.sh >/dev/null 2>&1) \
  && ok "test-fixing-bugs.sh succeeds when invoked from repo root with CDPATH=." \
  || bad "test-fixing-bugs.sh failed under CDPATH=."

FAKE_GIT_DIR="$TMP_DIR/poison_git_dir"
mkdir -p "$FAKE_GIT_DIR"
(cd "$OMNIPOWERS_ROOT" && GIT_DIR="$FAKE_GIT_DIR" GIT_WORK_TREE="$TMP_DIR" bash ./tests/test-continuous-work-mode.sh >/dev/null 2>&1) \
  && ok "test-helpers.sh isolates temp-repo tests from inherited GIT_DIR / GIT_WORK_TREE" \
  || bad "test-continuous-work-mode.sh failed under inherited GIT_DIR / GIT_WORK_TREE"

make_opt_cmd="$(make -C "$OMNIPOWERS_ROOT" --no-print-directory -n optimize SKILLS=all BACKEND=claude LOCALE=zh-CN)"
assert_contains "$make_opt_cmd" "--locale 'zh-CN'.*--skill 'all'.*--backend 'claude'" "Makefile optimize forwards SKILLS=all and LOCALE=zh-CN"

# Pass-7 regression: caller ~/.gitconfig with commit.gpgsign=true and broken gpg.program does not break temp-repo tests
GPG_HOME="$TMP_DIR/poison_gpg_home"
mkdir -p "$GPG_HOME"
printf '[commit]\n\tgpgsign = true\n[gpg]\n\tprogram = /nonexistent/broken-gpg\n' > "$GPG_HOME/.gitconfig"
(cd "$OMNIPOWERS_ROOT" && HOME="$GPG_HOME" bash ./tests/test-continuous-work-mode.sh >/dev/null 2>&1) \
  && ok "test-continuous-work-mode.sh isolates temp repos from caller ~/.gitconfig commit.gpgsign=true" \
  || bad "test-continuous-work-mode.sh failed under caller commit.gpgsign=true"

# Pass-8 regressions: POSIXLY_CORRECT=1 /bin/bash -n syntax check across all .sh files, plus . / .. / traversal --locale & --skill guards
posix_sh_fail=0
for sh_f in "$OMNIPOWERS_ROOT"/skills/en/*/*.sh "$OMNIPOWERS_ROOT"/scripts/*.sh "$OMNIPOWERS_ROOT"/tests/*.sh; do
  [ -f "$sh_f" ] || continue
  if ! POSIXLY_CORRECT=1 /bin/bash -n "$sh_f" >/dev/null 2>&1; then
    bad "POSIXLY_CORRECT=1 /bin/bash -n failed on $sh_f"
    posix_sh_fail=1
  fi
done
[ "$posix_sh_fail" = 0 ] && ok "every repository .sh script passes POSIXLY_CORRECT=1 /bin/bash -n"

bash "$OMNIPOWERS_ROOT/scripts/install-skills.sh" status --locale .. >/dev/null 2>&1
[ "$?" = 2 ] && ok "install-skills.sh rejects --locale .. with exit 2" || bad "install-skills.sh accepted --locale .."
python3 "$OMNIPOWERS_ROOT/scripts/fitness.py" validate --locale .. >/dev/null 2>&1
[ "$?" != 0 ] && ok "fitness.py rejects --locale .. with non-zero exit" || bad "fitness.py accepted --locale .."
python3 "$OMNIPOWERS_ROOT/scripts/fitness.py" triggers --skill ../en/fixing-bugs >/dev/null 2>&1
[ "$?" != 0 ] && ok "fitness.py triggers rejects traversal --skill" || bad "fitness.py triggers accepted traversal --skill"
python3 "$OMNIPOWERS_ROOT/scripts/compliance.py" run --locale . --skill fixing-bugs >/dev/null 2>&1
[ "$?" != 0 ] && ok "compliance.py rejects --locale . with non-zero exit" || bad "compliance.py accepted --locale ."
python3 "$OMNIPOWERS_ROOT/scripts/compliance.py" run --skill ../en/fixing-bugs >/dev/null 2>&1
[ "$?" != 0 ] && ok "compliance.py rejects traversal --skill" || bad "compliance.py accepted traversal --skill"

summary
