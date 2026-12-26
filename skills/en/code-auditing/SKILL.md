---
name: code-auditing
description: Use when a completed milestone is about to merge, open a pull request, or ship, or when the user asks for a code review or audit ("code review", "audit") — you MUST run an independent evidence-backed review, and you MUST NOT trigger full reviews on intermediate subtasks
---

# Code Auditing

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Definitions

Checkpoint review — a read-only review of a finished milestone against its requirements over `BASE_SHA..HEAD_SHA` before integration or release.

Standards audit — an explicitly requested assessment against the host's `standards` checklist resolved per `using-omnipowers` (or the portable baseline when the host has none).

Audit report — a `records` artifact resolved per `using-omnipowers` with fallback:

```
<project-root>/.omnipowers/reviews/<YYYY-MM-DD>-<HHMMSS>-<review-target>.md
```

## When to Use

- Intermediate subtasks, per-module commits in an unfinished plan, or entering a refactor → you MUST NOT run an automatic audit.
- A milestone branch is ready to merge, open a pull request, or release, or the user explicitly asks for a review or audit → you MUST run this skill once on the completed milestone state before integration.
- Claiming code was reviewed → you MUST NOT make that claim without inspecting real code and citing `file:line` evidence for every finding.

## 1. Route and Scope

- Before computing `BASE_SHA..HEAD_SHA` for a checkpoint review → you MUST inspect `git status --porcelain`; when milestone changes sit uncommitted in the working tree or `BASE_SHA == HEAD_SHA`, you MUST commit the verified milestone under `committing-work` first (or explicitly include the working-tree diff `git diff {BASE_SHA}` when the user asked for a pre-commit review) rather than reviewing an empty `{BASE_SHA}..{HEAD_SHA}` range.
- Running a checkpoint review on committed milestone history → you MUST scope the diff to the whole milestone rather than `HEAD~1`:

```bash
git status --porcelain
BASE_SHA=$(git merge-base HEAD <target-branch>)
HEAD_SHA=$(git rev-parse HEAD)
```

- Running a checkpoint review → read `@reviewer-brief.md` and apply it.
- Subagents are available for a checkpoint review → you MUST dispatch one read-only reviewer subagent with `{DESCRIPTION}`, `{PLAN_OR_REQUIREMENTS}`, `{BASE_SHA}`, and `{HEAD_SHA}` filled in.
- No subagents are available → you MUST run a separate read-only cold pass over the full `BASE_SHA..HEAD_SHA` diff before fixing anything.
- Running a standards audit when the host already publishes a `standards` checklist → you MUST audit against that checklist without rewriting it.
- Running a standards audit when the host has no `standards` checklist and the user did not ask to author one → read `@code-smells.md` and apply it.
- Running a standards audit when the user did not ask to author a durable checklist → you MUST NOT generate a multi-round project checklist before auditing.
- The user explicitly asks to create a durable project audit checklist → you MUST draft one grounded in the codebase, confirm it under `confirming-with-the-user`, and save it to the resolved `standards` path.

## 2. Rigor & Severity

Critical — a defect breaking correctness, security, or data integrity.

Important — a concrete architectural, error-handling, contract, or test defect.

Minor — a localized clarity or non-urgent polish item.

- Inspecting code → you MUST skip rules already enforced by deterministic project tooling (formatters, linters, typecheckers), verify every finding in real code (`file:line`), avoid re-ranking across spec-conformance and quality axes, and omit praise or filler.
- A standards audit, subsystem assessment, pre-release review, or user-requested file audit completes → you MUST write the audit report file.
- A pre-merge checkpoint review completes → you MAY omit the audit report file.
- Reporting any review → you MUST output a concise session summary listing actionable findings by axis and severity (`file:line` + one-line fix) and the ship / fix-first / rework verdict.
- A finding (from either a user-requested review or an agent self-review) touches a user-owned decision as defined by `confirming-with-the-user` → you MUST bring it to the user under `confirming-with-the-user` rather than fixing it unilaterally.
- A finding (from either a user-requested review or an agent self-review) concerns missing in-goal production or UI wiring, unreachable paths, regressions, or any implementation detail or engineering method outside user-owned decisions, other than a deferred Minor → you MUST fix it directly per best practice without presenting it for user ruling, and MUST list what was changed in the audit report (or session summary when no report file is written).
- A finding is Critical or Important by substance (regardless of heading label, including `Delivery blockers`, `Blocker`, `High`, or unwired or unreachable requested behavior) → you MUST fix it and re-verify affected tests before merging, shipping, disarming `continuous-work-mode` or exiting `managed-mode` on delivery, or starting the next milestone.
- A finding is Minor → you MAY defer it after recording it in task notes or an issue tracker.
- A finding is technically wrong → you MUST refute it with specific `file:line`, test, or requirement evidence rather than accepting or silently dropping it.
