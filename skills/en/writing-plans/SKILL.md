---
name: writing-plans
description: Use when asked to write an implementation plan ("write a plan", "implementation plan", "plan this out"), decomposing a multi-module build, or executing a written plan file — you MUST lock exact paths, module contracts, and acceptance checks with zero placeholders
---

# Writing Plans

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## When a Plan File Exists

Plan — a `work-state` artifact resolved per `using-omnipowers` with fallback `.omnipowers/plans/YYYY-MM-DD-<feature-name>.md`.

- `overhauling-codebase` is active → you MUST follow `overhauling-codebase` for the overhaul blueprint and execution phases instead of this skill.
- The work fits one cohesive module in the current round and the user did not ask for a plan file → you MUST NOT create a plan file; state the target paths and verification inline and build directly.
- The work spans multiple modules, fans out in parallel, or the user asks for a plan → you MUST write the plan before editing production code, reusing the host's existing plan document when one exists.
- The spec covers multiple unrelated subsystems → you MUST split it into one self-contained plan per subsystem and state the split to the user.

## Iron Law — Contract-Level Zero Placeholders

```
LOCK EXACT PATHS, MODULE CONTRACTS, AND ACCEPTANCE CHECKS — NEVER PRE-WRITE FUNCTION BODIES TWICE
```

- Defining each task → the task MUST represent one cohesive module or vertical slice that fits one context window and ends with a testable deliverable.
- Writing each task → it MUST declare `Blocked by:` (task numbers or `none`), exact `Create` / `Modify` / `Test` paths, exact `Consumes` and `Produces` signatures and invariants, concrete acceptance behaviors, and the host's scoped verification command.
- Writing a plan → you MUST NOT leave placeholders ("TBD", "TODO", "add validation", vague paths, or undefined cross-task types), and you MUST NOT pre-write full implementation function bodies or duplicate boilerplate across tasks.
- You cannot state an exact signature, path, or command → you MUST inspect the codebase to resolve the unknown before saving the plan.
- External callers cannot upgrade atomically and old and new public forms have to coexist across staged releases → read `@wide-refactors.md` and apply it.
- All call sites live inside the repository and can change in one milestone → you MUST NOT load the staged-coexistence refactor guide.

## File Structure

- Before defining any task → you MUST map out which files will be created or modified and what each is responsible for.
- For each file → the file MUST have one clear responsibility, with well-defined boundaries and interfaces.
- File-size limits — the rule owned by `committing-work`.
- Files change together → they MUST live together.
- When splitting files → you MUST split by responsibility, not by technical layer.
- When planning in an existing codebase → you MUST follow established patterns.
- The existing codebase uses large files → you MUST NOT unilaterally restructure it.
- A file you are already modifying has grown unwieldy → you MAY include a split for it in the plan.

## Plan Template

Writing a plan file → it MUST use this structure:

```markdown
# [Feature Name] Implementation Plan

**Goal:** [One sentence stating what this builds and its observable delivery criteria]
**Architecture:** [2-3 sentences on module boundaries and data/control flow]
**Global Constraints:** [Exact version floors, dependency limits, naming rules, or invariants copied verbatim from the spec]

---

### Task N: [Module or Vertical Slice Name]

**Blocked by:** [task numbers, or `none`]

**Files:**
- Create: `exact/path/to/module.ext`
- Modify: `exact/path/to/existing.ext`
- Test: `tests/exact/path/to/module_test.ext`

**Contracts:**
- Consumes: [exact upstream types/functions used]
- Produces: [exact exported types, function signatures, error modes, and invariants]

**Acceptance & Verification:**
- [ ] Implement the contract above and cover these behaviors in tests: [concrete cases & assertions]
- [ ] Run scoped verification: `<exact host test/typecheck command for this module>`
```

## Pre-Execution Self-Check

- Finishing a plan draft → you MUST verify inline that every spec requirement maps to a task, zero placeholder phrases remain, and every `Consumes` signature matches an earlier task's `Produces` signature.

## Executing a Written Plan

- Finishing a plan in the current session when the user did not restrict the turn to planning only → you MUST immediately advance every unblocked task whose user-owned decisions under `confirming-with-the-user` are settled (resolving any unsettled decision or blocker under `confirming-with-the-user`, or `managed-mode` when active) rather than ending the round for plan approval or appending a passive go-ahead offer.
- Starting execution of a plan not written in the current session → you MUST read it once for contradictions or broken codebase assumptions, and confirm any substantive conflict under `confirming-with-the-user` before editing code.
- Advancing tasks in the plan → you MUST run the Dispatch Block of `keeping-work-in-flight` (extracting minimal shared prerequisites, fanning out or delegating unlocked scopes via subagents, and executing any current-session work in continuous batches without stopping for unrequested progress check-ins).
- Implementing tasks within the agreed contracts → you MAY coalesce adjacent mechanical edits before running verification.
- Executing tasks → you MUST use scoped module checks during iteration and defer full-suite regression, code review, and commits to coherent milestone completion.
- A check fails during execution → you MUST diagnose and fix the defect under `fixing-bugs`, escalating under `confirming-with-the-user` only when a broken plan contract or external blocker prevents progress.
- Every task in the plan is implemented → you MUST run the milestone end-gate under `verification-before-completion`.
