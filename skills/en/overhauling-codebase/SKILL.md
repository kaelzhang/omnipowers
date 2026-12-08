---
name: overhauling-codebase
description: Use only when the user explicitly requests deep architecture refactoring or batch issue fixing — "deep architecture refactoring", "batch issue fixing" — you MUST require an existing written review report upfront, finish writing all module code before running any compile or test, and this skill MUST NOT fire without an explicit request
---

# Overhauling a Codebase

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
REQUIRE THE WRITTEN REVIEW REPORT — WRITE ALL MODULES BEFORE ANY COMPILE OR TEST — CONVERGE IN ONE CENTRALIZED PASS
```

## User-Initiated Only & Workflow Precedence

- The user has not explicitly requested deep architecture refactoring or batch issue fixing → this skill MUST NOT fire.
- Preparing to edit files under this skill → you MUST ensure one isolated workspace via `using-git-worktrees` (honoring its pre-Step-0 host isolation rules and Steps 0–1, fetching missing third-party packages in Step 2 without compiling project targets, and skipping Step 3 baseline test runs).
- Once triggered → this skill MUST supersede `brainstorming` and `writing-plans` planning templates in full, replace multi-plan subsystem splitting, expand-migrate-contract green steps, Phase 4 per-defect red runs, per-worker runtime verification commands, and intermediate commits from `writing-plans`, `fixing-bugs`, `keeping-work-in-flight`, and `committing-work`, exempt Phase 4 from `designing-deep-modules` (`deepening.md`) public-test edit steps until Phase 5, and exempt Phase 5 batch root-cause convergence from `fixing-bugs`'s single-defect-per-run restriction for independent failures.

## 1. Gate on the Written Review Report

Review report — an existing written architecture review, code audit, or issue report supplied or pointed to by the user that records concrete architectural flaws, module boundary defects, or file-and-line code defects in the target codebase.

- Before any codebase exploration, compatibility question, planning, or workspace creation → you MUST verify that a written review report exists and read it in full.
- No written review report was provided, or the referenced path does not exist → you MUST refuse execution, ask the user to provide the written review report first, and end the round; you MUST NOT explore the codebase to improvise a report, run `code-auditing` unprompted, or cite `confirming-with-the-user` to inspect code instead of refusing.

## 2. Settle the Backward-Compatibility Policy

Compatibility policy — the user's explicit ruling between preserving backward compatibility on outward-facing contracts versus dropping backward compatibility for 100% architectural rationality and perfectionism.

- The work touches or reshapes any outward-facing contract (or runs a deep architecture refactoring) and the user has not explicitly stated the compatibility policy → you MUST confirm that decision under `confirming-with-the-user` before drafting the overhaul plan; when already stated (or when every report finding is strictly internal to existing contracts) → you MUST record and apply the policy without asking.
- Preparing or executing work under this skill → you MUST NOT detour into an unrequested build-speed or test-speed sub-project.

## 3. Produce the Holistic Overhaul Plan

Public-interface test — a test exercising an outward-facing interface that provides services to users or external callers (public SDK, CLI, HTTP/RPC endpoint, or exported library entrypoint).

Internal test — a test exercising only internal components or internal interfaces that do not provide outward service to users.

Overhaul plan — a `work-state` artifact resolved per `using-omnipowers` with fallback `.omnipowers/plans/YYYY-MM-DD-<target>-overhaul.md` when the work spans multiple modules, dispatches subagents, or crosses rounds, or an inline plan in your reply when a single module finishes inline in one round, containing these four sections in order:

1. **Module mapping and finding assignment table** — every touched module, its disposition (`merge`, `split`, `rewrite`, `delete`, or `in-place fix`), every in-scope report finding ID assigned to it, and its target one-line responsibility.
2. **Per-module contract changes** — exact target signatures, data types, invariants, error modes, and ordering constraints with zero placeholders (or `unchanged` for purely internal in-place fixes).
3. **Disjoint ownership and test boundary map** — each module worker's exclusive writable production paths, shared manifest or top-level wiring paths reserved for a single owner, frozen existing public-interface test paths, exclusive internal or new standalone regression test paths, and any unconfirmed-root-cause findings deferred to Phase 5 reproduction.
4. **Per-module action checklist** — concrete `- [ ]` code-writing, regression-test-writing, wiring, and legacy-removal items per module.

- Reshaping module boundaries or cross-module interfaces in the overhaul plan → you MUST apply `designing-deep-modules` and lock every cross-module signature verbatim; fixing localized single-module defects with sound boundaries → you MUST use `in-place fix` without unnecessary module splitting.
- Static inspection during planning cannot confirm a report item's root cause (an intermittent race, deadlock, or unlocated crash) → you MUST defer that item to Phase 5 targeted reproduction under `fixing-bugs`, and MUST NOT schedule a speculative production patch for it in Phase 4.
- Target module boundaries, public contract changes, report-to-code discrepancies, or public-interface test classifications contain unconfirmed user-owned choices → you MUST confirm them under `confirming-with-the-user` before Phase 4.

## 4. Write All Module Code and Tests Before Any Compile or Test

- Dispatching module overhaul work → read `@module-worker-brief.md` and apply it.
- Shared workspace manifests or cross-module type stubs are referenced by multiple modules → you MUST write those shared declarations once before parallel fan-out, without running any compiler or test command.
- Multiple modules own disjoint writable file paths (even within the same crate or package, since Phase 4 runs zero builds or tests) and the host provides subagents → you MUST dispatch one tracked subagent per module in parallel under `keeping-work-in-flight` inside the single workspace, passing only that module's narrow context; when no subagents exist → you MUST execute the checklist module by module in the current session, loading only one module's owned files and locked neighbor signatures at a time.
- A Phase 4 module worker returns `BLOCKED` on a locked cross-module signature → you MUST update the locked contract in the overhaul plan and reconcile every affected module's code before Phase 5, still without compiling or testing.
- During Phase 4, before every Phase 4 checklist item across all modules (including cross-module wiring and legacy internal code removal) is written → you and every subagent MUST NOT run any compiler, typechecker, compile-backed linter, test runner, or `git commit`, whether workspace-wide, single-package, or single-file.
- Target code uses a non-compiled language with no static typechecker → you MUST skip compilation in both Phase 4 and Phase 5, and still run zero tests during Phase 4.
- During Phase 4 → existing public-interface test files MUST NOT be edited, moved, renamed, skipped, or deleted.
- During Phase 4 → an owning module worker MUST write regression tests for its assigned confirmed-cause behavioral fixes inside its exclusive internal or new standalone regression test paths (or schedule public-test additions for Phase 5), without executing them.
- During Phase 4 → an owning module worker MAY rewrite, migrate, replace, or delete internal tests within its exclusive paths to match reshaped modules, without executing them.

## 5. Centralized Compile and Test Convergence

- Entering Phase 5 → you MUST run `git status --porcelain -- <frozen-public-interface-test-paths>` first, and MUST restore any modified, staged, or deleted frozen public-interface test file from `HEAD` (`git restore --source=HEAD --staged --worktree -- <frozen-public-interface-test-paths>`) and remove any untracked file placed inside frozen paths before compiling or testing.
- The compatibility policy preserves backward compatibility → existing public-interface test assertions MUST remain unchanged throughout Phase 5, and failures in them MUST be fixed in production code.
- The compatibility policy preserves backward compatibility and a fixed defect lacked public-boundary coverage → you MAY append new regression test cases in Phase 5 after the Phase 4 freeze check passes.
- The compatibility policy drops backward compatibility → after the Phase 4 freeze check passes, you MAY update public-interface test call sites in Phase 5 to match the approved Phase 3 contract changes and add tests for new or fixed public contract behavior.
- Updating public-interface tests in Phase 5 → you MUST NOT weaken assertions, drop covered scenarios, or delete obsolete public-interface test files without explicit user confirmation under `confirming-with-the-user`.
- The project uses a compiler or static typechecker → you MUST run a centralized workspace compile or typecheck, group all diagnostics across modules, and fix the entire batch before re-running; you MUST NOT re-run the workspace compile or test command after a single-site edit while other reported diagnostics or failures from that run remain unaddressed.
- Centralized compilation passes (or does not apply) and unconfirmed-root-cause findings were deferred from Phase 3 → you MUST reproduce each deferred finding red, confirm its root cause, and fix it under `fixing-bugs` before final full-suite sign-off.
- Centralized compilation and any deferred reproduction fixes are complete → you MUST run the centralized test suite, batch-fix root causes and sweep sibling defect sites under `fixing-bugs` until every test passes, and then complete `verification-before-completion`, `committing-work`, `code-auditing` (fixing any Critical or Important findings and updating or adding the commit before integration), and `finishing-a-development-branch` in that order.

## Red Flags — STOP

| Thought | Command |
| --- | --- |
| "No review report was given; I'll inspect the code and draft the plan directly." | Stop; refuse execution immediately and ask for the written review report. |
| "I'll run scoped red/green builds during Phase 4, or serialize disjoint modules inside one crate." | Stop; write all confirmed-cause module code and regression tests in parallel in one workspace with zero Phase 4 builds or tests. |
| "Finding F6 is an unconfirmed intermittent deadlock, so I'll guess a lock patch in Phase 4." | Stop; defer unconfirmed-root-cause items to Phase 5 targeted reproduction under `fixing-bugs`. |
| "I'll edit frozen public-interface tests in Phase 4, or split a healthy module for an in-place bug fix." | Stop; keep existing public-interface test files frozen until Phase 5, and use `in-place fix` when module boundaries are sound. |
| "Diagnostic #1 is fixed; let me re-run the workspace build right away." | Stop; fix the full batch of reported diagnostics from the current output before re-running. |
