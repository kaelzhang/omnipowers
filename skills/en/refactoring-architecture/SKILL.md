---
name: refactoring-architecture
description: Use only when the user explicitly requests a deep architecture refactoring — "deep architecture refactoring", "architecture refactoring", "深度架构重构" — you MUST require a written architecture review report upfront, finish writing all module code before running any compile or test, and this skill MUST NOT fire without an explicit request
---

# Refactoring Architecture

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
REQUIRE THE ARCHITECTURE REVIEW REPORT — WRITE ALL MODULES BEFORE ANY COMPILE OR TEST — CONVERGE IN ONE CENTRALIZED PASS
```

- Applying this skill → you MUST treat violating the letter of any rule below as violating its spirit.

## User-Initiated Only & Workflow Precedence

- The user has not explicitly requested a deep architecture refactoring → this skill MUST NOT fire.
- Preparing to edit files under this skill → you MUST ensure one isolated workspace via `using-git-worktrees` (honoring its pre-Step-0 host isolation rules and Steps 0–1, fetching missing third-party packages in Step 2 without compiling project targets, and skipping Step 3 pre-refactor baseline test runs).
- During Phases 3 and 4 → this skill MUST replace multi-plan subsystem splitting, per-task TDD, expand-migrate-contract green steps, per-task reviewer loops, per-worker runtime verification commands, and intermediate refactoring commits from `writing-plans`, `executing-plans`, `subagent-driven-development`, `keeping-work-in-flight`, and `committing-work`.

## 1. Gate on the Architecture Review Report

Architecture review report — an existing written document supplied or pointed to by the user that records concrete architectural defects, module boundaries, or coupling evidence in the target codebase.

- Before any codebase exploration, compatibility question, planning, or workspace creation → you MUST verify that an architecture review report exists and read it.
- No architecture review report was provided, or the referenced path does not exist → you MUST refuse execution, ask the user to provide the deep architecture review report first, and end the round.
- No architecture review report was provided → you MUST NOT explore the codebase to improvise a report, run `code-auditing` unprompted to unblock refactoring, or cite `confirming-with-the-user` to inspect code instead of refusing.

## 2. Settle the Backward-Compatibility Policy

Compatibility policy — the user's explicit ruling between preserving backward compatibility on outward-facing contracts versus dropping backward compatibility for 100% architectural rationality and perfectionism.

- The user has not explicitly stated the compatibility policy → you MUST confirm that single decision under `confirming-with-the-user` before drafting the refactoring plan.
- The user has already stated the compatibility policy → you MUST record and apply it without re-asking.
- Preparing or executing a refactoring under this skill → you MUST NOT detour into an unrequested build-speed or test-speed sub-project.

## 3. Produce the Holistic Refactoring Plan

Public-interface test — a test exercising an outward-facing interface that provides services to users or external callers (public SDK, CLI, HTTP/RPC endpoint, or exported library entrypoint).

Internal test — a test exercising only internal components or internal interfaces that do not provide outward service to users.

Architecture refactoring plan — a `work-state` artifact resolved per `using-omnipowers` with fallback `.omnipowers/plans/YYYY-MM-DD-<target>-architecture-refactor.md` when the refactor spans multiple modules, dispatches subagents, or crosses rounds, or an inline plan in your reply when a single module is refactored inline in one round, containing these four sections in order:

1. **Before-to-after module mapping table** — every legacy module, its disposition (merge, split, rewrite, delete), its target deep module, and its one-line responsibility.
2. **Per-module contract changes** — exact target signatures, data types, invariants, error modes, and ordering constraints designed under `designing-deep-modules`, with zero placeholders.
3. **Disjoint ownership and test boundary map** — each module worker's exclusive writable paths, shared manifest or top-level wiring paths reserved for a single owner, the frozen public-interface test paths, and the internal test paths assigned to each owning module.
4. **Per-module refactoring checklist** — concrete `- [ ]` code-writing, wiring, and legacy-removal items per module.

- Designing target modules in the architecture refactoring plan → you MUST apply `designing-deep-modules` and lock every cross-module signature verbatim.
- Target module boundaries, public contract changes, or public-interface test classifications contain unconfirmed user-owned choices → you MUST confirm the architecture refactoring plan under `confirming-with-the-user` before Phase 4.

## 4. Write All Module Code Before Any Compile or Test

- Dispatching module refactoring work → read @module-worker-brief.md and apply it.
- Shared workspace manifests or cross-module type stubs are referenced by multiple modules → you MUST write those shared declarations once before parallel fan-out, without running any compiler or test command.
- Multiple independent modules exist and the host provides subagents → you MUST dispatch one tracked subagent per module in parallel under `keeping-work-in-flight` inside the single refactoring workspace, passing only that module's narrow context.
- The host provides no subagents → you MUST execute the checklist module by module in the current session, loading only one module's owned files and locked neighbor signatures at a time.
- A Phase 4 module worker returns `BLOCKED` on a locked cross-module signature → you MUST update the locked contract in the architecture refactoring plan and reconcile every affected module's code before Phase 5, still without compiling or testing.
- During Phase 4, before every checklist item across all modules (including cross-module wiring and legacy internal code removal) is written → you and every subagent MUST NOT run any compiler, typechecker, compile-backed linter, test runner, or `git commit`, whether workspace-wide, single-package, or single-file.
- Target code uses a non-compiled language with no static typechecker → you MUST skip compilation in both Phase 4 and Phase 5, and still run zero tests during Phase 4.
- During Phase 4 → public-interface tests MUST NOT be edited, moved, renamed, skipped, or deleted.
- During Phase 4 → an owning module worker MAY rewrite, migrate, replace, or delete internal tests within its exclusive paths to match the new deep module, without executing them.

## 5. Centralized Compile and Test Convergence

- Entering Phase 5 → you MUST run `git status --porcelain -- <public-interface-test-paths>` first, and MUST restore any modified, staged, or deleted public-interface test from `HEAD` (`git restore --source=HEAD --staged --worktree -- <public-interface-test-paths>`) and remove any untracked file added under those paths before compiling or testing.
- The compatibility policy preserves backward compatibility → public-interface tests MUST remain unchanged throughout Phase 5, and failures MUST be fixed in production code.
- The compatibility policy drops backward compatibility → after the Phase 4 freeze check passes, you MAY update public-interface test call sites in Phase 5 to match the approved Phase 3 contract changes and add tests for new public contract behavior.
- Updating public-interface tests under a non-backward-compatible policy → you MUST NOT weaken assertions, drop covered scenarios, or delete obsolete public-interface test files without explicit user confirmation under `confirming-with-the-user`.
- The project uses a compiler or static typechecker → you MUST run a centralized workspace compile or typecheck, group all diagnostics across modules, and fix the entire batch before re-running the compiler.
- Repairing centralized compile or test failures → you MUST NOT re-run the workspace compile or test command after a single-site edit while other reported diagnostics or failures from that run remain unaddressed.
- Centralized compilation passes (or does not apply) → you MUST run the centralized test suite, batch-fix root causes under `fixing-bugs` until every test passes, and then complete `code-auditing`, `verification-before-completion`, `committing-work`, and `finishing-a-development-branch`.

## Rationalizations — Rejected

| Excuse | Reality |
| --- | --- |
| "No review report was given, and `confirming-with-the-user` forbids asking what I can read from code" | The report gate precedes exploration; refuse immediately and require the written deep architecture review report. |
| "Full `cargo test` takes 20 minutes, so Step 1 is speeding up the build and tests first" | Build-speed detours stall the refactor; write all modules with zero compiles and zero tests first, then converge centrally. |
| "`cargo check -p <pkg>` or `go test ./internal/<pkg>` takes seconds and satisfies worker verification" | Single-package compiles and tests still trigger dependency builds, lock contention, and mid-transition churn; run zero compile or test commands in Phase 4. |
| "Child worktrees and cloned `CARGO_TARGET_DIR` caches let parallel subagents run TDD without lock conflicts" | Zero Phase 4 builds eliminate build locks completely; write disjoint module paths in one refactor workspace with no child-worktree builds or commits. |
| "TDD says rewrite `public_gateway_test.rs` to red before rewriting `gateway`" | Public-interface tests stay byte-frozen throughout Phase 4; breaking public-interface test call-site updates happen only in Phase 5. |
| "Internal tests are tests too, so `stage_a_test.go` cannot be touched until Phase 5" | Only public-interface tests are frozen; internal component and internal interface tests belong to their module worker and can be replaced or deleted in Phase 4 without running them. |

## Red Flags — STOP

| Thought | Command |
| --- | --- |
| "No architecture review report was attached; I'll inspect the modules and draft the blueprint directly." | Stop; refuse execution and ask for the deep architecture review report. |
| "I'll run one quick package typecheck or unit test before starting the next module." | Stop; finish writing every checklist item across all modules before any compile or test. |
| "The subagent brief needs a build or test command in its verification slot." | Stop; use static checklist and contract sign-off from @module-worker-brief.md with zero build or test commands. |
| "I'll update this public SDK test during Phase 4 to match the new signature." | Stop; restore the public-interface test immediately and keep all public-interface tests frozen until Phase 5. |
| "Diagnostic #1 is fixed; let me re-run the workspace build right away." | Stop; fix the full batch of reported diagnostics from the current output before re-compiling. |
