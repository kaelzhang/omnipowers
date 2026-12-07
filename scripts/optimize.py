#!/usr/bin/env python3
"""optimize.py — optimize omnipowers skills with SkillOpt-Sleep.

SkillOpt is an EXTERNAL dependency (not vendored). Point SKILLOPT_HOME at a local
clone of https://github.com/microsoft/SkillOpt (default: ~/Sources/harness/SkillOpt).

What it does, per skill: replay tasks under the skill, propose BOUNDED edits,
gate them on a held-out split, validate against omnipowers frontmatter + style
gates, and STAGE a proposal under <repo>/.skillopt-sleep/ (gitignored). It NEVER
edits a skill until you `adopt`.

Tasks come from one of two sources, per skill:
  * curated  — <eval-root>/<skill>/tasks.json exists  -> replay that reviewed set.
  * mined    — no eval set                            -> SkillOpt harvests your
               agent transcripts and mines tasks filtered to that skill
               (needs a real backend; mock only does heuristic mining).

Backend is REQUIRED and must be `claude` or `codex` (both call real models and
cost budget). `mock` is test-only and selectable ONLY via OMNIPOWERS_OPTIMIZE_MOCK=1.

Usage:
  optimize.py run    [--locale LOC] (--skill a,b,c | --all) --backend claude|codex
                     [--model M] [--dry] [--eval-root DIR]
                     [--source claude|codex|auto] [--lookback-hours N]
  optimize.py pool   [--locale LOC] --backend claude|codex [--out FILE]
  optimize.py status [--locale LOC] [--skill a,b,c]
  optimize.py adopt  [--locale LOC] --skill NAME [--force-adopt]
  optimize.py list   [--locale LOC]

Env:
  SKILLOPT_HOME              clone of microsoft/SkillOpt (default ~/Sources/harness/SkillOpt)
  OMNIPOWERS_EVAL_ROOT       where <skill>/tasks.json + config.json live (default <repo>/eval)
  OMNIPOWERS_OPTIMIZE_MOCK   =1 lets the test-only `mock` backend be used
"""
from __future__ import annotations

import argparse
import hashlib
import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys
from typing import Any, Dict, List, Optional, Tuple

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), os.pardir))
SKILLS_ROOT = os.path.join(REPO, "skills")
ARTIFACT_DIR = os.path.join(REPO, ".skillopt-sleep")          # gitignored
STATE_ROOT = os.path.join(ARTIFACT_DIR, "state")              # per-skill SkillOpt state
INDEX_PATH = os.path.join(ARTIFACT_DIR, "driver-index.json")  # skill -> last staging dir
POOL_PATH = os.path.join(ARTIFACT_DIR, "pool.json")           # persisted mined task pool

USER_BACKENDS = ("claude", "codex")
# config.json keys forwarded to SkillOpt (everything else is ignored).
_CONFIG_KEYS = (
    "backend", "model", "gate_mode", "edit_budget", "gate_metric", "gate_mixed_weight",
    "holdout_fraction", "val_fraction", "test_fraction", "source", "lookback_hours",
    "max_tasks_per_night", "max_sessions_per_night", "scope", "seed",
)


def die(msg: str, code: int = 2) -> None:
    print(f"optimize.py: {msg}", file=sys.stderr)
    sys.exit(code)


def _mock_allowed() -> bool:
    return os.environ.get("OMNIPOWERS_OPTIMIZE_MOCK", "").strip().lower() in {"1", "true", "yes"}


def available_locales() -> List[str]:
    if not os.path.isdir(SKILLS_ROOT):
        return ["en"]
    out = sorted(
        d for d in os.listdir(SKILLS_ROOT)
        if not d.startswith(".") and os.path.isdir(os.path.join(SKILLS_ROOT, d))
    )
    return out or ["en"]


def skills_dir(locale: str = "en") -> str:
    return os.path.join(SKILLS_ROOT, locale)


def _index_key(name: str, locale: str) -> str:
    return name if locale == "en" else f"{locale}/{name}"


def load_skillopt() -> None:
    """Put the external SkillOpt clone on sys.path and verify it imports."""
    home = os.environ.get("SKILLOPT_HOME") or os.path.expanduser("~/Sources/harness/SkillOpt")
    if home not in sys.path:
        sys.path.insert(0, home)
    try:
        import skillopt_sleep  # noqa: F401
    except Exception as exc:  # noqa: BLE001
        die(f"SkillOpt not importable (SKILLOPT_HOME={home}): {exc}\n"
            "        clone https://github.com/microsoft/SkillOpt and set SKILLOPT_HOME")


# ── discovery ────────────────────────────────────────────────────────────────

def all_skills(locale: str = "en") -> List[str]:
    out = []
    sdir = skills_dir(locale)
    if not os.path.isdir(sdir):
        return out
    for name in sorted(os.listdir(sdir)):
        if os.path.isfile(os.path.join(sdir, name, "SKILL.md")):
            out.append(name)
    return out


