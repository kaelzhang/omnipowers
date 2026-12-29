# Skill Map — how the collection fits together

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

Skill map — an index of skill scopes, subordinate to each skill's own `SKILL.md`.

## The main flow — building something

```
brainstorming → writing-plans → keeping-work-in-flight → finishing-a-development-branch
```

- **brainstorming** — the pre-build gate on the goal, its delivery criteria, and its technical approach, and best-practice, efficient planning of how and in what order to build; yields pre-overhaul gating and planning to `overhauling-codebase` when invoked.
- **writing-plans** — conversion of a multi-module goal into a contract-level implementation plan and execution of written plans (dispatching tasks via `keeping-work-in-flight` and batching inline steps without unrequested check-ins).
- **finishing-a-development-branch** — integration and cleanup after work is done and verified: merge into the target branch without asking (reusing standing evidence on fast-forward merges), or open a PR under a host PR workflow, then remove every merged worktree; merge conflicts belong to `resolving-merge-conflicts`.
- **using-git-worktrees** — workspace isolation when two pieces of work conflict in one checkout, the checkout holds unrelated edits, or isolation is requested, skipping redundant cold rebuilds; excludes integration (`finishing-a-development-branch`).

## On-ramps — something is wrong

- **fixing-bugs** — reproduction, root-cause identification, correction, and a sweep of sites sharing the cause for a bug, crash, flaky test, regression, build problem, or performance problem; investigation depth loaded on demand.
- **resolving-merge-conflicts** — per-hunk intent reconstruction during an in-progress merge or rebase with conflict markers, without invented behavior.

## Design-time instruments

- **designing-deep-modules** — module and interface design criteria: depth, the deletion test, and the two-adapter rule; an instrument for design choices rather than a separate workflow.
- **prototyping** — a throwaway artifact answering a design question that requires running code, with a verdict delivered by the user; excludes a first draft of the feature.
- **researching** — investigation of a question using primary sources and per-claim citations (inline in the reply for single-round lookups, or a findings file for multi-source or decision-settling investigations); excludes design itself.
- **domain-modeling** — the project's language in a glossary (default `CONTEXT.md`) and gated ADRs, scoped to term drift and recorded decisions; merely reading the glossary is not this skill.

## Underneath everything — cross-cutting disciplines

- **confirming-with-the-user** — direct advancement of clear, unblocked work items and non-dependent sub-layers (including immediately after settling a ruling) without asking which to run, whether to start, or ending on a readiness status sync, and plain-language presentation of user-owned decisions one per message with full artifact text inline, labelled options, impacts, and recommendation (never via option pickers); owner of which decisions belong to the user and which questions or closers are never used.
- **verification-before-completion** — current-tree evidence and exit-code checks before every completion claim, reusing standing evidence and reading concise summaries instead of dumping full passing logs.
- **honoring-user-requirements** — standing and work requirement ledgers plus host entrypoint rules: read at session start and re-read on compaction or user correction, recorded verbatim before acting for every ruling, rule-bearing instruction, or multi-round work, and verified with evidence at task returns and before completion claims; appeals governed by `confirming-with-the-user`.
- **keeping-work-in-flight** — counting running work and dispatching one tracked call per idle ownership scope on multi-item start, on user or peer unlocking replies, at each agent return, and before round end, delegating unlocked scopes via subagents, and running periodic stall checks; owner of the independence gate for fan-out and continuation past the round once all unblocked scopes are running.
- **continuous-work-mode** — activation by the user's explicit request or `managed-mode` linkage of a stop-time command gate checking the queue before round end, with delivery only when every check is clean; mechanization of `keeping-work-in-flight`.
- **managed-mode** — explicit activation by the user of a time-boxed mode in which every ruling is decided through research instead of asked, recorded in temporary `work-state`, and replayed one by one after exit; arms `continuous-work-mode` and transitions into it on exit.
- **committing-work** — milestone commit formation as one coherent verified change with explicit paths and zero tool attribution, and pushing the working branch before round end; excludes integration (`finishing-a-development-branch`) and code judgment (`code-auditing`).
- **code-auditing** — independent milestone review before merge/PR/release or on explicit audit request, using scoped `merge-base..HEAD` diffs and concise actionable findings without multi-round checklist cold-starts.

## Crossing sessions

- **writing-handoffs** — an explicitly requested handoff document for resumption by an agent with no session context.

## Standalone

- **writing-skills** — test-first creation or editing of a skill.
- **writing-documentation** — durable repository Markdown documentation with one entrypoint per set, task-signal routing to exact files (yielding to the framework's navigation model on doc-framework sites), and updates in the same change; excludes skills (`writing-skills`), handoffs (`writing-handoffs`), and glossary or decision records (`domain-modeling`).
- **optimizing-context** — explicitly requested reduction of resident repository context, knowledge-base load, or model input volume, preserving every applicable rule and verbatim ruling and gating byte budgets and reachability; excludes live session compaction (`writing-handoffs`), cutting down one skill (`writing-skills`), and ordinary documentation edits (`writing-documentation`).
- **reviewing-architecture** — explicitly requested read-only whole-project deep architecture review across seven orthogonal falsifiable lenses (First Principles, Occam's Razor, KISS, anti-ceremony DDD boundaries and invariant cohesion, copy-paste and shotgun duplication, industry best practices, and module cohesion, physical isolation, and test layering), delivering one deduplicated `AR-<NN>` `records` report directly consumable by `overhauling-codebase`; excludes milestone diff or standards audits (`code-auditing`).
- **overhauling-codebase** — explicitly requested deep architecture refactoring or batch issue fixing gated on a written review report and an explicit backward-compatibility ruling, building and verifying an isolated contract skeleton serially, writing modules in parallel with each tested against its contract, then converging on integration tests on a refactor-only integration branch before merging to the mainline; excludes ordinary incremental plans (`writing-plans`) and everyday bug fixes (`fixing-bugs`).
