#!/usr/bin/env python3
"""fitness.py — skill fitness review tooling for omnipowers.

Commands:
  triggers --skill NAME --eval-set FILE [--runs N] [--model M]
      Trigger fitness for one skill: plants all collection descriptions as
      competitive synthetic commands in a clean-room scratch/fixture directory,
      runs headless `claude -p`, and summarizes trigger precision/recall.
  validate
      Structural validation of every skill via `quick_validate.py` from the
      external Anthropic skill-creator harness (SKILLCREATOR_HOME, default
      ~/Sources/harness/anthropic-skills).
  round
      Full fitness review: preflight CLI, ensure global skills are uninstalled,
      run trigger evals, then run behavioral A/B compliance evals.

Eval sets are maintained OUTSIDE this repo (they are dev data, not product);
pass their path explicitly or set OMNIPOWERS_FITNESS_ROOT.
See FITNESS.md for the full review pipeline and decision rules.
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
import threading
import uuid
from typing import Any, Dict, Iterable, List, Optional

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), os.pardir))
SKILLS_DIR = os.path.join(REPO, "skills", "en")


def harness_dir() -> str:
    home = os.environ.get("SKILLCREATOR_HOME") or os.path.expanduser(
        "~/Sources/harness/anthropic-skills"
    )
    sc = os.path.join(home, "skills", "skill-creator")
    if not os.path.isfile(os.path.join(sc, "scripts", "quick_validate.py")):
        sys.exit(
            f"fitness.py: quick_validate.py not found under {home} — clone "
            "https://github.com/anthropics/skills and/or set SKILLCREATOR_HOME"
        )
    return sc


def _parse_frontmatter_text(text: str) -> Dict[str, str]:
    """Pure-stdlib YAML frontmatter reader supporting quotes, escapes, and block scalars."""
    norm = text.replace("\r\n", "\n")
    if not norm.startswith("---\n"):
        return {}
    end = norm.find("\n---\n", 4)
    if end == -1:
        if norm.endswith("\n---"):
            end = len(norm) - 4
        else:
            return {}
    lines = norm[4:end].split("\n")
    out: Dict[str, str] = {}
    i = 0
    while i < len(lines):
        line = lines[i]
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            i += 1
            continue
        m = re.match(r"^([A-Za-z_][\w-]*):[ \t]*(.*)$", line)
        if not m:
            i += 1
            continue
        key, rest = m.group(1), m.group(2)
        i += 1
        rstrip = rest.strip()

        # Block scalar: |, |-, |+, >, >-, >+
        bm = re.match(r"^([|>])([+-]?|\d+[+-]?|[+-]\d+)?(?:\s+#.*)?$", rstrip)
        if bm:
            style = bm.group(1)
            chomp_spec = bm.group(2) or ""
            chomp = "-" if "-" in chomp_spec else ("+" if "+" in chomp_spec else "clip")
            block_lines: List[str] = []
            indent: Optional[int] = None
            while i < len(lines):
                bl = lines[i]
                if bl.strip() == "":
                    block_lines.append("")
                    i += 1
                    continue
                lead = len(bl) - len(bl.lstrip(" "))
                if lead == 0:
                    break
                if indent is None:
                    indent = lead
                if lead < indent:
                    break
                block_lines.append(bl[indent:])
                i += 1
            if style == "|":
                val = "\n".join(block_lines)
            else:
                paragraphs: List[str] = []
                cur_para: List[str] = []
                for bl in block_lines:
                    if bl == "":
                        if cur_para:
                            paragraphs.append(" ".join(cur_para))
                            cur_para = []
                        paragraphs.append("")
                    else:
                        cur_para.append(bl.strip())
                if cur_para:
                    paragraphs.append(" ".join(cur_para))
                # Fold blank-line separators into paragraph breaks
                rebuilt: List[str] = []
                idx_p = 0
                while idx_p < len(paragraphs):
                    if paragraphs[idx_p] == "":
                        rebuilt.append("")
                    else:
                        rebuilt.append(paragraphs[idx_p])
                    idx_p += 1
                val = "\n".join(rebuilt)
                val = re.sub(r"([^\n])\n\n([^\n])", r"\1\n\2", val)
            if chomp == "-":
                val = val.rstrip("\n")
            elif chomp == "clip":
                val = (val.rstrip("\n") + "\n") if val.strip() else ""
            out[key] = val.strip() if chomp == "-" else val.rstrip("\n")
            continue

        # Double-quoted scalar (possibly spanning lines)
        if rstrip.startswith('"'):
            acc = rstrip[1:]
            buf: List[str] = []
            closed = False
            while True:
                j = 0
                while j < len(acc):
                    ch = acc[j]
                    if ch == "\\" and j + 1 < len(acc):
                        nxt = acc[j + 1]
                        esc_map = {'"': '"', "\\": "\\", "n": "\n", "t": "\t", "r": "\r"}
                        buf.append(esc_map.get(nxt, nxt))
                        j += 2
                        continue
                    if ch == '"':
                        closed = True
                        break
                    buf.append(ch)
                    j += 1
                if closed or i >= len(lines):
                    break
                buf.append(" ")
                acc = lines[i].strip()
                i += 1
            out[key] = "".join(buf)
            continue

        # Single-quoted scalar (possibly spanning lines; '' -> ')
        if rstrip.startswith("'"):
            acc = rstrip[1:]
            buf = []
            closed = False
            while True:
                j = 0
                while j < len(acc):
                    if acc[j] == "'":
                        if j + 1 < len(acc) and acc[j + 1] == "'":
                            buf.append("'")
                            j += 2
                            continue
                        closed = True
                        break
                    buf.append(acc[j])
                    j += 1
                if closed or i >= len(lines):
                    break
                buf.append(" ")
                acc = lines[i].strip()
                i += 1
            out[key] = "".join(buf)
            continue

        # Plain unquoted scalar (with optional indented continuation lines)
        parts = [re.sub(r"\s+#.*$", "", rstrip)]
        while i < len(lines):
            nl = lines[i]
            if not nl.strip() or not nl.startswith((" ", "\t")):
                break
            if re.match(r"^[A-Za-z_][\w-]*:[ \t]", nl.strip()):
                break
            parts.append(re.sub(r"\s+#.*$", "", nl.strip()))
            i += 1
        out[key] = " ".join(p for p in parts if p).strip()
    return out


def _read_frontmatter(path: str) -> Dict[str, str]:
    with open(path, encoding="utf-8") as f:
        text = f.read()
    parsed = _parse_frontmatter_text(text)
    if parsed:
        return parsed
    norm = text.replace("\r\n", "\n")
    if norm.startswith("---\n"):
        end = norm.find("\n---\n", 4)
        if end != -1:
            try:
                import yaml  # type: ignore[import-untyped]
                data = yaml.safe_load(norm[4:end])
                if isinstance(data, dict):
                    return {str(k): str(v if v is not None else "").strip() for k, v in data.items()}
            except Exception:  # noqa: BLE001
                pass
    return {}


def _event_triggers_skill(event: Dict[str, Any], accept_names: Iterable[str]) -> bool:
    """Return True ONLY when an assistant tool_use invokes an accepted synthetic command."""
    if not isinstance(event, dict) or event.get("type") != "assistant":
        return False
    accept_set = set(accept_names)
    if not accept_set:
        return False
    msg = event.get("message")
    if not isinstance(msg, dict):
        return False
    content = msg.get("content")
    if not isinstance(content, list):
        return False
    for block in content:
        if not isinstance(block, dict) or block.get("type") != "tool_use":
            continue
        bname = block.get("name") or ""
        inp = block.get("input")
        if not isinstance(inp, dict):
            inp = {}
        if bname in {"Skill", "SlashCommand"}:
            for key in ("skill", "command", "name"):
                raw = inp.get(key)
                if not isinstance(raw, str) or not raw.strip():
                    continue
                tok = raw.strip().split()[0].lstrip("/")
                if ":" in tok:
                    tok = tok.split(":")[-1]
                if tok.endswith(".md"):
                    tok = tok[:-3]
                if tok in accept_set:
                    return True
        elif bname == "Read":
            fp = inp.get("file_path") or inp.get("path") or ""
            if isinstance(fp, str) and fp.strip():
                norm_fp = os.path.normpath(fp.strip()).replace("\\", "/")
                for target in accept_set:
                    rel = f".claude/commands/{target}.md"
                    if norm_fp == rel or norm_fp.endswith("/" + rel):
                        return True
    return False


def _compute_trigger_metrics(rows: List[Dict[str, Any]]) -> Dict[str, Any]:
    rows_v = [r for r in rows if r.get("pass") is not None]
    tp = sum(1 for r in rows_v if r["should_trigger"] and r["triggered"])
    fp = sum(1 for r in rows_v if not r["should_trigger"] and r["triggered"])
    fn = sum(1 for r in rows_v if r["should_trigger"] and not r["triggered"])
    precision: Optional[float] = (tp / (tp + fp)) if (tp + fp) > 0 else None
    recall: Optional[float] = (tp / (tp + fn)) if (tp + fn) > 0 else None
    return {
        "valid_count": len(rows_v),
        "tp": tp,
        "fp": fp,
        "fn": fn,
        "precision": precision,
        "recall": recall,
    }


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


def _run_one_trigger(query: str, description: str, skill_name: str, timeout: int, model: str,
                     fixture_dir: str = "", accept: list | None = None) -> Optional[bool]:
    """One clean-room trigger run: does the DESCRIPTION get the model to invoke
    the synthetic command for this query?
    """
    import time as _t
    salt = uuid.uuid4().hex[:8]
    accept_names = [f"{s}-skill-{salt}" for s in (accept or [skill_name])]
    scratch = tempfile.mkdtemp(prefix="omnipowers_fitness_")
    try:
        if fixture_dir:
            shutil.copytree(fixture_dir, scratch, dirs_exist_ok=True)
            setup = os.path.join(scratch, "setup.sh")
            if os.path.isfile(setup):
                try:
                    subprocess.run(["bash", "setup.sh"], cwd=scratch,
                                   capture_output=True, timeout=30, check=True)
                except (subprocess.SubprocessError, OSError):
                    return None
                os.unlink(setup)
        cdir = os.path.join(scratch, ".claude", "commands")
        os.makedirs(cdir, exist_ok=True)
        for other in sorted(os.listdir(SKILLS_DIR)):
            sk_md = os.path.join(SKILLS_DIR, other, "SKILL.md")
            if not os.path.isfile(sk_md):
                continue
            d = _read_frontmatter(sk_md).get("description", "").strip()
            if other == skill_name:
                d = description
            name = f"{other}-skill-{salt}"
            indented = "\n  ".join(d.split("\n"))
            with open(os.path.join(cdir, f"{name}.md"), "w", encoding="utf-8") as f:
                f.write(f"---\ndescription: |\n  {indented}\n---\n\n# {other}\n\n"
                        f"This skill handles: {d}\n")
        cmd = [
            "claude", "-p", query,
            "--output-format", "stream-json",
            "--verbose",
            "--setting-sources", "project",
            "--max-turns", "6",
        ]
        if model:
            cmd += ["--model", model]
        env = {k: v for k, v in os.environ.items() if k != "CLAUDECODE"}
        try:
            proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                                    cwd=scratch, env=env, text=True)
        except OSError:
            return None
        deadline = _t.time() + timeout
        saw_assistant = False
        timed_out = False

        def _on_timeout() -> None:
            nonlocal timed_out
            timed_out = True
            try:
                proc.kill()
            except OSError:
                pass

        timer = threading.Timer(timeout, _on_timeout)
        timer.daemon = True
        timer.start()
        try:
            assert proc.stdout is not None
            for line in proc.stdout:
                if timed_out or _t.time() > deadline:
                    return None
                line = line.strip()
                if not line:
                    continue
                try:
                    e = json.loads(line)
                except Exception:
                    continue
                if not isinstance(e, dict):
                    continue
                etype = e.get("type")
                if etype == "assistant":
                    saw_assistant = True
                    if _event_triggers_skill(e, accept_names):
                        return True
                elif etype == "result":
                    res_text = str(e.get("result", ""))
                    if e.get("is_error") or e.get("api_error_status") or \
                       re.search(r"claude ai usage limit reached|you(?:'ve| have) hit your limit|spending limit reached", res_text[:200], re.I):
                        return None
            if timed_out or _t.time() > deadline:
                return None
            return False if saw_assistant else None
        except Exception:
            return None
        finally:
            timer.cancel()
            try:
                proc.kill()
            except OSError:
                pass
            proc.wait()
    finally:
        _rmtree_force(scratch)


def _skill_installed_anywhere(skill_name: str) -> bool:
    for root in ("~/.claude/skills", "~/.agents/skills"):
        if os.path.exists(os.path.join(os.path.expanduser(root), skill_name)):
            return True
    return False


def cmd_triggers(args) -> int:
    from concurrent.futures import ThreadPoolExecutor
    if args.skill in ("", ".", "..") or os.path.basename(args.skill) != args.skill or "/" in args.skill or "\\" in args.skill:
        sys.exit(f"fitness.py: no such skill: {args.skill}")
    skill_path = os.path.join(SKILLS_DIR, args.skill)
    skill_md_path = os.path.join(skill_path, "SKILL.md")
    if not os.path.isfile(skill_md_path):
        sys.exit(f"fitness.py: no such skill: {args.skill}")
    eval_set = args.eval_set or os.path.join(
        os.environ.get("OMNIPOWERS_FITNESS_ROOT", ""), args.skill, "triggers.json"
    )
    if not os.path.isfile(eval_set):
        sys.exit(f"fitness.py: eval set not found: {eval_set}")
    if _skill_installed_anywhere(args.skill):
        print(f"[fitness] WARNING: {args.skill} is installed globally — it will "
              'shadow the synthetic command. Run `make uninstall TARGETS="claude codex antigravity"` first.',
              file=sys.stderr)

    desc = _read_frontmatter(skill_md_path).get("description", "").strip()
    if not desc:
        sys.exit("fitness.py: no description frontmatter found")

    with open(eval_set, encoding="utf-8") as f:
        cases = json.load(f)

    fixtures_root = args.fixtures_root or os.path.join(
        os.path.dirname(os.path.dirname(os.path.abspath(eval_set))), "fixtures"
    )

    # Validate all fixture paths upfront before warmup or spawning worker threads.
    case_fixtures: List[str] = []
    for c in cases:
        fx = ""
        if c.get("fixture"):
            fx = os.path.join(fixtures_root, c["fixture"])
            if not os.path.isdir(fx):
                sys.exit(f"fitness.py: fixture not found: {fx}")
        case_fixtures.append(fx)

    def eval_case(item):
        c, fx = item
        hits = valid = invalid = 0
        for _ in range(args.runs):
            r = _run_one_trigger(c["query"], desc, args.skill, args.timeout, args.model, fx,
                                 c.get("accept"))
            if r is None:
                r = _run_one_trigger(c["query"], desc, args.skill, args.timeout, args.model, fx,
                                     c.get("accept"))
            if r is None:
                invalid += 1
                continue
            valid += 1
            hits += 1 if r else 0
        if not valid:
            return {"query": c["query"], "should_trigger": c["should_trigger"],
                    "trigger_rate": None, "triggered": None, "pass": None,
                    "invalid_runs": invalid}
        rate = hits / valid
        triggered = rate >= 0.5
        return {"query": c["query"], "should_trigger": c["should_trigger"],
                "trigger_rate": rate, "triggered": triggered,
                "pass": triggered == c["should_trigger"], "invalid_runs": invalid}

    if not getattr(args, "skip_warmup", False):
        with tempfile.TemporaryDirectory(prefix="omnipowers_warm_") as warm_dir:
            warm_cmd = [
                "claude", "-p", "Reply OK", "--output-format", "json", "--setting-sources", "project",
            ]
            if getattr(args, "model", ""):
                warm_cmd += ["--model", args.model]
            try:
                subprocess.run(
                    warm_cmd,
                    cwd=warm_dir, capture_output=True, timeout=90,
                    env={k: v for k, v in os.environ.items() if k != "CLAUDECODE"},
                )
            except (FileNotFoundError, subprocess.TimeoutExpired):
                pass

    with ThreadPoolExecutor(max_workers=args.workers) as ex:
        rows = list(ex.map(eval_case, zip(cases, case_fixtures)))

    for r in rows:
        mark = "PASS" if r["pass"] else ("FAIL" if r["pass"] is False else "INVALID")
        rate = "n/a " if r["trigger_rate"] is None else f"{r['trigger_rate']:.2f}"
        inv = f" invalid={r['invalid_runs']}" if r.get("invalid_runs") else ""
        print(f"  [{mark}] rate={rate} expected={r['should_trigger']}{inv}: {r['query']}")
    n_invalid = sum(1 for r in rows if r["pass"] is None)
    if n_invalid:
        print(f"\n[fitness] {args.skill}: {n_invalid} query(ies) INVALID (errored runs) — "
              f"metrics below exclude them; rerun after checking CLI auth", file=sys.stderr)

    metrics = _compute_trigger_metrics(rows)
    p, rc = metrics["precision"], metrics["recall"]
    tp, fp, fn = metrics["tp"], metrics["fp"], metrics["fn"]
    p_str = "n/a" if p is None else f"{p:.2f}"
    rc_str = "n/a" if rc is None else f"{rc:.2f}"
    print(f"\n[fitness] {args.skill}: trigger precision={p_str} recall={rc_str} (tp={tp} fp={fp} fn={fn})")
    print(json.dumps({
        "skill": args.skill,
        "precision": p,
        "recall": rc,
        "tp": tp,
        "fp": fp,
        "fn": fn,
        "results": rows,
    }, ensure_ascii=False))
    return 1 if metrics["valid_count"] == 0 else 0


def cmd_validate(args) -> int:
    sc = harness_dir()
    env = dict(os.environ, PYTHONPATH=sc + os.pathsep + os.environ.get("PYTHONPATH", ""))
    rc = 0
    for name in sorted(os.listdir(SKILLS_DIR)):
        sk = os.path.join(SKILLS_DIR, name)
        if not os.path.isfile(os.path.join(sk, "SKILL.md")):
            continue
        proc = subprocess.run(
            [sys.executable, os.path.join(sc, "scripts", "quick_validate.py"), sk],
            cwd=REPO, env=env, capture_output=True, text=True,
        )
        status = "ok" if proc.returncode == 0 else "FAIL"
        line = (proc.stdout or proc.stderr).strip().splitlines()
        detail = line[-1] if line else ""
        print(f"  {status:4} {name}  {detail if status == 'FAIL' else ''}")
        rc |= proc.returncode
    return rc


def preflight_cli(model: str = "") -> tuple[bool, str]:
    """One cheap `claude -p` call to prove the CLI can actually reach the API."""
    cmd = [
        "claude", "-p", "reply with the single word ok",
        "--output-format", "stream-json", "--verbose",
        "--setting-sources", "project", "--max-turns", "2",
    ]
    if model:
        cmd += ["--model", model]
    env = {k: v for k, v in os.environ.items() if k != "CLAUDECODE"}
    with tempfile.TemporaryDirectory(prefix="omnipowers_preflight_") as scratch:
        try:
            proc = subprocess.run(cmd, cwd=scratch, env=env, capture_output=True,
                                  text=True, timeout=120)
        except FileNotFoundError:
            return False, "`claude` CLI not found on PATH"
        except subprocess.TimeoutExpired:
            return False, "`claude` CLI timed out on a trivial prompt"
    for line in (proc.stdout or "").splitlines():
        try:
            e = json.loads(line)
        except Exception:
            continue
        if not isinstance(e, dict):
            continue
        if e.get("type") == "result":
            res_text = str(e.get("result", ""))
            if e.get("is_error") or e.get("api_error_status"):
                return False, str(e.get("result") or e.get("api_error_status"))
            if not res_text.strip() or re.search(
                r"claude ai usage limit reached|you(?:'ve| have) hit your limit|spending limit reached",
                res_text[:200],
                re.I,
            ):
                return False, res_text.strip() or "empty result from the CLI"
            return True, "ok"
        if e.get("error") == "authentication_failed":
            return False, "authentication_failed — the CLI needs an interactive re-login"
    return False, "no result event from the CLI"


def _skills_installed() -> List[str]:
    if not os.path.isdir(SKILLS_DIR):
        return []
    ours = {
        d for d in os.listdir(SKILLS_DIR)
        if os.path.isfile(os.path.join(SKILLS_DIR, d, "SKILL.md"))
    }
    found: set[str] = set()
    for root in ("~/.claude/skills", "~/.agents/skills"):
        exp = os.path.expanduser(root)
        if os.path.isdir(exp):
            found |= (ours & set(os.listdir(exp)))
    return sorted(found)


def _skill_dir_md_bytes(skill_dir: str) -> int:
    total = 0
    for dp, _dirs, files in os.walk(skill_dir):
        for fn in files:
            if fn.endswith(".md"):
                try:
                    total += os.path.getsize(os.path.join(dp, fn))
                except OSError:
                    pass
    return total


# A long injected skill times out under worker contention and its runs are
# discarded from one arm only, which biases the delta. Run those serially.
LARGE_SKILL_BYTES = 12000


def cmd_round(args) -> int:
    """Run a whole fitness review: preflight, trigger evals, behavioral A/B."""
    if args.skills:
        skills = [s.strip() for s in args.skills.split(",") if s.strip()]
        if not skills:
            print("fitness.py: --skills produced an empty skill list", file=sys.stderr)
            return 2
        missing = [
            s for s in skills
            if os.path.basename(s) != s or not os.path.isfile(os.path.join(SKILLS_DIR, s, "SKILL.md"))
        ]
        if missing:
            print(f"fitness.py: unknown skill(s): {', '.join(missing)}", file=sys.stderr)
            return 2
    else:
        skills = sorted(d for d in os.listdir(SKILLS_DIR)
                        if os.path.isfile(os.path.join(SKILLS_DIR, d, "SKILL.md")))

    root = args.fitness_root or os.environ.get("OMNIPOWERS_FITNESS_ROOT", "")
    if not root or not os.path.isdir(root):
        sys.exit("fitness.py: pass --fitness-root or set OMNIPOWERS_FITNESS_ROOT")

    print("[round] preflight: checking the CLI can reach the API ...", flush=True)
    ok, detail = preflight_cli(args.model)
    if not ok:
        sys.exit(f"[round] ABORT — the `claude` CLI cannot run: {detail}\n"
                 f"        Every run would be scored INVALID. Re-authenticate "
                 f"(run `claude` once interactively and sign in), then retry.")
    print("[round] preflight ok", flush=True)

    installed = _skills_installed()
    if installed:
        sys.exit(f"[round] ABORT — these skills are installed globally: "
                 f"{', '.join(installed)}\n"
                 f"        Triggers: an installed copy shadows the synthetic command and "
                 f"zeroes the measurement.\n"
                 f"        A/B: the CONTROL arm can invoke the real skill, inflating the "
                 f"control rate and hiding the delta.\n"
                 f'        Run `make uninstall TARGETS="claude codex antigravity"` first, '
                 f"and `make dev` after the round.")

    rc = 0
    summary: list[str] = []
    for skill in skills:
        if args.phase in ("all", "triggers"):
            es = os.path.join(root, skill, "triggers.json")
            if os.path.isfile(es):
                print(f"\n──── triggers: {skill} ────", flush=True)
                targs = argparse.Namespace(skill=skill, eval_set=es, runs=args.runs,
                                           timeout=args.timeout, workers=args.workers,
                                           fixtures_root=os.path.join(root, "fixtures"),
                                           model=args.model, skip_warmup=True)
                rc |= cmd_triggers(targs)
            else:
                summary.append(f"  {skill}: no trigger eval set — not measured")
        if args.phase in ("all", "compliance"):
            if skill == "using-omnipowers":
                summary.append("  using-omnipowers: skipped compliance A/B (meta-routing skill; see FITNESS.md)")
                continue
            sc = os.path.join(root, skill, "compliance.json")
            if not os.path.isfile(sc):
                summary.append(f"  {skill}: no compliance scenarios — not measured")
                continue
            size = _skill_dir_md_bytes(os.path.join(SKILLS_DIR, skill))
            workers = 1 if size >= LARGE_SKILL_BYTES else args.workers
            print(f"\n──── compliance: {skill} "
                  f"({'serial — large skill' if workers == 1 else f'{workers} workers'}) ────",
                  flush=True)
            proc = subprocess.run(
                [sys.executable, os.path.join(REPO, "scripts", "compliance.py"), "run",
                 "--locale", args.locale, "--skill", skill, "--scenarios", sc,
                 "--fixtures-root", os.path.join(root, "fixtures"),
                 "--runs", str(args.runs), "--workers", str(workers),
                 "--timeout", str(args.compliance_timeout),
                 "--skip-warmup"]
                + (["--model", args.model] if args.model else []))
            rc |= proc.returncode

    if summary:
        print("\n[round] not measured:")
        for line in summary:
            print(line)
    return rc


def main() -> int:
    p = argparse.ArgumentParser(prog="fitness.py", description=__doc__,
                                formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)
    t = sub.add_parser("triggers", help="trigger precision/recall for one skill")
    t.add_argument("--skill", required=True)
    t.add_argument("--eval-set", default="")
    t.add_argument("--runs", type=int, default=3)
    t.add_argument("--timeout", type=int, default=90, help="seconds per run")
    t.add_argument("--workers", type=int, default=4)
    t.add_argument("--fixtures-root", default="", help="dir of fixture archetypes (default: <eval-set>/../../fixtures)")
    t.add_argument("--model", default="")
    t.add_argument("--skip-warmup", action="store_true")
    sub.add_parser("validate", help="structural validation of all skills")
    r = sub.add_parser("round", help="a whole fitness review: preflight + triggers + A/B")
    r.add_argument("--skills", default="", help="comma-separated; default every skill")
    r.add_argument("--phase", choices=["all", "triggers", "compliance"], default="all")
    r.add_argument("--fitness-root", default="", help="dir holding <skill>/{triggers,compliance}.json + fixtures/")
    r.add_argument("--runs", type=int, default=3)
    r.add_argument("--timeout", type=int, default=90, help="seconds per trigger run")
    r.add_argument("--compliance-timeout", type=int, default=300, help="seconds per A/B run")
    r.add_argument("--workers", type=int, default=4)
    r.add_argument("--model", default="")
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
    if args.cmd == "triggers":
        return cmd_triggers(args)
    if args.cmd == "validate":
        return cmd_validate(args)
    if args.cmd == "round":
        return cmd_round(args)
    return 2


if __name__ == "__main__":
    sys.exit(main())