def skill_md(name: str, locale: str = "en") -> str:
    return os.path.join(skills_dir(locale), name, "SKILL.md")


def eval_root(cli_value: str) -> str:
    return os.path.abspath(
        cli_value or os.environ.get("OMNIPOWERS_EVAL_ROOT") or os.path.join(REPO, "eval")
    )


def tasks_file_for(name: str, root: str) -> str:
    p = os.path.join(root, name, "tasks.json")
    return p if os.path.isfile(p) else ""


def config_for(name: str, root: str) -> Dict[str, Any]:
    p = os.path.join(root, name, "config.json")
    if not os.path.isfile(p):
        return {}
    try:
        with open(p, encoding="utf-8") as f:
            data = json.load(f)
        return data if isinstance(data, dict) else {}
    except Exception as exc:  # noqa: BLE001
        die(f"{name}: bad config.json: {exc}")
    return {}


def resolve_targets(skill_arg: str, locale: str = "en") -> List[str]:
    present = all_skills(locale)
    cleaned = (skill_arg or "").strip()
    if not cleaned or cleaned.lower() == "all":
        if not present:
            die(f"no skills found under {skills_dir(locale)}")
        return present
    want = [s.strip() for s in cleaned.split(",") if s.strip()]
    missing = [s for s in want if s not in present]
    if missing:
        die(f"unknown skill(s): {', '.join(missing)} (have: {', '.join(present)})")
    return want


def resolve_backend(cli_backend: str, cfg_backend: str) -> str:
    chosen = (cli_backend or cfg_backend or ("mock" if _mock_allowed() else "")).strip().lower()
    if not chosen:
        die("backend required — pass --backend claude|codex (Makefile: BACKEND=claude)")
    if chosen == "mock" and not _mock_allowed():
        die("'mock' is test-only — set OMNIPOWERS_OPTIMIZE_MOCK=1 to use it")
    if chosen not in USER_BACKENDS and chosen != "mock":
        die(f"unsupported backend '{chosen}' — use {' or '.join(USER_BACKENDS)}")
    return chosen


# ── frontmatter + style-gate candidate validation ────────────────────────────

_LOCALE_PARITY_MOD = None


def _get_locale_parity():
    global _LOCALE_PARITY_MOD
    if _LOCALE_PARITY_MOD is not None:
        return _LOCALE_PARITY_MOD
    lp_path = os.path.join(REPO, "tests", "locale_parity.py")
    if not os.path.isfile(lp_path):
        return None
    spec = importlib.util.spec_from_file_location("omnipowers_locale_parity", lp_path)
    if spec is None or spec.loader is None:
        return None
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    _LOCALE_PARITY_MOD = mod
    return mod


def _validate_frontmatter(text: str, expected_name: str, locale: str) -> List[str]:
    errors: List[str] = []
    norm = text.replace("\r\n", "\n")
    if not norm.startswith("---\n"):
        return ["missing opening '---' frontmatter fence"]
    end = norm.find("\n---\n", 4)
    if end == -1:
        return ["unclosed frontmatter block"]
    fm = norm[4:end]
    parsed: Dict[str, str] = {}
    seen_keys: set[str] = set()
    for raw_line in fm.split("\n"):
        stripped = raw_line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        m = re.match(r"^([A-Za-z_][\w-]*):(?:[ \t]+(.*))?$", raw_line)
        if not m:
            errors.append(f"invalid frontmatter line: {raw_line!r}")
            continue
        k, v = m.group(1), (m.group(2) or "").strip()
        if k in seen_keys:
            errors.append(f"duplicate frontmatter key '{k}'")
            continue
        seen_keys.add(k)
        if not v:
            errors.append(f"empty value for '{k}'")
            continue
        if v[0] == '"':
            cm = re.match(r'^"((?:\\.|[^"\\])*)"\s*(?:#.*)?$', v)
            if not cm:
                errors.append(f"unclosed or unescaped double quote in '{k}'")
                continue
            parsed[k] = cm.group(1).replace('\\"', '"').replace("\\\\", "\\")
        elif v[0] == "'":
            cm = re.match(r"^'((?:''|[^'])*)'\s*(?:#.*)?$", v)
            if not cm:
                errors.append(f"unclosed or unescaped single quote in '{k}'")
                continue
            parsed[k] = cm.group(1).replace("''", "'")
        else:
            if v[0] in "|>@`*&!%{}[],":
                errors.append(f"unquoted '{k}' starts with YAML indicator '{v[0]}'")
                continue
            if re.search(r":(?:\s|$)", v):
                errors.append(f"unquoted '{k}' contains a bare colon")
                continue
            parsed[k] = re.sub(r"\s+#.*$", "", v)
    try:
        import yaml  # type: ignore[import-untyped]
        if yaml is not None:
            ydata = yaml.safe_load(fm)
            if not isinstance(ydata, dict):
                errors.append("YAML frontmatter is not a mapping")
    except ImportError:
        pass
    except Exception as exc:  # noqa: BLE001
        errors.append(f"YAML parse error: {exc}")

    for req in ("name", "description"):
        if not parsed.get(req, "").strip():
            errors.append(f"missing or empty '{req}'")
    if "name" in parsed and parsed["name"].strip() != expected_name:
        errors.append(f"frontmatter name {parsed['name']!r} != {expected_name!r}")
    if locale == "en" and "description" in parsed:
        if re.search(r"[\u3400-\u9fff\uf900-\ufaff]", parsed["description"]):
            errors.append("English description contains CJK characters")
    return errors


