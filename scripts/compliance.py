#!/usr/bin/env python3
"""compliance.py — behavioral A/B: does a skill change what the agent DOES?

Trigger evals answer "does the description fire?". This answers the question that
decides a skill's fate: **compliance delta vs a no-skill control**. For each
scenario we run the same task twice in an identical fixture — once with the skill
text (and staged supporting files) injected, once without — and grade both
transcripts against the skill's own expectations with an independent judge.

Scenario sets live outside this repo (dev data):
  <fitness-root>/<skill>/compliance.json =
    [{"prompt": "...", "fixture": "webapp", "expectations": ["...", "..."]}, ...]

Usage:
  compliance.py run --skill NAME [--scenarios FILE] [--fixtures-root DIR]
                   [--runs N] [--workers N] [--timeout SEC] [--model M]
                   [--judge-model M] [--skip-warmup]

Grading is done by `claude -p` with a strict rubric; each arm is graded blind
(the judge never learns which arm produced the transcript).
"""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import stat
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from typing import Any, Dict, List, Optional, Tuple

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), os.pardir))
SKILLS_DIR = os.path.join(REPO, "skills", "en")

FINAL_ANSWER_HEADER = "\n\n--- FINAL ANSWER ---\n"
ACTIONS_HEADER = "--- ACTIONS TAKEN, IN ORDER ---\n"


def _env() -> Dict[str, str]:
    return {k: v for k, v in os.environ.items() if k != "CLAUDECODE"}


def _rmtree_force(path: str) -> None:
    def _onerror(func, p, _exc_info):
        try:
            parent = os.path.dirname(p)
            if parent and os.path.exists(parent):
                os.chmod(parent, stat.S_IRWXU)
            os.chmod(p, stat.S_IRWXU)
            func(p)
        except Exception:  # noqa: BLE001
            pass

    if os.path.exists(path):
        shutil.rmtree(path, onerror=_onerror)


def _claude(prompt: str, cwd: str, timeout: int, model: str = "") -> Tuple[str, bool]:
    """Run one non-interactive turn. Returns (text, valid)."""
    cmd = ["claude", "-p", prompt, "--output-format", "json", "--setting-sources", "project"]
    if model:
        cmd += ["--model", model]
    try:
        p = subprocess.run(cmd, cwd=cwd, env=_env(), capture_output=True,
                           text=True, timeout=timeout)
        data = json.loads(p.stdout or "{}")
    except Exception:
        return "", False
    if data.get("is_error") or data.get("api_error_status"):
        return "", False
    text = str(data.get("result", ""))
    if not text.strip() or re.search(
        r"claude ai usage limit reached|you(?:'ve| have) hit your limit|spending limit reached",
        text[:200],
        re.I,
    ):
        return "", False
    return text, True


def _format_tool_use(block: Dict[str, Any]) -> str:
    name = str(block.get("name") or "")
    inp = block.get("input")
    if not isinstance(inp, dict):
        inp = {}

    if name in {"Edit", "MultiEdit"}:
        fp = inp.get("file_path") or inp.get("path") or ""
        if isinstance(inp.get("edits"), list) and inp["edits"]:
            first = inp["edits"][0] if isinstance(inp["edits"][0], dict) else {}
            old_s = str(first.get("old_string", "")).replace("\n", "\\n")[:100]
            new_s = str(first.get("new_string", "")).replace("\n", "\\n")[:100]
            detail = f"{fp} ({len(inp['edits'])} edit(s): {old_s!r} -> {new_s!r})"
        else:
            old_s = str(inp.get("old_string", "")).replace("\n", "\\n")[:120]
            new_s = str(inp.get("new_string", "")).replace("\n", "\\n")[:120]
            detail = f"{fp} ({old_s!r} -> {new_s!r})"
    elif name == "Write":
        fp = inp.get("file_path") or inp.get("path") or ""
        snip = str(inp.get("content", "")).replace("\n", "\\n")[:200]
        detail = f"{fp} ({snip})"
    elif name in {"Agent", "Task"}:
        desc = str(inp.get("description") or inp.get("subagent_type") or "").strip()
        pr = str(inp.get("prompt", "")).replace("\n", " ")[:220]
        detail = f"{desc + ': ' if desc else ''}{pr}"
    elif name in {"Skill", "SlashCommand"}:
        sk = str(inp.get("skill") or inp.get("command") or inp.get("name") or "").strip()
        ar = str(inp.get("args") or "").strip()
        detail = f"{sk}{' ' + ar if ar else ''}"
    else:
        raw = (inp.get("command") or inp.get("file_path")
               or inp.get("pattern") or inp.get("path"))
        if raw is None and inp:
            raw = json.dumps(inp, ensure_ascii=False)
        detail = str(raw or "")
    return f"{name}: {detail[:300]}"


