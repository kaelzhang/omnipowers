---
name: keeping-work-in-flight
description: Use when starting a long-running command, background job, or subagent, handling task returns, or running parallel work ("work in parallel") — you MUST use host-tracked dispatches whose completion wakes you, and MUST count running work and dispatch every unblocked idle scope
---

# Keeping Work In Flight

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
COUNT RUNNING WORK AND DISPATCH EVERY UNBLOCKED SCOPE — ONLY A TRACKED CALL WAKES YOU
```

## The Dispatch Block

An agent, subagent, or background task returns, or a round is about to end → you MUST:

1. Count what is still running.
2. List every idle ownership scope with unblocked queued work (or, when the queue is empty and further work remains, check whether the next work splits into independent concurrent scopes).
3. Dispatch one host-tracked call per unblocked idle scope.

- Checking whether work splits into concurrent pieces or dispatching idle scopes → read `@fanning-out.md` and apply it.

## Tracked Dispatches — One Call Per Scope

- Starting work that outlives the call launching it → you MUST launch it in the form the host tracks as active work and whose completion wakes you, and MUST NOT background-and-poll, wait on a PID, treat an untracked process as dispatched, or schedule a timed wake-up for any purpose other than the 15-minute stall check below.
- Dispatching N concurrent units of work → you MUST issue N separate tracked calls, and MUST NOT background N processes inside one shell loop.
- Waiting on a task's result → that task MUST be the tracked call itself rather than a wrapper that exits early; starting a long-lived daemon with no completion result to await → it MUST outlive the shell that started it.
- Choosing a background form, closing a delegated run's stdin, or ending a process → read `@dispatch-mechanics.md` and apply it.
- Launching `codex exec` from a Claude Code agent → read `@codex-from-claude-code.md` and apply it.

## Liveness & Stall Handling

Progress — any change since the last check in a task's log or output file, in its watched workspace files, or in CPU time used by the process or its children.

- Any background task is running → you MUST check every running task for progress every 15 minutes using the host's timed wake-up mechanism; when a task shows progress, you MUST keep waiting and MUST NOT interrupt the user.
- A task shows no progress on all three signals → you MUST NOT declare it stalled until you inspect the process state (process and child processes).
- A task you dispatched is confirmed stalled → you MUST capture the scene first (logs and where the process is stuck), then stop it, diagnose the cause, and rerun it; if the cause cannot be identified, you MAY rerun it once to test for a transient stall, and if it stalls again you MUST NOT rerun it further and MUST report it to the user.
- A process was started by another session or by the user → you MUST NOT stop or touch it.

## Continuation

- Further approved work remains beyond the current round → you MUST use the host's declared `continuation` mechanism; when no `continuation` mechanism is declared, you MUST record the next action in the host's `work-state` and end the round stated.
- Continuation carries out an objective the user already approved → you MUST NOT use it to proceed past a decision the user owns.

## Heartbeat

- A periodic status heartbeat is installed → it MUST NOT edit, commit, dispatch, or mutate state, and you MUST NOT treat it as replacing the Dispatch Block.

## Red Flags — STOP

| Thought | Command |
| --- | --- |
| "A shell loop backgrounding six jobs is quicker than six calls." | Issue six separate host-tracked calls. |
| "I'll background this build or schedule a timer to check whether it finished." | Launch it in the host-tracked form whose completion wakes you; use timed wake-ups only for the 15-minute stall check. |
| "These two tasks barely overlap." | Do not parallelize overlapping file or package scopes. |
| "I'll note the next step in my chat reply." | Use the host's `continuation` mechanism, or record it in `work-state`. |
| "The periodic heartbeat will catch it if I stall." | Run the Dispatch Block on every return and before ending a round. |