def validate_candidate_skill(path: str, locale: str, expected_name: str) -> Tuple[bool, List[str]]:
    """Validate a candidate SKILL.md against frontmatter, BCP 14 note, @ pointers, and locale style gate."""
    if not os.path.isfile(path):
        return False, [f"candidate file missing: {path}"]
    try:
        with open(path, encoding="utf-8") as f:
            text = f.read()
    except Exception as exc:  # noqa: BLE001
        return False, [f"unreadable candidate: {exc}"]

    errors = _validate_frontmatter(text, expected_name, locale)
    lp = _get_locale_parity()
    if lp is not None:
        errors.extend(lp.check_bcp14_note(text))
        target_dir = os.path.join(skills_dir(locale), expected_name)
        for ptr in sorted(set(lp.POINTER.findall(text))):
            if not os.path.isfile(os.path.join(target_dir, ptr[1:])):
                errors.append(f"dangling pointer {ptr} (not found in {target_dir})")

    gate_name = "style_gate_zh.py" if locale == "zh-CN" else "style_gate.py"
    gate_script = os.path.join(REPO, "tests", gate_name)
    if os.path.isfile(gate_script):
        proc = subprocess.run(
            [sys.executable, gate_script, path],
            cwd=REPO,
            capture_output=True,
            text=True,
        )
        if proc.returncode != 0:
            lines = (proc.stdout or proc.stderr or "").strip().splitlines()
            errors.extend(lines or [f"{gate_name} failed"])
    return (len(errors) == 0), errors


# ── deterministic session-grouped holdout split (zero intra-session leakage) ─

def _task_session_key(task: Any) -> str:
    sid = getattr(task, "session_id", "")
    if isinstance(sid, str) and sid.strip():
        return sid.strip()
    sessions = getattr(task, "source_sessions", None) or []
    if isinstance(sessions, (list, tuple)):
        clean = sorted(str(s).strip() for s in sessions if str(s).strip())
        if clean:
            return clean[0]
    tid = getattr(task, "id", "")
    return str(tid or "")


def assign_session_splits(
    tasks: List[Any],
    *,
    val_fraction: Optional[float] = None,
    test_fraction: Optional[float] = None,
    holdout_fraction: Optional[float] = None,
    seed: int = 42,
) -> List[Any]:
    """Split tasks deterministically by hashing session_id (never individual task id).

    Every task mined from the same session shares one session key and therefore
    always lands in the exact same split across runs and across nights.
    """
    if val_fraction is not None:
        val_frac = float(val_fraction)
    elif holdout_fraction is not None:
        val_frac = float(holdout_fraction)
    else:
        val_frac = 0.34
    test_frac = float(test_fraction or 0.0)

    dream = [t for t in tasks if getattr(t, "origin", "real") == "dream"]
    real = [t for t in tasks if getattr(t, "origin", "real") != "dream"]

    for t in dream:
        t.split = "train"

    val_cut = int(round(val_frac * 100))
    test_cut = val_cut + int(round(test_frac * 100))

    groups: Dict[str, List[Any]] = {}
    group_order: List[str] = []
    for t in real:
        skey = _task_session_key(t)
        if skey not in groups:
            groups[skey] = []
            group_order.append(skey)
        groups[skey].append(t)

    group_split: Dict[str, str] = {}
    for skey in group_order:
        bucket = int(hashlib.sha256(f"{seed}:{skey}".encode("utf-8")).hexdigest(), 16) % 100
        if bucket < val_cut:
            group_split[skey] = "val"
        elif bucket < test_cut:
            group_split[skey] = "test"
        else:
            group_split[skey] = "train"

    # Only rebalance whole session groups when >=2 distinct sessions exist, so
    # tasks from the same session are NEVER split across train and holdout.
    if len(group_order) >= 2:
        if val_frac > 0 and "val" not in set(group_split.values()):
            group_split[group_order[-1]] = "val"
        if not dream and "train" not in set(group_split.values()):
            counts_pre: Dict[str, int] = {}
            for sp in group_split.values():
                counts_pre[sp] = counts_pre.get(sp, 0) + 1
            placed = False
            for skey in group_order:
                if counts_pre.get(group_split[skey], 0) >= 2:
                    group_split[skey] = "train"
                    placed = True
                    break
            if not placed:
                for skey in group_order:
                    if group_split[skey] != "val":
                        group_split[skey] = "train"
                        placed = True
                        break
            if not placed:
                group_split[group_order[0]] = "train"
        if test_frac > 0 and len(group_order) >= 3 and "test" not in set(group_split.values()):
            counts_cur: Dict[str, int] = {"train": 0, "val": 0}
            for sp in group_split.values():
                if sp in counts_cur:
                    counts_cur[sp] += 1
            donor = "train" if counts_cur["train"] >= 2 else ("val" if counts_cur["val"] >= 2 else "")
            if donor:
                for skey in group_order:
                    if group_split[skey] == donor:
                        group_split[skey] = "test"
                        break

    for skey, members in groups.items():
        sp = group_split[skey]
        for t in members:
            t.split = sp

    return tasks


