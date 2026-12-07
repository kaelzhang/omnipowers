---
name: prototyping
description: Use when asked to prototype, spike, or mock up a throwaway experiment — testing a state model, data shape, or logic, or exploring a page or layout before committing to a design — you MUST write the design question down before any code and let the user deliver the verdict
---

# Prototyping

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Definitions & Branch Selection

Prototype — throwaway runnable code that answers one written design question.

Verdict — the user's observation from driving the prototype, delivered only by the user.

- Before writing any prototype code → you MUST write the design question in one or two sentences at the top of the prototype's entry file or in an adjacent file.
- The question concerns state, logic, transitions, data shape, or API feel → read `@logic-prototype.md` and apply it.
- The question concerns UI, layout, or information hierarchy → read `@ui-prototype.md` and apply it.
- The question leaves ambiguous which branch above applies → you MUST confirm with the user under `confirming-with-the-user` which question is being asked before building.

## Hygiene & Handover Rules

- Placing and wiring a prototype → you MUST put `prototype` in its path or filename near the target area (without creating a new top-level directory), omit polish/tests/abstractions beyond runnable minimums, print or render full relevant internal state after every action or variant switch, and provide a single run command (wired into the host task runner when one exists, or written next to the design question otherwise).
- Managing prototype state → you MUST keep state in memory (reset on restart) and MUST NOT connect the prototype to a real database or persistent store.
- The written design question is itself about persistence → you MAY touch persistence ONLY against a disposable scratch store whose name marks it as throwaway.
- Handing over a prototype → you MUST deliver the runnable artifact, its single run command or URL, and driving instructions, and MUST NOT declare the design question answered from your own run.

## Capture & Cleanup Protocol

Verdict record — the design question, user verdict, and rationale recorded in the active `design-docs` spec resolved per `using-omnipowers`, or in a `design-docs` artifact with fallback `docs/design/YYYY-MM-DD-<topic>-prototype.md` when no spec exists yet.

- The user delivers the verdict → you MUST write the verdict record, follow the host's declared `vcs` policy when archiving or discarding the throwaway prototype (committing to a named throwaway branch off the mainline only when host `vcs` policy permits), and revert all temporary prototype files and wiring out of working-branch pages and task runners.
