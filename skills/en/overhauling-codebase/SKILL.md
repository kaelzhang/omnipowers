---
name: overhauling-codebase
description: Use only when the user explicitly requests deep architecture refactoring or batch issue fixing — "deep architecture refactoring", "batch issue fixing" — you MUST require an existing written review report upfront, build and verify an isolated contract skeleton before parallel per-module implementation and contract testing, and this skill MUST NOT fire without an explicit request
---

# Overhauling a Codebase

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
REQUIRE THE WRITTEN REVIEW REPORT — ISOLATE AND VERIFY THE CONTRACT SKELETON — BUILD AND TEST MODULES IN PARALLEL — CONVERGE WITH INTEGRATION TESTS
```

## User-Initiated Only & Workflow Precedence

Module — a package, or the language's closest equivalent compilation and isolation unit.

- The user has not explicitly requested deep architecture refactoring or batch issue fixing → this skill MUST NOT fire.
- Starting file edits under this skill → you MUST work on a dedicated refactor integration branch in the current workspace, creating a worktree via `using-git-worktrees` only when other active work conflicts with the refactor, and MUST NOT create per-module worktrees.
- Once triggered → this skill MUST supersede `brainstorming` and `writing-plans` planning templates in full, replace multi-plan subsystem splitting and expand-migrate-contract green steps from `writing-plans`, allow untested commits on the refactor integration branch for modules awaiting a dependency's refactor result, and exempt convergence batch root-cause fixes from `fixing-bugs`'s single-defect-per-run restriction for independent failures.

## 1. Gate on the Written Review Report

Review report — an existing written architecture review, code audit, or issue report supplied or pointed to by the user that records concrete architectural flaws, module boundary defects, or file-and-line code defects in the target codebase.

- Before any codebase exploration, compatibility question, planning, or branch creation → you MUST verify that a written review report exists and read it in full.
- No written review report was provided, or the referenced path does not exist → you MUST refuse execution, ask the user to provide the written review report first, and end the round; you MUST NOT explore the codebase to improvise a report, run `code-auditing` unprompted, or cite `confirming-with-the-user` to inspect code instead of refusing.

## 2. Settle the Backward-Compatibility Policy

Compatibility policy — the user's explicit ruling between preserving backward compatibility on outward-facing contracts versus dropping backward compatibility for 100% architectural rationality and perfectionism.

- The work touches or reshapes any outward-facing contract (or runs a deep architecture refactoring) and the user has not explicitly stated the compatibility policy → you MUST confirm that decision under `confirming-with-the-user` before drafting the overhaul plan; when already stated (or when every report finding is strictly internal to existing contracts) → you MUST record and apply the policy without asking.
- Preparing or executing work under this skill → you MUST NOT detour into an unrequested build-speed or test-speed sub-project.

## 3. Produce the Holistic Overhaul Plan

Public-interface test — a test exercising an outward-facing interface that provides services to users or external callers (public SDK, CLI, HTTP/RPC endpoint, or exported library entrypoint).

Overhaul plan — a `work-state` artifact resolved per `using-omnipowers` with fallback `.omnipowers/plans/YYYY-MM-DD-<target>-overhaul.md` when the work spans multiple modules, dispatches subagents, or crosses rounds, or an inline plan in your reply when a single module finishes inline in one round, containing these four sections in order:

1. **Module mapping and finding assignment table** — every module (marking changed modules as `merge`, `split`, `rewrite`, `delete`, or `in-place fix` and unchanged modules as `unchanged`), inter-module dependencies, every in-scope report finding ID assigned to it, and its target one-line responsibility.
2. **Per-module contract changes** — exact target signatures, data types, invariants, error modes, and ordering constraints with zero placeholders (or `unchanged` for purely internal in-place fixes).
3. **Test plan and ownership map** — separately naming each module's own independent contract tests (tested against its contract using contract doubles for other modules, noting any module whose tests require another module's refactored result) and the integration tests (including existing public-interface tests), each module worker's exclusive writable paths, shared files reserved for the skeleton step, and any unconfirmed-root-cause findings deferred to convergence reproduction.
4. **Per-module action checklist** — concrete `- [ ]` implementation, contract-test, wiring, and legacy-removal items per module.

- Reshaping module boundaries or cross-module interfaces in the overhaul plan → you MUST apply `designing-deep-modules` and lock every cross-module signature verbatim; fixing localized single-module defects with sound boundaries → you MUST use `in-place fix` without unnecessary module splitting.
- Static inspection during planning cannot confirm a report item's root cause (an intermittent race, deadlock, or unlocated crash) → you MUST defer that item to convergence targeted reproduction under `fixing-bugs`, and MUST NOT schedule a speculative production patch for it.
- Target module boundaries, public contract changes, report-to-code discrepancies, or public-interface test classifications contain unconfirmed user-owned choices → you MUST confirm them under `confirming-with-the-user` before starting the skeleton step.

## 4. Build and Verify the Isolated Contract Skeleton

- Before parallel module work starts → you MUST run the skeleton step serially on the refactor integration branch, establishing module contracts, inter-module dependencies, which modules change and which do not, and all shared file edits (workspace manifests, top-level wiring, shared declarations).
- Isolating modules in the skeleton step → you MUST split each module's contract and implementation into separate packages (except `in-place fix` and `unchanged` modules) and make modules depend only on contract packages, never on another module's implementation package.
- Completing the skeleton step → you MUST build and verify the skeleton (compiling and typechecking for compiled or statically typed languages; skipping compilation for non-compiled languages with no static typechecker) before dispatching parallel module work.

## 5. Parallel Per-Module Implementation and Contract Testing

- Dispatching module overhaul work → read `@module-worker-brief.md` and apply it.
- Multiple modules own disjoint implementation packages on the refactor integration branch and the host provides subagents → you MUST dispatch one tracked subagent per module in parallel under `keeping-work-in-flight` in the current workspace, passing only that module's narrow context; when no subagents exist → you MUST execute the checklist module by module in the current session, loading only one module's owned files and consumed contract packages at a time.
- Implementing and testing a module → the worker MUST test the module independently against its contract using contract doubles for other modules, MUST reproduce any assigned confirmed-cause bug red first within the module's own tests under `fixing-bugs`, and MUST commit the module's own files on the refactor integration branch with explicit paths.
- A module's tests depend on another module's unfinished refactor result → the worker MAY commit the module untested on the refactor integration branch; once the depended-on module finishes, you MUST dispatch a new subagent on the same refactor integration branch to test and fix it.
- An edit conflict occurs between modules during parallel work → isolation failed; you MUST stop parallel work and return to Step 4 to repair physical isolation before resuming.
- Parallel work discovers that a locked contract must change → you MUST stop affected modules and return to Step 3 to update the plan and skeleton before reconciling affected modules.

## 6. Integration Convergence and Mainline Merge

- All per-module commits and dependency-waiting module tests are complete on the refactor integration branch → you MUST run the integration test suite on the refactor integration branch.
- The compatibility policy preserves backward compatibility → existing public-interface test assertions MUST remain unchanged, and failures in them MUST be fixed in production code.
- The compatibility policy preserves backward compatibility and a fixed defect lacked public-boundary coverage → you MAY append new regression test cases during convergence.
- The compatibility policy drops backward compatibility → you MAY update public-interface test call sites during convergence to match the approved contract changes and add tests for new or fixed public contract behavior.
- Updating public-interface tests during convergence → you MUST NOT weaken assertions, drop covered scenarios, or delete obsolete public-interface test files without explicit user confirmation under `confirming-with-the-user`.
- Unconfirmed-root-cause findings were deferred from Step 3 → you MUST reproduce each deferred finding red, confirm its root cause, and fix it under `fixing-bugs` before final sign-off.
- Integration tests fail → you MUST batch-fix root causes and sweep sibling defect sites under `fixing-bugs` until every integration test passes.
- Integration tests pass → only then you MUST complete `verification-before-completion`, `committing-work`, `code-auditing` (fixing any Critical or Important findings and updating or adding the commit before integration), and `finishing-a-development-branch` to merge the refactor integration branch into the mainline, in that order.

## Red Flags — STOP

| Thought | Command |
| --- | --- |
| "No review report was given; I'll inspect the code and draft the plan directly." | Stop; refuse execution immediately and ask for the written review report. |
| "I'll skip skeleton verification or keep contracts and implementations in the same package during parallel work." | Stop; split each module's contract and implementation into separate packages and verify the skeleton before parallel work. |
| "I'll create one worktree per module, or merge to mainline before integration tests pass." | Stop; run parallel modules on the refactor integration branch in the current workspace (worktree only when other work conflicts) and merge to mainline only after integration tests pass. |
| "Two parallel modules edited the same file, or a locked contract needs a quick tweak mid-flight." | Stop; an edit conflict means isolation failed (return to the skeleton step), and a contract change returns to the plan. |
| "Finding F6 is an unconfirmed intermittent deadlock, so I'll guess a lock patch during module work." | Stop; defer unconfirmed-root-cause items to convergence targeted reproduction under `fixing-bugs`. |
