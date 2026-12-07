---
name: managed-mode
description: Use only when the user explicitly starts or ends managed mode — "enter managed mode", "enter managed mode for 4 hours", "exit managed mode", "managed mode" — you MUST decide every ruling yourself through research instead of asking, record it, replay the record after the mode ends, and this skill MUST NOT fire without an explicit request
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
record=<resolved target path for the ruling record>
```

- Entering the mode → you MUST write `.omnipowers/managed-mode` and MUST arm `continuous-work-mode` (passing the same `deadline=` into its sentinel) for the user's stated goal, or for the active task when none was stated.
- At every `continuous-work-mode` checkpoint → you MUST compare fresh `date -u` output against `deadline=` rather than relying on memory.

## Rulings, Deferred Actions & Scope

Ruling — any decision `confirming-with-the-user` assigns to the user.

- Managed mode is active → you MUST NOT ask the user for a ruling or end a round waiting for one; instead you MUST research established industry practice under `researching` (using deep-research tooling when available), weigh it against verified project state, and decide by ranking long-term architecture, design elegance, and best practice above development cost (development cost MUST NOT decide a ruling).
- A skill requires confirming an artifact location → you MUST use the location resolved by `using-omnipowers` (an existing unambiguous directory at step 3 first, else the skill's fallback at step 4) without asking, and MUST record it in the ruling record.
- An action `confirming-with-the-user` classifies as hard to undo or externally visible → you MUST NOT execute it while managed mode is active, MUST record it as a deferred action, and MUST continue via a reversible path when one exists.
- An external blocker (missing user-provided input, credentials, or environment access) cannot be resolved through research or local work → you MUST record it as a deferred action in the ruling record and continue any unblocked in-goal work.
- Work falls outside the active goal (including out-of-goal sites found by a `fixing-bugs` sweep) → you MUST NOT execute it, and MUST record it as a proposed goal.

## The Ruling Record

Ruling record — a `design-docs` artifact resolved per `using-omnipowers` (fallback `docs/design/YYYY-MM-DD-managed-rulings.md`), created when the first ruling, deferred action, or proposed goal is recorded:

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

- `deadline=` has passed → you MUST finish and commit the step in hand, start no new work, and exit; the user ends the mode, `continuous-work-mode` disarms on delivery, or all remaining in-goal work is blocked on recorded deferred actions with zero unblocked work left → you MUST exit immediately.
- Exiting → you MUST disarm `continuous-work-mode`, delete `.omnipowers/managed-mode`, and present all recorded entries in one consolidated summary table showing what changed and what reversing each item costs (or the one-line zero-entry statement when none were recorded) for the user to approve the batch or name IDs to reverse.
- The user rejects a recorded choice → you MUST reverse that ruling's code and config changes cleanly (using targeted edits, or `git revert` only when isolated in its own commit), implement the user's choice, and re-verify.

## Red Flags — STOP

| Thought | Command |
| --- | --- |
| "This choice alters a schema, so I'll wait for the user." | Research, decide for architectural quality, record `M<n>`, and continue. |
| "Managed mode is not a trigger phrase of `continuous-work-mode`." | Entering managed mode arms `continuous-work-mode` automatically. |
| "The `design-docs` path needs user confirmation first." | Resolve via `using-omnipowers` (step 3 existing dir first, else step 4 fallback) and record it. |
| "The sweep found another module outside the goal; I'll fix it here." | Leave out-of-goal sites untouched and record them as `proposed goal`. |
| "The last step is deleting legacy tables or pushing externally." | Defer irreversible or externally visible actions and record them. |
