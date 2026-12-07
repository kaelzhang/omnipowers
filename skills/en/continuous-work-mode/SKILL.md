---
name: continuous-work-mode
description: Use only when the user explicitly starts or ends continuous work mode — "enter continuous work mode", "exit continuous work mode", "continuous work mode", "keep going until everything is done, stop asking me" — you MUST install the stop-time gate, stop ending rounds to ask whether to continue, and this skill MUST NOT fire without an explicit request
---

# Continuous Work Mode

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
THE QUEUE IS CHECKED BY A COMMAND, NOT BY MEMORY — REPORTING IS THE LAST STEP, NEVER THE DELIVERABLE
```

## Activation & Scope

- The user explicitly starts continuous work mode in this session, or `managed-mode` arms it → you MUST arm it before the next unit of work, without asking consent to install the gate, and MUST NOT end the round on the arming confirmation.
- Neither the user nor `managed-mode` has started it → you MUST NOT arm it, install the gate, or ask whether to.

## Arming & Sentinel

- The stop-time gate is absent → read `@installing-the-gate.md` and apply it.

Sentinel — `<project-root>/.omnipowers/continuous-mode`, whose presence arms the mode and whose absence disarms it, followed by at least one observable `- [ ]` acceptance item:

```text
goal=<one line: what this mode delivers>
base=<commit SHA the mode starts from>
require_push=1                               # optional: set only when user requires pushing, or host vcs requires pushing outside managed-mode
deadline=<YYYY-MM-DDTHH:MMZ>                 # optional: ISO-8601 UTC deadline
defects=<path to a checklist file>           # optional, repeatable
repo=<path to another repo to watch>         # optional, repeatable
- [ ] <observable product outcome 1>
```

- `.omnipowers/` is not git-ignored → you MUST add `.omnipowers/` to `<git-common-dir>/info/exclude` (via `git rev-parse --git-common-dir`) before writing the sentinel, and MUST NOT modify tracked `.gitignore`.
- Writing the acceptance list → you MUST derive observable product outcomes in one pass from what the user already stated, MUST NOT research, design, or add scope while arming, and MUST check each item off as it lands.

## Goal Discipline & Checkpoint Order

- The mode is armed → you MUST NOT ask whether to continue, keep, pause, or end the mode; when the user changes the goal (or accepts a new goal you proposed under `confirming-with-the-user`), you MUST rewrite `goal=` and the acceptance list, and MUST NOT mutate the sentinel on an unanswered proposal or end a round solely to propose new scope while open items remain unblocked.
- At a task return or before ending a round, before reading returned reports in depth or writing your reply → you MUST run `@checkpoint.sh` (or the installed gate script in report mode) first, then run the Dispatch Block of `keeping-work-in-flight` against open acceptance items and checkpoint findings while counting still-running work yourself.

## Permitted Round Ends & Disarming

Permitted round end — delivery of the goal with all acceptance items checked (disarming in that same round and reporting any remaining non-goal checkpoint items as follow-up); a decision `confirming-with-the-user` assigns to the user; `managed-mode` exiting; expiry of `deadline=`; or the user's explicit stop.

- The mode is armed → you MUST NOT end a round outside the permitted round ends, on a progress summary or intermediate task completion, or to ask any question `confirming-with-the-user` forbids asking.
- A checkpoint finding cannot be cleared and the gate lets the round through → you MUST name that finding explicitly in your report rather than leaving it silent.
- All acceptance items are checked, `deadline=` expires, the user ends the mode, `managed-mode` exits, or the conversation shifts to an unrelated task → you MUST disarm in that same round (removing the sentinel, `.omnipowers/continuous-mode.owner`, `.omnipowers/continuous-gate*.last`, the hook registration, and the installed gate script), MUST NOT promote non-goal checkpoint findings into the acceptance list without user approval, and MUST NOT ask whether to keep the mode on.

## Red Flags — STOP

| Thought | Command |
| --- | --- |
| "I finished this step; I'll report progress and ask whether to continue." | Run `@checkpoint.sh`, dispatch unblocked work, and keep going. |
| "`.omnipowers/` isn't ignored, so I'll add it to `.gitignore`." | Add `.omnipowers/` to `<git-common-dir>/info/exclude`; leave tracked `.gitignore` untouched. |
| "All `- [x]` items are done, but the checkpoint lists extra follow-up warnings." | Disarm in this round and report the non-goal items as follow-up. |
| "The gate is harmless when disarmed, so I'll leave the hook installed." | Remove the hook registration and installed script alongside the sentinel. |
| "Should I install the hook or keep continuous work mode active?" | Never ask; install on arming (naming the file changed) and disarm on delivery. |