# ── driver-side staging index (so adopt targets the right skill) ─────────────

def _read_index() -> Dict[str, str]:
    try:
        with open(INDEX_PATH, encoding="utf-8") as f:
            data = json.load(f)
        return data if isinstance(data, dict) else {}
    except Exception:  # noqa: BLE001
        return {}


def _write_index(idx: Dict[str, str]) -> None:
    os.makedirs(ARTIFACT_DIR, exist_ok=True)
    with open(INDEX_PATH, "w", encoding="utf-8") as f:
        json.dump(idx, f, indent=2)


# ── persisted mined pool (harvest cheap, mine expensive → mine once, reuse) ───

def _save_pool(pool: List[Any], n_sessions: int, path: str, backend: str) -> None:
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    payload = {
        "format": "omnipowers.pool.v1",
        "backend": backend,
        "n_sessions": n_sessions,
        "n_tasks": len(pool),
        "tasks": [t.to_dict() for t in pool],
    }
    with open(path, "w", encoding="utf-8") as f:
        json.dump(payload, f, ensure_ascii=False, indent=2)


def _load_pool(path: str):
    load_skillopt()
    from skillopt_sleep.types import TaskRecord
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    tasks = data.get("tasks", []) if isinstance(data, dict) else []
    n_sessions = data.get("n_sessions", 0) if isinstance(data, dict) else 0
    return [TaskRecord.from_dict(d) for d in tasks], n_sessions


# ── run ──────────────────────────────────────────────────────────────────────

def _build_overrides(name: str, backend: str, cfg: Dict[str, Any], args, locale: str = "en") -> Dict[str, Any]:
    """Compose SkillOpt config overrides for ONE skill's consolidate run."""
    state_sub = os.path.join(STATE_ROOT, name) if locale == "en" else os.path.join(STATE_ROOT, locale, name)
    ov: Dict[str, Any] = {
        "invoked_project": REPO,
        "projects": "invoked",                          # harvest skipped (seed_tasks given)
        "target_skill_path": skill_md(name, locale),
        "backend": backend,
        "state_dir": state_sub,                         # per-locale, per-skill staging isolation
        "evolve_skill": True,
        "evolve_memory": False,                          # never touch repo CLAUDE.md/AGENTS.md
    }
    for k in _CONFIG_KEYS:
        if k in cfg and cfg[k] is not None:
            ov["transcript_source" if k == "source" else k] = cfg[k]
    if args.model:
        ov["model"] = args.model
    if getattr(args, "max_tasks", None) is not None:
        ov["max_tasks_per_night"] = args.max_tasks
    if getattr(args, "progress", False):
        ov["progress"] = True
    return ov


def _read_skill_text(name: str, locale: str = "en") -> str:
    try:
        with open(skill_md(name, locale), encoding="utf-8") as f:
            return f.read()
    except Exception:  # noqa: BLE001
        return ""


def _digest_text(d) -> str:
    """Extract user prompts and repo metadata only (never assistant_finals)."""
    parts = list(getattr(d, "user_prompts", []) or [])
    proj = getattr(d, "project", "")
    if proj:
        parts.append(os.path.basename(str(proj)))
    gb = getattr(d, "git_branch", "")
    if gb:
        parts.append(gb)
    parts += list(getattr(d, "files_touched", []) or [])
    parts += list(getattr(d, "tools_used", []) or [])
    return "\n".join(str(p) for p in parts)


def _relevant_digests(digests, skill_names: List[str], locale: str = "en"):
    """Keep only sessions whose user prompts / repo metadata overlap target skill keywords."""
    try:
        from skillopt_sleep.mine import target_task_keywords, _target_tokens
    except Exception as exc:  # noqa: BLE001
        print(f"[optimize] WARNING: relevance pre-filter unavailable ({exc}); keeping all sessions",
              file=sys.stderr)
        return digests
    kw = []
    for name in skill_names:
        strong, weak = target_task_keywords(_read_skill_text(name, locale), skill_md(name, locale))
        if strong or weak:
            kw.append((strong, weak))
    if not kw:
        return digests
    keep = []
    for d in digests:
        toks = set(_target_tokens(_digest_text(d)))
        if any((toks & strong) or len(toks & weak) >= 2 for strong, weak in kw):
            keep.append(d)
    return keep or digests


