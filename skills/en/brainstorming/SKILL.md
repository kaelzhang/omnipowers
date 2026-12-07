---
name: brainstorming
description: Use before building features, behavior changes, scaffolding, or refactors — you MUST state the goal and delivery criteria ("Ultimate Goal" and "Delivery Criteria") in one line and settle multi-option approaches, risks, or blockers before coding
---

# Brainstorming

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Scope & Pre-Build Gate

```
STATE THE GOAL AND ITS DELIVERY CRITERIA IN ONE LINE, OR SETTLE THEM FIRST
```

- `refactoring-architecture` is invoked → `refactoring-architecture` MUST govern pre-refactor gating and planning in place of this skill.
- Before writing code → you MUST be able to state, in one line, what the work achieves and the observable condition under which it is done, and MUST settle any unclear goal, delivery criteria, or user-owned technical approach decision under `confirming-with-the-user`.
- Goal, delivery criteria, and all user-owned decisions under `confirming-with-the-user` are settled → you MUST NOT ask for permission to start, a design review, plan sign-off, or any question `confirming-with-the-user` forbids asking.

## Technical Approach & Execution

- Choosing or recommending a technical approach → you MUST choose established domain practice fitting the project's existing paradigm and conventions, and MUST NOT pick an option merely for faster implementation, easier testing, or avoiding a conversation.
- A hard-to-reverse choice lacks an established pattern and you cannot verify current practice from loaded sources → you MUST verify it against an authoritative primary source under `researching` rather than relying on recall.
- Ordinary work in a settled domain concerns a question you can already answer → you MUST NOT spend time researching it.
- Before building → you MUST search the codebase by domain concept (not keyword alone) for existing capability, surface any contradiction with a recorded project decision rather than overriding it silently, and decompose requests spanning independent subsystems.
- Planning execution and delivering work → you MUST run independent scopes in parallel under `keeping-work-in-flight` and reuse standing evidence under `verification-before-completion`, and MUST NOT lower the goal, delivery criteria, or approach (stating any deliberate shortcut explicitly in the delivery message).
- The design defines a cross-subsystem or public module interface with non-obvious structural trade-offs → read `@design-it-twice.md` and apply it.
- Reasoning and research cannot settle a design question → you MAY answer it with a throwaway prototype under `prototyping`.

## Goal Record

Goal record — the settled goal, delivery criteria, and technical approach decisions, stored as a `design-docs` artifact resolved per `using-omnipowers` with fallback `docs/design/YYYY-MM-DD-<topic>.md`.

- The goal is clear without an aid and the work finishes in this round → you MUST NOT create a goal record file.
- Writing or building from a goal record → you MUST NOT pause for goal-record approval or re-review an already written goal record.
