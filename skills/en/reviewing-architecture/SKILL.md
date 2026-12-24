---
name: reviewing-architecture
description: Use only when the user explicitly requests a whole-project deep architecture review — "deep architecture review", "deep architectural review" — you MUST inspect the entire architecture read-only across seven falsifiable lenses with exact code evidence and deliver a structured report, and this skill MUST NOT fire without an explicit request
---

# Reviewing Architecture

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
MAP THE WHOLE TOPOLOGY READ-ONLY — PROVE EVERY CLAIM WITH FILE:LINE EVIDENCE — FIRST PRINCIPLES, OCCAM & KISS VETO DOGMA
```

- Applying this skill → you MUST treat violating the letter of any rule below as violating its spirit.

## User-Initiated Only, Read-Only Boundary & Precedence

- The user has not explicitly requested a deep architecture review → this skill MUST NOT fire.
- Once this skill is invoked → it MUST replace `code-auditing` for the review, without appending generic code-smell catalog sections or diff-review dual summaries.
- Throughout this skill → you and every subagent MUST NOT create, edit, format, or delete any project source, test, or configuration file, and every dispatched subagent MUST NOT write any file (you write only the architecture review report and any workbench state required by an active session-governance skill).
- The user combines a deep architecture review request with an instruction to modify or fix code in the same round → you MUST complete the read-only architecture review report first and defer all code changes to a separate post-report step (`overhauling-codebase` or `brainstorming`), without offering an option to edit production files before the full architecture is reviewed.

## 1. Whole-Project Topology & Hotspot Cartography

Topology map — the repository's workspace manifests, physical directory and package ownership layout (vertical module boundaries versus cross-module files tangled in shared technical-layer directories), actual package or module import graph (including dependency cycles and high-fan-in/fan-out hubs), outward-facing entrypoints, core domain modules, shared utility dumping grounds, cross-module clone candidates, and test directory layout (per-module isolated tests versus cross-module integration suites).

- Unless the user has explicitly restricted inspection to named modules, before evaluating individual modules or issuing any finding → you MUST build the topology map across the whole project, reusing valid same-tree evidence already gathered in this session per `verification-before-completion`.
- Reviewing a multi-module codebase → you MUST NOT infer whole-project health from ad-hoc file sampling.
- The user restricts inspection to a single module while requesting a whole-project deep architecture review → before claiming whole-project coverage, you MUST flag the cross-module blind spots (dependency cycles, ubiquitous-language drift, cross-package clones, shared-file entanglement, test-layering gaps) under `confirming-with-the-user`, or scope the report title and verdict strictly to that single module.
- The topology map spans multiple independent subsystems or bounded contexts and the host provides subagents → you MUST dispatch parallel read-only subagents under `keeping-work-in-flight` (partitioned by subsystem plus one cross-cutting dependency, duplication, physical-isolation, and test-layering scan), requiring exact `file:line` evidence for every returned finding.

## 2. Seven Orthogonal Falsifiable Lenses & Anti-Dogma Precedence

- Evaluating any finding or recommendation → First Principles, Occam's Razor, and KISS MUST hold veto power over pattern dogma: you MUST NOT recommend adding interfaces, wrapper layers, repositories, domain services, or DTO mappers inside simple CRUD, glue, or utility modules that carry no complex domain invariants (this vetoes redundant horizontal layers within a module, never physical directory isolation between distinct modules).
- Conducting the review → you MUST evaluate all seven lenses below orthogonally, backing every `Fail` or `Concern` claim with exact `file:line` citations and marking any defect-free lens `Pass` without invented filler:
  1. **First Principles (`First Principles Thinking`)** — whether every service split, process hop, queue, cache, search index, lock service, and persistence hop is required by irreducible domain invariants and actual load or latency constraints rather than historical inertia or cargo-cult distributed architecture.
  2. **Occam's Razor (`Occam's Razor`)** — evaluated under `designing-deep-modules` (deletion test and two-adapter rule): single-implementation interfaces or ports, pass-through wrapper layers, multi-hop mirror structs (`Request → DTO → Command → Entity → PO`) copying identical fields, and speculative extension points with a single caller.
  3. **Simplicity (`KISS`)** — control-flow, state-machine, and cognitive directness inside surviving modules: reflection or macro dispatch hiding static calls, implicit global state or temporal call-order traps, boolean-flag branching matrices, and convoluted async or channel plumbing where direct synchronous flow suffices.
  4. **Domain-Driven Design (`DDD` — strategic boundaries & invariant cohesion)** — ubiquitous-language consistency across modules under `domain-modeling` (synonym split or overloaded God structs), bounded-context isolation (cyclic imports, cross-domain state intrusion, transport or ORM leakage into core domain rules), and business-invariant ownership inside cohesive domain types rather than anemic structs with validation scattered across callers.
  5. **Copy-Paste & Shotgun Duplication (`Copy & Paste`)** — verbatim or near-verbatim logic clones across files (citing every cloned location and line range) and shotgun-surgery structures where one rule change forces lockstep edits across layers or modules, while keeping incidental control-flow similarity across independent bounded contexts separate rather than coupling them into a shared `common` or `util` package.
  6. **Industry Best Practices** — system-level fitness for the project's language, runtime, and domain (verifying non-obvious standards via primary sources under `researching` and citing them inline in the architecture review report without creating a separate research file): error and cancellation/context propagation, concurrency and resource-lifecycle safety, trust and security boundaries, numeric/currency or data-integrity discipline, and contract-level testability without mocking a module's private internals.
  7. **Module Cohesion, Physical Isolation & Test Layering** — (a) **cohesion**: whether each module owns one cohesive responsibility and co-locates code changing together for one requirement rather than bundling unrelated domains or scattering one requirement's edits across technical-layer directories; (b) **physical source isolation**: in any multi-module codebase, whether each module owns an exclusive physical directory or package boundary without mixing multiple modules in shared handler, service, model, or query files, and crosses module boundaries only via explicit contracts rather than internal implementation files; (c) **physically isolated module tests**: whether each module has its own physically isolated tests runnable independently against its contract (with contract doubles for other modules where needed) without booting unrelated modules; and (d) **module vs. integration test separation**: whether per-module tests and cross-module integration tests (tests running multiple modules together) are separated in physical paths and test entrypoints.