def _harvest_mine_pool(args, backend_name: str, skill_names: List[str], locale: str = "en"):
    """Harvest + mine the shared candidate task pool ONCE."""
    import time
    from concurrent.futures import ThreadPoolExecutor
    from skillopt_sleep.config import load_config
    from skillopt_sleep.harvest_sources import harvest_for_config
    from skillopt_sleep.mine import mine, dedup_tasks
    from skillopt_sleep.backend import get_backend
    from skillopt_sleep.state import _now_iso

    ov: Dict[str, Any] = {"invoked_project": REPO, "projects": "all", "backend": backend_name}
    if args.model:
        ov["model"] = args.model
    if args.source:
        ov["transcript_source"] = args.source
    if args.lookback_hours is not None:
        ov["lookback_hours"] = args.lookback_hours
    if getattr(args, "max_tasks", None) is not None:
        ov["max_tasks_per_night"] = args.max_tasks
    cfg = load_config(**ov)

    lb = cfg.get("lookback_hours", 72)
    since = _now_iso(time.time() - lb * 3600) if lb and lb > 0 else None
    cap = cfg.get("max_tasks_per_night", 40)
    max_sessions = cfg.get("max_sessions_per_night", 0) or cap * 3
    val_frac = cfg.get("val_fraction")
    test_frac = cfg.get("test_fraction")
    frac = cfg.get("holdout_fraction", 0.34)
    seed = cfg.get("seed", 42)
    digests = harvest_for_config(cfg, since_iso=since, limit=max_sessions)
    if not digests:
        return [], 0
    n_harvested = len(digests)
    digests = _relevant_digests(digests, skill_names, locale)[:max_sessions]
    jobs = max(1, int(getattr(args, "jobs", 0) or 6))

    if backend_name == "mock":
        if not getattr(args, "json", False):
            print(f"[optimize] mining: {n_harvested} harvested → {len(digests)} relevant (heuristic, mock)")
        pool = mine(digests, llm_miner=None, target_skill_text="", target_skill_path="",
                    max_tasks=cap * 3, candidate_limit=cap * 3,
                    holdout_fraction=(val_frac if val_frac is not None else frac), seed=seed)
        pool = assign_session_splits(
            pool, val_fraction=val_frac, test_fraction=test_frac, holdout_fraction=frac, seed=seed
        )
        return pool, len(digests)

    from skillopt_sleep.llm_miner import _digest_to_prompt, _extract_json, _mk_task
    be = get_backend(backend_name, model=cfg.get("model", ""), codex_path="", project_dir=REPO)
    if not getattr(args, "json", False):
        print(f"[optimize] mining: {n_harvested} harvested → {len(digests)} relevant, "
              f"{jobs}-way parallel ({backend_name})…")

    def _mine_one(d):
        if not getattr(d, "user_prompts", None):
            return []
        arr = _extract_json(be._call(_digest_to_prompt(d), max_tokens=800), "array")
        if not isinstance(arr, list):
            return []
        out = []
        for i, obj in enumerate(arr[:3]):
            if isinstance(obj, dict):
                t = _mk_task(d, obj, i)
                if t is not None:
                    out.append(t)
        return out

    pool = []
    with ThreadPoolExecutor(max_workers=jobs) as ex:
        for tasks in ex.map(_mine_one, digests):
            pool.extend(tasks)
    pool = dedup_tasks(pool)[:cap * 3]
    pool = assign_session_splits(
        pool, val_fraction=val_frac, test_fraction=test_frac, holdout_fraction=frac, seed=seed
    )
    return pool, len(digests)


def cmd_pool(args) -> int:
    """Harvest + LLM-mine the shared task pool ONCE and persist it."""
    load_skillopt()
    locale = args.locale
    backend = resolve_backend(args.backend, "")
    pool, n_sessions = _harvest_mine_pool(args, backend, all_skills(locale), locale)
    out = args.out or POOL_PATH
    _save_pool(pool, n_sessions, out, backend)
    print(f"[optimize] mined pool: {n_sessions} session(s) → {len(pool)} task(s) "
          f"(backend={backend}, locale={locale}) → {out}")
    print(f"[optimize] reuse it (no re-mining): make optimize SKILL=all POOL={out} BACKEND=<claude|codex>")
    return 0