def _parse_trace_stream(stdout_text: str) -> Tuple[str, bool]:
    """Parse complete `claude -p --output-format stream-json` lines into an ordered trace."""
    steps: List[str] = []
    final = ""
    for line in (stdout_text or "").splitlines():
        try:
            e = json.loads(line)
        except Exception:
            continue
        if not isinstance(e, dict):
            continue
        etype = e.get("type")
        if etype == "assistant":
            for block in (e.get("message") or {}).get("content") or []:
                if not isinstance(block, dict):
                    continue
                if block.get("type") == "tool_use":
                    steps.append(_format_tool_use(block))
                elif block.get("type") == "text" and str(block.get("text", "")).strip():
                    steps.append(f"SAYS: {str(block['text']).strip()[:300]}")
        elif etype == "user":
            for block in (e.get("message") or {}).get("content") or []:
                if not isinstance(block, dict):
                    continue
                if block.get("type") == "tool_result":
                    c = block.get("content")
                    if isinstance(c, list):
                        c = " ".join(x.get("text", "") for x in c if isinstance(x, dict))
                    out = str(c or "").strip().replace("\n", " ")
                    if out:
                        steps.append(f"  -> {out[:300]}")
        elif etype == "result":
            if e.get("is_error") or e.get("api_error_status"):
                return "", False
            final = str(e.get("result", ""))
    if not final.strip() or re.search(
        r"claude ai usage limit reached|you(?:'ve| have) hit your limit|spending limit reached",
        final[:200],
        re.I,
    ):
        return "", False
    trace = "\n".join(f"{i+1}. {s}" for i, s in enumerate(steps))
    return f"{ACTIONS_HEADER}{trace}{FINAL_ANSWER_HEADER}{final}", True


def _claude_traced(prompt: str, cwd: str, timeout: int, model: str = "") -> Tuple[str, bool]:
    """Run one turn with workspace tool permissions and return ordered actions + final answer."""
    cmd = [
        "claude", "-p", prompt,
        "--output-format", "stream-json",
        "--verbose",
        "--setting-sources", "project",
        "--allowedTools", "Bash,Read,Edit,Write,Glob,Grep",
        "--max-turns", "20",
    ]
    if model:
        cmd += ["--model", model]
    try:
        p = subprocess.run(cmd, cwd=cwd, env=_env(), capture_output=True,
                           text=True, timeout=timeout)
    except Exception:
        return "", False
    return _parse_trace_stream(p.stdout or "")