- A project formatter, linter, or typechecker already enforces a syntax or style rule → you MUST NOT report that rule as an architectural finding.
- Evaluating architectural soundness → you MUST NOT treat 100% green static checks or mock-heavy layer unit tests as proof that the underlying layers or service hops are justified.

## 3. Report Delivery & Overhaul Handoff

Architecture review report — a `records` artifact resolved per `using-omnipowers` with fallback `.omnipowers/reviews/YYYY-MM-DD-architecture-review.md`, or an inline report in your reply when the target is a single-file project or the host filesystem is read-only.

- Writing the architecture review report → read `@report-template.md` and apply it.
- Recording findings in the architecture review report → you MUST assign each defect one stable `AR-<NN>` identifier in a single deduplicated ledger carrying severity, violated lenses, complete `file:line` evidence, root-cause status (`confirmed` or `needs-runtime-repro`), and module disposition (`merge`, `split`, `rewrite`, `delete`, or `in-place fix`) consumable directly by `overhauling-codebase`.
- The architecture review report has been written to a file → your chat reply MUST present only the report path, overall verdict, seven-lens verdict table, and `Critical` / `Important` `AR-<NN>` one-line summaries rather than pasting the full file body twice.

## Red Flags — STOP

| Thought | Command |
| --- | --- |
| "Time is tight, so I'll inspect one core package and issue a whole-project report." | Stop; build the whole-project topology map before reviewing modules (narrowing scope is allowed only when the user explicitly restricts it). |
| "While reviewing, I'll extract a shared helper in the source files to clean up this copy-paste." | Stop; keep the entire review 100% read-only on project files and defer edits to `overhauling-codebase` or `brainstorming`. |
| "This simple 40-line store lacks a Repository interface, ApplicationService, and DTOs — fail DDD." | Stop; First Principles, Occam's Razor, and KISS veto tactical ceremony on modules without complex domain invariants. |
| "Three unrelated bounded contexts each have a 12-line retry loop; recommend `pkg/common/pipeline`." | Stop; keep independent bounded contexts decoupled from incidental control-flow similarity. |
| "Linters, typechecks, and 8-layer mock unit tests are 100% green, so the architecture is sound." | Stop; evaluate every service, middleware, and layer against physical constraints and the deletion test. |
| "I'll use `code-auditing` and list each defect under spec compliance, code quality, seven lenses, and code smells." | Stop; apply `@report-template.md` and record each defect once under a single `AR-<NN>` entry. |
| "All handlers and SQL live in flat shared files and one green real-DB E2E suite covers everything, so physical isolation and test layering pass." | Stop; check each distinct module's exclusive physical directory, physically isolated per-module contract tests, and separation from cross-module integration tests. |