def cmd_run(args) -> int:
    locale = args.locale
    root = eval_root(args.eval_root)
    explicit_all = bool(getattr(args, "all_skills", False)) or (args.skill or "").strip().lower() == "all"
    if not (args.skill or "").strip() and not explicit_all and not args.dry:
        probe_backend = (args.backend or ("mock" if _mock_allowed() else "")).strip().lower()
        if probe_backend != "mock":
            die("refusing full-collection real-backend run without explicit scope — "
                "pass --skill NAME (or --all / SKILL=all)")

    load_skillopt()
    import copy
    from skillopt_sleep.config import load_config
    from skillopt_sleep.cycle import run_sleep_cycle
    from skillopt_sleep.tasks_file import load_tasks_file
    from skillopt_sleep.mine import filter_tasks_for_target

    targets = resolve_targets(args.skill, locale)
    if not (args.skill or "").strip() and not explicit_all and not args.dry:
        for n in targets:
            b = resolve_backend(args.backend, str(config_for(n, root).get("backend", "")))
            if b != "mock":
                die("refusing full-collection real-backend run without explicit scope — "
                    "pass --skill NAME (or --all / SKILL=all)")

    idx = _read_index()
    rows: List[Dict[str, Any]] = []

    mine_targets = [n for n in targets if not tasks_file_for(n, root)]
    pool: List[Any] = []
    n_sessions = 0
    if mine_targets:
        pool_path = getattr(args, "pool", "") or ""
        if pool_path:
            if not os.path.isfile(pool_path):
                die(f"--pool file not found: {pool_path} (run `make optimize-pool` first)")
            pool, n_sessions = _load_pool(pool_path)
            if not args.json:
                print(f"[optimize] loaded persisted pool: {len(pool)} task(s) from {pool_path} (no re-mining)")
        else:
            pool_backend = resolve_backend(args.backend, str(config_for(mine_targets[0], root).get("backend", "")))
            pool, n_sessions = _harvest_mine_pool(args, pool_backend, mine_targets, locale)
            if not args.json:
                print(f"[optimize] shared pool: {n_sessions} session(s) → {len(pool)} mined task(s), "
                      f"harvested + mined once for {len(mine_targets)} auto-discovery skill(s)")

    for name in targets:
        cfg = config_for(name, root)
        backend = resolve_backend(args.backend, str(cfg.get("backend", "")))
        scfg = load_config(**_build_overrides(name, backend, cfg, args, locale))
        cap = scfg.get("max_tasks_per_night", 40)
        val_frac = (
            cfg.get("val_fraction")
            if ("val_fraction" in cfg or "holdout_fraction" not in cfg)
            else None
        )
        if val_frac is None and "holdout_fraction" not in cfg:
            val_frac = scfg.get("val_fraction")
        test_frac = cfg.get("test_fraction")
        if test_frac is None:
            test_frac = scfg.get("test_fraction")
        frac = cfg.get("holdout_fraction")
        if frac is None:
            frac = scfg.get("holdout_fraction", 0.34)
        seed = scfg.get("seed", 42)
        key = _index_key(name, locale)

        tf = tasks_file_for(name, root)
        if tf:
            seed_tasks, meta = load_tasks_file(
                tf, holdout_fraction=(val_frac if val_frac is not None else frac), seed=seed
            )
            seed_tasks = assign_session_splits(
                seed_tasks, val_fraction=val_frac, test_fraction=test_frac, holdout_fraction=frac, seed=seed
            )
            source = "eval"
            if backend != "mock" and meta.get("reviewed") is not True:
                print(f"[skip] {name}: real-backend replay refused — {tf} is not "
                      'reviewed (set "reviewed": true after inspecting it)', file=sys.stderr)
                if not args.dry:
                    idx.pop(key, None)
                rows.append({"skill": name, "locale": locale, "source": "eval:refused", "tasks": 0,
                             "baseline": None, "candidate": None, "gate": "refused", "accepted": False, "staging": ""})
                continue
        else:
            source = "mined"
            relevant = filter_tasks_for_target(
                pool, _read_skill_text(name, locale), skill_md(name, locale)
            ) if pool else []
            if relevant is pool:                  # identity sentinel → nothing matched this skill
                relevant = []
            relevant = copy.deepcopy(list(relevant)[:cap])
            seed_tasks = (
                assign_session_splits(
                    relevant, val_fraction=val_frac, test_fraction=test_frac, holdout_fraction=frac, seed=seed
                )
                if relevant else []
            )
            if not seed_tasks:
                if not args.dry:
                    idx.pop(key, None)
                rows.append({"skill": name, "locale": locale, "source": "mined:0", "tasks": 0,
                             "baseline": None, "candidate": None, "gate": "", "accepted": False, "staging": ""})
                continue

        outcome = run_sleep_cycle(scfg, seed_tasks=seed_tasks, dry_run=bool(args.dry))
        rep = outcome.report
        staging_dir = outcome.staging_dir or ""
        gate_action = rep.gate_action
        accepted = rep.accepted

        if not args.dry:
            if staging_dir:
                proposed = os.path.join(staging_dir, "proposed_SKILL.md")
                if not os.path.isfile(proposed):
                    shutil.rmtree(staging_dir, ignore_errors=True)
                    staging_dir = ""
                    accepted = False
                    gate_action = "rejected:missing_candidate"
                else:
                    ok_valid, errs = validate_candidate_skill(proposed, locale, name)
                    if not ok_valid:
                        print(f"[optimize] REJECTED candidate for {locale}/{name} (style/frontmatter gate):\n  "
                              + "\n  ".join(errs), file=sys.stderr)
                        shutil.rmtree(staging_dir, ignore_errors=True)
                        staging_dir = ""
                        accepted = False
                        gate_action = "rejected:style_gate"
            if staging_dir:
                idx[key] = staging_dir
            else:
                idx.pop(key, None)

        rows.append({
            "skill": name,
            "locale": locale,
            "source": f"{source}:{rep.n_tasks}",
            "tasks": rep.n_tasks,
            "baseline": rep.baseline_score,
            "candidate": rep.candidate_score,
            "gate": gate_action,
            "accepted": accepted,
            "staging": staging_dir,
        })

    if not args.dry:
        _write_index(idx)

    if args.json:
        print(json.dumps({"dry_run": bool(args.dry), "locale": locale,
                          "backend_default": args.backend,
                          "n_sessions": n_sessions, "results": rows}, ensure_ascii=False, indent=2))
    else:
        _print_table(rows, dry=bool(args.dry), locale=locale)
    return 0