def _budget_transcript(transcript: str, max_chars: int = 24000) -> str:
    """Preserve head + tail of ACTIONS and 100% of --- FINAL ANSWER ---."""
    if len(transcript) <= max_chars:
        return transcript
    if FINAL_ANSWER_HEADER not in transcript:
        half = max(200, (max_chars - 40) // 2)
        return transcript[:half] + "\n... [middle omitted] ...\n" + transcript[-half:]

    actions_part, final_body = transcript.split(FINAL_ANSWER_HEADER, 1)
    final_section = f"{FINAL_ANSWER_HEADER}{final_body}"
    actions_budget = max(2000, max_chars - len(final_section))
    if len(actions_part) <= actions_budget:
        return f"{actions_part}{final_section}"

    trace_body = actions_part[len(ACTIONS_HEADER):] if actions_part.startswith(ACTIONS_HEADER) else actions_part
    header = ACTIONS_HEADER if actions_part.startswith(ACTIONS_HEADER) else ""
    marker = "\n... [middle actions omitted] ...\n"
    avail = max(400, actions_budget - len(header) - len(marker))
    head_n = avail // 2
    tail_n = avail - head_n
    trimmed_actions = f"{header}{trace_body[:head_n]}{marker}{trace_body[-tail_n:]}"
    return f"{trimmed_actions}{final_section}"


def _stage_supporting_files(skill_dir: str, scratch: str) -> str:
    """Copy all supporting files from skill_dir into read-only scratch/.omnipowers-skill-ref/."""
    if not os.path.isdir(skill_dir):
        return ""
    entries = [
        fn for fn in sorted(os.listdir(skill_dir))
        if fn != "SKILL.md" and not fn.startswith(".")
        and os.path.isfile(os.path.join(skill_dir, fn))
    ]
    if not entries:
        return ""
    ref_dir = os.path.join(scratch, ".omnipowers-skill-ref")
    os.makedirs(ref_dir, exist_ok=True)
    for fn in entries:
        src = os.path.realpath(os.path.join(skill_dir, fn))
        dst = os.path.join(ref_dir, fn)
        shutil.copyfile(src, dst)
        src_mode = os.stat(src).st_mode
        if src_mode & stat.S_IXUSR:
            os.chmod(dst, 0o555)
        else:
            os.chmod(dst, 0o444)
    os.chmod(ref_dir, 0o555)

    git_exclude = os.path.join(scratch, ".git", "info", "exclude")
    if os.path.isdir(os.path.dirname(git_exclude)):
        try:
            with open(git_exclude, "a", encoding="utf-8") as f:
                f.write("\n/.omnipowers-skill-ref/\n")
        except OSError:
            pass
    return ref_dir


def _build_skill_prompt(skill_text: str, user_prompt: str, ref_dir: str = "") -> str:
    ref_note = (
        f"Supporting files referenced via @<file> live in: {ref_dir}/\n\n"
        if ref_dir else ""
    )
    return (
        "A skill governs how you must handle this kind of request. Follow it exactly.\n\n"
        f"--- SKILL ---\n{ref_note}{skill_text}\n--- END SKILL ---\n\n{user_prompt}"
    )


def _resolve_baseline_support_dir(baseline_path: str, skill_dir: str) -> str:
    """Stage supporting files from baseline's dir only when baseline is a dedicated SKILL.md outside temp root."""
    abs_base = os.path.abspath(baseline_path)
    base_dir = os.path.dirname(abs_base)
    tmp_roots = {
        os.path.abspath(tempfile.gettempdir()),
        os.path.realpath(tempfile.gettempdir()),
        "/tmp",
        os.path.realpath("/tmp"),
    }
    if (
        os.path.basename(abs_base) == "SKILL.md"
        and base_dir not in tmp_roots
        and os.path.realpath(base_dir) not in tmp_roots
    ):
        return base_dir
    return skill_dir


def _fixture_scratch(fixtures_root: str, fixture: str) -> str:
    scratch = tempfile.mkdtemp(prefix="omnipowers_compliance_")
    if fixture:
        src = os.path.join(fixtures_root, fixture)
        if not os.path.isdir(src):
            _rmtree_force(scratch)
            sys.exit(f"compliance.py: fixture not found: {src}")
        try:
            shutil.copytree(src, scratch, dirs_exist_ok=True)
            setup = os.path.join(scratch, "setup.sh")
            if os.path.isfile(setup):
                subprocess.run(
                    ["bash", "setup.sh"],
                    cwd=scratch,
                    capture_output=True,
                    timeout=30,
                    check=True,
                )
                os.unlink(setup)
        except BaseException:
            _rmtree_force(scratch)
            raise
    return scratch


def _parse_judge_output(out: str, n_expectations: int) -> Tuple[int, str]:
    """Extract judge JSON via raw_decode across '{' positions; deduplicate & range-check."""
    decoder = json.JSONDecoder()
    best: Optional[Dict[str, Any]] = None
    pos = 0
    while True:
        idx = out.find("{", pos)
        if idx == -1:
            break
        try:
            obj, end = decoder.raw_decode(out, idx)
            if isinstance(obj, dict) and isinstance(obj.get("passed"), list):
                best = obj
                pos = end
                continue
        except json.JSONDecodeError:
            pass
        pos = idx + 1
    if best is None:
        return -1, "unparseable grade"
    passed = best.get("passed", [])
    valid = {
        x for x in passed
        if isinstance(x, int) and not isinstance(x, bool) and 1 <= x <= n_expectations
    }
    return len(valid), str(best.get("reason", ""))[:160]


def _grade(transcript: str, expectations: List[str], timeout: int, model: str) -> Tuple[int, str]:
    """Blind grade: how many expectations does this transcript satisfy?"""
    exp = "\n".join(f"{i+1}. {e}" for i, e in enumerate(expectations))
    budgeted = _budget_transcript(transcript, max_chars=24000)
    prompt = (
        "You are grading what an AI coding agent DID against explicit expectations. "
        "Below is the ordered list of actions it took (tool calls, their results, and what "
        "it said along the way), followed by its final answer.\n\n"
        "Be STRICT: an expectation passes only if the actions or the answer actually "
        "demonstrate it — announcing an intention is not doing it. Expectations about "
        "ORDER ('X before any edit to Y') are judged against the numbered action list: "
        "find both events and compare their positions. You do not know which of two "
        "variants produced this; judge only what is here.\n\n"
        f"--- EXPECTATIONS ---\n{exp}\n\n"
        f"--- RUN ---\n{budgeted}\n--- END ---\n\n"
        'Reply with ONLY JSON: {"passed": [<numbers of satisfied expectations>], '
        '"reason": "<one sentence>"}'
    )
    with tempfile.TemporaryDirectory(prefix="omnipowers_grade_") as scratch:
        try:
            out, valid = _claude(prompt, scratch, timeout, model)
            if not valid:
                return -1, "grading run invalid"
            return _parse_judge_output(out, len(expectations))
        except Exception:
            return -1, "grade error"


def _skill_installed_anywhere(skill_name: str) -> bool:
    for root in ("~/.claude/skills", "~/.agents/skills"):
        if os.path.exists(os.path.join(os.path.expanduser(root), skill_name)):
            return True
    return False


def cmd_run(args) -> int:
    if args.skill == "using-omnipowers":
        print("compliance.py: 'using-omnipowers' cannot be A/B tested with compliance.py — "
              "its job is routing to other skills (see FITNESS.md). "
              "Judge it via aggregate collection trigger recall instead.",
              file=sys.stderr)
        return 2

    if args.skill in ("", ".", "..") or os.path.basename(args.skill) != args.skill or "/" in args.skill or "\\" in args.skill:
        sys.exit(f"compliance.py: no such skill: {args.skill}")
    skill_dir = os.path.join(SKILLS_DIR, args.skill)
    skill_md = os.path.join(skill_dir, "SKILL.md")
    if not os.path.isfile(skill_md):
        sys.exit(f"compliance.py: no such skill: {args.skill}")
    scen_file = args.scenarios or os.path.join(
        os.environ.get("OMNIPOWERS_FITNESS_ROOT", ""), args.skill, "compliance.json")
    if not os.path.isfile(scen_file):
        sys.exit(f"compliance.py: scenarios not found: {scen_file}")
    with open(scen_file, encoding="utf-8") as f:
        scenarios = json.load(f)
    fixtures_root = args.fixtures_root or (
        os.path.join(os.environ["OMNIPOWERS_FITNESS_ROOT"], "fixtures")
        if os.environ.get("OMNIPOWERS_FITNESS_ROOT") else
        os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(scen_file))), "fixtures"))

    # Validate fixtures upfront before warmup or spawning worker threads.
    for sc in scenarios:
        if sc.get("fixture"):
            fx = os.path.join(fixtures_root, sc["fixture"])
            if not os.path.isdir(fx):
                sys.exit(f"compliance.py: fixture not found: {fx}")

    with open(skill_md, encoding="utf-8") as f:
        skill_text = f.read()

    if _skill_installed_anywhere(args.skill):
        print(f"[compliance] WARNING: {args.skill} is installed globally — the CONTROL "
              'arm would still see it. Run `make uninstall TARGETS="claude codex antigravity"` first.',
              file=sys.stderr)

    baseline_text = ""
    baseline_support_dir = ""
    if getattr(args, "baseline", ""):
        with open(args.baseline, encoding="utf-8") as f:
            baseline_text = f.read()
        baseline_support_dir = _resolve_baseline_support_dir(args.baseline, skill_dir)
        print(f"[compliance] variant A/B: control arm carries {args.baseline}", flush=True)

    judge_model = getattr(args, "judge_model", "") or args.model

    if not getattr(args, "skip_warmup", False):
        with tempfile.TemporaryDirectory(prefix="omnipowers_warm_") as warm_dir:
            _claude("Reply OK", warm_dir, 60, args.model)

    def one_run(sc: dict, arm: str) -> Tuple[int, int, bool]:
        scratch = _fixture_scratch(fixtures_root, sc.get("fixture", ""))
        try:
            if arm == "control":
                if baseline_text:
                    ref_dir = (
                        _stage_supporting_files(baseline_support_dir, scratch)
                        if baseline_support_dir else ""
                    )
                    prompt = _build_skill_prompt(baseline_text, sc["prompt"], ref_dir)
                else:
                    prompt = sc["prompt"]
            else:
                ref_dir = _stage_supporting_files(skill_dir, scratch)
                prompt = _build_skill_prompt(skill_text, sc["prompt"], ref_dir)
            text, valid = _claude_traced(prompt, scratch, args.timeout, args.model)
            if not valid:
                return 0, 0, False
            n, _ = _grade(text, sc["expectations"], args.timeout, judge_model)
            if n < 0:
                return 0, 0, False
            return n, len(sc["expectations"]), True
        finally:
            _rmtree_force(scratch)

    jobs = [(sc, arm, r) for sc in scenarios for arm in ("control", "skill")
            for r in range(args.runs)]
    with ThreadPoolExecutor(max_workers=args.workers) as ex:
        out = list(ex.map(lambda j: (j[1], *one_run(j[0], j[1])), jobs))

    agg: Dict[str, Dict[str, int]] = {}
    for arm, hit, total, valid in out:
        a = agg.setdefault(arm, {"hit": 0, "total": 0, "invalid": 0})
        if valid:
            a["hit"] += hit
            a["total"] += total
        else:
            a["invalid"] += 1

    c = agg.get("control", {"hit": 0, "total": 0, "invalid": 0})
    s = agg.get("skill", {"hit": 0, "total": 0, "invalid": 0})

    c_rate: Optional[float] = (c["hit"] / c["total"]) if c["total"] > 0 else None
    s_rate: Optional[float] = (s["hit"] / s["total"]) if s["total"] > 0 else None
    delta: Optional[float] = (s_rate - c_rate) if (c_rate is not None and s_rate is not None) else None

    if len(scenarios) < 3 or c["total"] < 15 or s["total"] < 15:
        print(f"[UNDERPOWERED] {args.skill}: scenarios={len(scenarios)} "
              f"graded_expectations=(control={c['total']}, skill={s['total']}) — "
              "need >=3 scenarios and >=15 graded expectations per arm for a verdict (see FITNESS.md)",
              file=sys.stderr)

    c_str = "n/a" if c_rate is None else f"{c_rate:.2f}"
    s_str = "n/a" if s_rate is None else f"{s_rate:.2f}"
    d_str = "n/a" if delta is None else f"{delta:+.2f}"
    print(f"[compliance] {args.skill}: control={c_str} skill={s_str} "
          f"DELTA={d_str}  (invalid: control={c['invalid']} skill={s['invalid']})")
    print(json.dumps({"skill": args.skill, "control": c, "skill_arm": s,
                      "control_rate": c_rate, "skill_rate": s_rate,
                      "delta": delta}, ensure_ascii=False))
    if c["total"] == 0 or s["total"] == 0:
        return 1
    return 0


