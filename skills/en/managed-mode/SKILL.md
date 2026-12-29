---
name: managed-mode
description: Use only when the user explicitly starts or ends managed mode, or while .omnipowers/managed-mode is active or recorded managed rulings are being replayed — "enter managed mode", "enter managed mode for 4 hours", "exit managed mode", "managed mode" — you MUST decide every ruling through research and execute all in-goal phases directly without asking the user or stopping with a go-ahead offer, replay the record after exit, and this skill MUST NOT fire without an explicit request, active .omnipowers/managed-mode, or active ruling replay
---

# Managed Mode

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
DECIDE BY RESEARCH, NEVER BY ASKING — EVERY RULING IS RECORDED, THEN REPLAYED
```

## Activation & State

- The user explicitly starts managed mode in this session → you MUST enter it before the next unit of work; when the user has not requested it → you MUST NOT enter it or ask whether to.

Managed state — `<project-root>/.omnipowers/managed-mode`, whose presence keeps managed mode active:

```text
start=<output of `date -u +%Y-%m-%dT%H:%MZ` at entry>
deadline=<start plus user-stated duration, else plus 10 hours>
owner=<current session or conversation ID>
record=<resolved temporary path for the ruling record>
```

- Entering the mode → you MUST write `.omnipowers/managed-mode`, MUST load `continuous-work-mode` (when not already in context) and arm it (installing its stop-time gate per `continuous-work-mode` and passing the same `deadline=` into `.omnipowers/continuous-mode`) for the user's stated goal or active in-flight work, and MUST NOT end the round on the entry confirmation while unblocked work exists.
- Entering the mode → you MUST immediately assess whether anything during the run may require user assistance (credentials, permissions, or user-only information) and ask the user to provide it upfront; the clock starts when the user enters the mode, and after sending the request you MUST start unblocked work immediately and record anything awaiting user input as a deferred action.
- At every `continuous-work-mode` checkpoint → you MUST compare fresh `date -u` output against `deadline=` rather than relying on memory.

## Rulings, Deferred Actions & Scope

Ruling — any decision `confirming-with-the-user` assigns to the user.

- Managed mode is active → you MUST NOT ask the user for a ruling, append a conditional go-ahead offer waiting for the user's signal to start, or end a round waiting for either; instead you MUST research established industry practice under `researching` (using deep-research tooling when available), weigh it against verified project state, and decide by ranking long-term architecture, design elegance, and best practice above development cost (development cost MUST NOT decide a ruling).
- Managed mode is active and the user states a new requirement or pairs an assessment or technical review with a capability or change they want supported (without explicitly restricting the turn to read-only output) → you MUST include delivering that capability in the active managed goal (updating `goal=` and adding its observable outcomes in `.omnipowers/continuous-mode`), and MUST immediately (or right after any requested assessment or plan) decide any needed rulings by research (recording each as `M<n>`) and execute the unblocked implementation phases directly.
- Writing any document during managed mode (including the ruling record) → you MUST write it first to the temporary location (the host-declared `work-state` location resolved per `using-omnipowers`, fallback `.omnipowers/`) without asking, and MUST move it to its final location once the user confirms the corresponding ruling or delete it if rejected.
- An action `confirming-with-the-user` classifies as hard to undo or externally visible → you MUST NOT execute it while managed mode is active, MUST record it as a deferred action, and MUST continue via a reversible path when one exists.
- An external blocker (missing user-provided input, credentials, or environment access) cannot be resolved through research or local work → you MUST record it as a deferred action in the ruling record and continue any unblocked in-goal work.
- Work falls outside the active goal (including out-of-goal sites found by a `fixing-bugs` sweep) → you MUST NOT execute it, and MUST record it as a proposed goal.

## The Ruling Record

Ruling record — a temporary `work-state` artifact resolved per `using-omnipowers` (fallback `.omnipowers/YYYY-MM-DD-managed-rulings.md`), created when the first ruling, deferred action, or proposed goal is recorded:

```markdown
## M<n> — <the question the user would have been asked>
- kind: ruling | deferred action | proposed goal
- research: <primary sources, cited>
- options: <each option and its impact>
- chosen: <option> — why: <reason>
- scope: <touched paths and symbols, or "deferred">
- undo: <how to reverse it if the user rejects it>
```

- Deciding a ruling, deferring an action, or recording a proposed goal → you MUST write its entry before acting on it, and update `scope:` with the touched paths and symbols once applied.
- Managed mode ends with zero rulings, deferred actions, or proposed goals → you MUST NOT create a ruling record file, and MUST state inline on exit that zero rulings were recorded.

## Exiting & Replay

- Before `deadline=` has passed and without the user's explicit instruction to exit → you MUST NOT delete `.omnipowers/managed-mode`, exit the mode, or start replaying rulings while any in-goal capability lacks end-to-end production or UI wiring (including received peer-agent design or API deliverables), any substantive Critical or Important review finding or delivery blocker remains unfixed (unless blocked solely by missing external credentials or access recorded as a deferred action), any affected or regression test is unverified or failing, or the `continuous-work-mode` checkpoint reports any finding.
- `deadline=` has passed → you MUST finish and commit the step in hand, then exit; the user ends the mode, or `continuous-work-mode` disarms on verified end-to-end delivery → you MUST exit immediately.
- Exiting managed mode (for any exit condition) → you MUST delete `.omnipowers/managed-mode` and automatically enter `continuous-work-mode` for the remaining unfinished part of the managed goal (clearing any managed `deadline=` carried in its sentinel, preserving any user-started `continuous-work-mode` as-is, and letting it disarm immediately when the goal is already fully delivered), MUST finish any work that does not require the user first, and at the end of that round MUST replay recorded entries one by one under `confirming-with-the-user` (stating what changed and what reversing each costs, recording each answer in the ledger before presenting the next; or state inline that zero entries were recorded).
- The user rejects a recorded choice → you MUST reverse that ruling's code and config changes cleanly by targeted edits from its `scope:` (paths and symbols), without coupling rulings to git commits (commit granularity belongs to `committing-work` and host `vcs`), implement the user's choice, and re-verify.
- During replay, the user's reply approves or unlocks a deferred action, proposed goal, or next-phase scope (or settles the last replayed entry while approved unblocked work remains) → you MUST execute or dispatch every unblocked scope in that same round under `confirming-with-the-user` and `keeping-work-in-flight`, MUST keep or re-arm `continuous-work-mode` (installing its gate) when multi-step work remains, and MUST NOT end the round on the replay-recording confirmation or a next-step status summary while any unblocked scope remains unexecuted and undispatched.

## Red Flags — STOP

| Thought | Command |
| --- | --- |
| "This choice alters a schema, so I'll wait for the user." | Research, decide for architectural quality, record `M<n>`, and continue. |
| "Managed mode is not a trigger phrase of `continuous-work-mode`." | Entering managed mode arms `continuous-work-mode` automatically. |
| "The document path needs user confirmation first." | Write to the temporary `work-state` location (fallback `.omnipowers/`) and move it after user confirmation. |
| "The sweep found another module outside the goal; I'll fix it here." | Leave out-of-goal sites untouched and record them as `proposed goal`. |
| "The last step is deleting legacy tables or pushing a tag." | Defer irreversible or externally visible actions and record them. |
| "The technical review and phased plan are done; I'll say 'if you want me to start Phase 1 + Phase 2 during this 24h managed window, let me know'." | Add the phases to `.omnipowers/continuous-mode`, record `M<n>` rulings, and start implementing immediately. |
| "Core libraries pass unit tests with 20h left on `deadline=` and the user asked to review schemes after managed mode, so I'll exit now and ask Ruling 1/5 before wiring UI or fixing review delivery blockers." | Keep managed mode active: add the missing UI/production wiring, review fixes, and regression tests to `.omnipowers/continuous-mode` and finish them end-to-end before exiting. |
