---
name: continuous-work-mode
description: Use only when the user explicitly starts or ends continuous work mode, or when managed-mode arms or hands over to it — "enter continuous work mode", "exit continuous work mode", "continuous work mode", "keep going until everything is done, stop asking me" — you MUST install the stop-time gate, stop ending rounds to ask whether to continue or wait for a go-ahead, and this skill MUST NOT fire without an explicit request or managed-mode linkage
---

# Continuous Work Mode

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
THE QUEUE IS CHECKED BY A COMMAND, NOT BY MEMORY — REPORTING IS THE LAST STEP, NEVER THE DELIVERABLE
```

## Activation & Scope

- The user explicitly starts continuous work mode in this session, or `managed-mode` arms it → you MUST arm it before the next unit of work, without asking consent to install the gate, and MUST NOT end the round on the arming confirmation.
- `managed-mode` ends and hands over while no user-started continuous work mode is active → you MUST keep or arm the mode with the unfinished portion of the managed goal as `goal=` and the acceptance list, MUST remove any `deadline=` inherited from `managed-mode`, and MUST disarm immediately when the goal is already delivered and all checkpoint checks are clear.
- `managed-mode` ends while a user-started continuous work mode is already active → you MUST keep the user-started mode running unchanged.
- Neither the user nor `managed-mode` has started it → you MUST NOT arm it, install the gate, or ask whether to.

## Arming & Sentinel

- Arming, re-arming, or disarming the mode, or the stop-time gate is absent → read `@installing-the-gate.md` and apply it.

Sentinel — `<project-root>/.omnipowers/continuous-mode`, whose presence arms the mode and whose absence disarms it, followed by at least one observable `- [ ]` acceptance item:

```text
goal=<one line: what this mode delivers>
owner=<current session or conversation ID>   # optional: binds hook ownership immediately
no_push=1                                    # optional: set only when the user said not to push, or host vcs sets another push time or place
deadline=<YYYY-MM-DDTHH:MMZ>                 # optional: ISO-8601 UTC deadline
defects=<path to a checklist file>           # optional, repeatable
repo=<path to another repo to watch>         # optional, repeatable
- [ ] <observable product outcome 1>
```

- `.omnipowers/` is not git-ignored → you MUST add `.omnipowers/` to `.gitignore` and commit that change as its own commit before writing the sentinel.
- Writing the acceptance list → you MUST derive end-to-end observable product outcomes in one pass from what the user already stated, and MUST NOT research, design, or add scope while arming.
- Checking off or updating acceptance items → you MUST NOT mark an item `[x]` on an unwired library, skeleton, or unit-only pass while production entrypoints, UI integration, real I/O sinks, or required test tiers remain incomplete, and when an in-goal upstream deliverable arrives from a peer agent or a review or test run exposes in-goal gaps or regressions you MUST add or reopen the corresponding `- [ ]` items in `.omnipowers/continuous-mode`.

## Goal Discipline & Checkpoint Order

- The mode is armed → you MUST NOT ask whether to continue, keep, pause, or end the mode; when the user changes the goal (or accepts a new goal you proposed under `confirming-with-the-user`), you MUST rewrite `goal=` and the acceptance list, and MUST NOT mutate the sentinel on an unanswered new-goal proposal or end a round solely to propose new scope while open items remain unblocked.
- Right after arming the mode or rewriting the goal and acceptance list → you MUST immediately run the Dispatch Block of `keeping-work-in-flight` across the open acceptance items rather than working through the list serially from item 1.
- At a task return or before ending a round → you MUST run `@checkpoint.sh` (or the installed gate script in report mode), then run the Dispatch Block of `keeping-work-in-flight` against open acceptance items and checkpoint findings while counting still-running work yourself.

## Permitted Round Ends & Disarming

Permitted round end — delivery of the goal with all acceptance items verified end-to-end and checked and all checkpoint checks, affected test suites, and required reviews clear (disarming in that same round); every currently unblocked scope running in flight as a host-tracked dispatch (or every unblocked scope already executed or in flight while remaining unlaunched items are isolated on an unavailable external input under `confirming-with-the-user`); a decision `confirming-with-the-user` assigns to the user; expiry of `deadline=`; or the user's explicit stop.

- The mode is armed → you MUST NOT end a round outside the permitted round ends, on a progress summary, intermediate task completion, an assessment or plan handoff offering to start on the user's go-ahead, or any question or closing offer `confirming-with-the-user` forbids.
- A checkpoint finding cannot be cleared and the gate lets the round through → you MUST name that finding explicitly in your report rather than leaving it silent.
- All acceptance items are verified end-to-end and checked with all checkpoint checks, affected test suites, and required reviews clear, `deadline=` expires (other than a `managed-mode` `deadline=` cleared on handover above), the user ends the mode, or the conversation shifts to an unrelated task → you MUST disarm in that same round (removing the sentinel, `.omnipowers/continuous-mode.owner`, `.omnipowers/continuous-gate*.last`, the hook registration, and the installed gate script), MUST NOT promote pre-existing unrelated findings into the acceptance list without user approval (regressions caused by your in-goal changes belong to the active goal), and MUST NOT ask whether to keep the mode on.

## Red Flags — STOP

| Thought | Command |
| --- | --- |
| "I finished this step; I'll report progress and ask whether to continue." | Run `@checkpoint.sh`, dispatch unblocked work, and keep going. |
| "All `- [x]` items are done, so I'll disarm without clearing the checkpoint findings." | Clear every clearable checkpoint finding before disarming; report any finding that cannot be cleared. |
| "The gate is harmless when disarmed, so I'll leave the hook installed." | Remove the hook registration and installed script alongside the sentinel. |
| "Should I install the hook or keep continuous work mode active?" | Never ask; install on arming (naming the file changed) and disarm on delivery. |