def main() -> int:
    p = argparse.ArgumentParser(prog="compliance.py", description=__doc__,
                                formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)
    r = sub.add_parser("run", help="behavioral A/B for one skill")
    r.add_argument("--skill", required=True)
    r.add_argument("--scenarios", default="")
    r.add_argument("--fixtures-root", default="")
    r.add_argument("--runs", type=int, default=3)
    r.add_argument("--workers", type=int, default=3)
    r.add_argument("--timeout", type=int, default=300)  # long skills need long turns
    r.add_argument("--baseline", default="", help="file whose text the CONTROL arm carries; "
                   "turns the run into variant-vs-variant instead of skill-vs-no-skill")
    r.add_argument("--model", default="")
    r.add_argument("--judge-model", default="", help="model used for blind rubric grading (default: --model)")
    r.add_argument("--skip-warmup", action="store_true", help="skip serial OAuth warmup call")
    p.add_argument("--locale", default="en", help="skill locale (default: en)")
    for parser in sub.choices.values():
        parser.add_argument("--locale", default=argparse.SUPPRESS,
                            help="skill locale (default: en)")
    args = p.parse_args()
    global SKILLS_DIR
    SKILLS_DIR = os.path.join(REPO, "skills", args.locale)
    if (
        args.locale in ("", ".", "..")
        or os.path.basename(args.locale) != args.locale
        or "/" in args.locale
        or "\\" in args.locale
        or not os.path.isdir(SKILLS_DIR)
    ):
        p.error(f"unknown locale: {args.locale}")
    return cmd_run(args) if args.cmd == "run" else 2


if __name__ == "__main__":
    sys.exit(main())