def _fmt_score(v: Optional[float]) -> str:
    return "  -  " if v is None else f"{v:.3f}"


def _print_table(rows: List[Dict[str, Any]], *, dry: bool, locale: str = "en") -> None:
    if not rows:
        print("[optimize] nothing to do")
        return
    w = max((len(r["skill"]) for r in rows), default=5)
    print(f"[optimize] {'(dry-run, no staging) ' if dry else ''}locale={locale} {len(rows)} skill(s)")
    print(f"  {'skill'.ljust(w)}  {'source':<10}  {'base':>5} {'cand':>5}  {'gate':<18} staged")
    for r in rows:
        staged = "yes" if r["staging"] else ("-" if not r["accepted"] else "")
        print(f"  {r['skill'].ljust(w)}  {r['source']:<10}  "
              f"{_fmt_score(r['baseline']):>5} {_fmt_score(r['candidate']):>5}  "
              f"{r['gate']:<18} {staged}")
    if not dry and any(r["staging"] for r in rows):
        loc_hint = f" LOCALE={locale}" if locale != "en" else ""
        print(f"\n[optimize] review with `make optimize-status SKILL=<name>{loc_hint}`, "
              f"then `make optimize-adopt SKILL=<name>{loc_hint}`")


# ── status / adopt / list ─────────────────────────────────────────────────────

def cmd_status(args) -> int:
    locale = args.locale
    idx = _read_index()
    if args.skill:
        targets = resolve_targets(args.skill, locale)
        keys = [(_index_key(n, locale), n) for n in targets]
    else:
        prefix = "" if locale == "en" else f"{locale}/"
        keys = []
        for k in sorted(idx):
            if locale == "en" and "/" not in k:
                keys.append((k, k))
            elif locale != "en" and k.startswith(prefix):
                keys.append((k, k[len(prefix):]))
    if not keys:
        print("[optimize] no staged proposals yet — run `make optimize` first")
        return 0
    for key, name in keys:
        staging = idx.get(key, "")
        print(f"\n=== {locale}/{name} ===")
        if not staging or not os.path.isdir(staging):
            print("  (no staged proposal)")
            continue
        print(f"  staged: {staging}")
        report = os.path.join(staging, "report.md")
        if os.path.isfile(report):
            with open(report, encoding="utf-8") as f:
                print("\n" + f.read())
    return 0


def cmd_adopt(args) -> int:
    locale = args.locale
    if not args.skill or "," in args.skill or args.skill.strip().lower() == "all":
        die("adopt takes exactly one skill: --skill NAME")
    name = resolve_targets(args.skill, locale)[0]
    idx = _read_index()
    key = _index_key(name, locale)
    staging = idx.get(key, "")
    if not staging or not os.path.isdir(staging):
        die(f"{locale}/{name}: no staged proposal to adopt (run `make optimize SKILL={name}` first)")

    proposed = os.path.join(staging, "proposed_SKILL.md")
    if os.path.isfile(proposed):
        ok_valid, errs = validate_candidate_skill(proposed, locale, name)
        if not ok_valid:
            if not getattr(args, "force_adopt", False):
                die(f"{locale}/{name}: refusing to adopt — candidate failed frontmatter/style gate:\n  "
                    + "\n  ".join(errs)
                    + "\n        (fix the staged proposal or pass --force-adopt to override)")
            print(f"[optimize] WARNING: adopting {locale}/{name} despite gate failures (--force-adopt):\n  "
                  + "\n  ".join(errs), file=sys.stderr)

    load_skillopt()
    from skillopt_sleep.staging import adopt as adopt_staging
    updated = adopt_staging(staging)
    if not updated:
        print(f"[optimize] {locale}/{name}: proposal contained no accepted changes")
        return 0
    print(f"[optimize] {locale}/{name}: adopted from {staging}")
    for p in updated:
        print(f"   -> {p}")
    other_locales = [loc for loc in available_locales() if loc != locale]
    if other_locales:
        paired = ", ".join(f"skills/{loc}/{name}/SKILL.md" for loc in other_locales)
        print(f"[optimize] NOTICE: sync paired locale file(s) ({paired}) before running `make test` "
              "(locale parity gate requires identical BCP 14 counts, @ pointers, and fences).")
    idx.pop(key, None)
    _write_index(idx)
    return 0


def cmd_list(args) -> int:
    locale = args.locale
    root = eval_root(args.eval_root)
    idx = _read_index()
    skills = all_skills(locale)
    if not skills:
        print(f"[optimize] no skills under {skills_dir(locale)}")
        return 0
    w = max(len(s) for s in skills)
    print(f"[optimize] locale: {locale}  eval-root: {root}")
    print(f"  {'skill'.ljust(w)}  eval  config  staged")
    for name in skills:
        ev = "eval" if tasks_file_for(name, root) else "mine"
        cf = "yes" if os.path.isfile(os.path.join(root, name, "config.json")) else " - "
        key = _index_key(name, locale)
        st = "yes" if (idx.get(key) and os.path.isdir(idx[key])) else " - "
        print(f"  {name.ljust(w)}  {ev:<4}  {cf:<6}  {st}")
    return 0


# ── cli ────────────────────────────────────────────────────────────────────────

def _add_run_flags(p: argparse.ArgumentParser) -> None:
    p.add_argument("--skill", default="", help="comma list (a,b,c) or 'all'")
    p.add_argument("--all", dest="all_skills", action="store_true",
                   help="explicitly authorize running across every skill on a real backend")
    p.add_argument("--backend", default="", help="claude | codex (required for normal use)")
    p.add_argument("--model", default="", help="backend model override")
    p.add_argument("--dry", action="store_true", help="report only; do not stage")
    p.add_argument("--eval-root", default="", help="dir of <skill>/tasks.json + config.json")
    p.add_argument("--source", default="", choices=["", "claude", "codex", "auto"],
                   help="transcript source for auto-discovery")
    p.add_argument("--lookback-hours", type=int, default=None,
                   help="auto-discovery harvest window (0 = full history)")
    p.add_argument("--max-tasks", type=int, default=None,
                   help="cap mined candidate pool + per-skill task count (cost control)")
    p.add_argument("--jobs", type=int, default=None,
                   help="parallel mining concurrency (default 6)")
    p.add_argument("--pool", default="",
                   help="reuse a persisted mined pool (from `optimize pool`) instead of re-mining")
    p.add_argument("--progress", action="store_true",
                   help="stream SkillOpt phase progress (harvest/mine/consolidate) to stderr")
    p.add_argument("--json", action="store_true", help="machine-readable output")


def main(argv: Optional[List[str]] = None) -> int:
    locales = available_locales()
    parser = argparse.ArgumentParser(prog="optimize.py", description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--locale", default="en", choices=locales,
                        help=f"skill locale (default: en; choices: {', '.join(locales)})")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_run = sub.add_parser("run", help="optimize skill(s) -> staged proposals")
    _add_run_flags(p_run)
    p_pool = sub.add_parser("pool", help="harvest + mine the shared task pool ONCE and persist it")
    p_pool.add_argument("--backend", default="", help="mining backend: claude | codex (claude/haiku is fast + cheap)")
    p_pool.add_argument("--model", default="", help="backend model (e.g. haiku)")
    p_pool.add_argument("--source", default="", choices=["", "claude", "codex", "auto"])
    p_pool.add_argument("--lookback-hours", type=int, default=None)
    p_pool.add_argument("--max-tasks", type=int, default=None)
    p_pool.add_argument("--jobs", type=int, default=None, help="parallel mining concurrency (default 6)")
    p_pool.add_argument("--out", default="", help=f"output path (default {POOL_PATH})")
    p_pool.add_argument("--progress", action="store_true")
    p_status = sub.add_parser("status", help="show staged proposals")
    p_status.add_argument("--skill", default="", help="comma list; empty = all staged")
    p_adopt = sub.add_parser("adopt", help="apply one skill's staged proposal (backup kept)")
    p_adopt.add_argument("--skill", default="", help="exactly one skill name")
    p_adopt.add_argument("--force-adopt", action="store_true",
                         help="override style/frontmatter gate refusal when adopting")
    p_list = sub.add_parser("list", help="list skills + eval/config/staged state")
    p_list.add_argument("--eval-root", default="")

    for sp in sub.choices.values():
        sp.add_argument("--locale", default=argparse.SUPPRESS, choices=locales,
                        help=f"skill locale (default: en; choices: {', '.join(locales)})")

    args = parser.parse_args(argv)
    if args.cmd == "run":
        return cmd_run(args)
    if args.cmd == "pool":
        return cmd_pool(args)
    if args.cmd == "status":
        return cmd_status(args)
    if args.cmd == "adopt":
        return cmd_adopt(args)
    if args.cmd == "list":
        return cmd_list(args)
    parser.print_help()
    return 2


if __name__ == "__main__":
    sys.exit(main())
