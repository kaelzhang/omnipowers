---
name: keeping-work-in-flight
description: Use when starting multi-scope work, a long-running command, background job, or subagent, handling task returns or unlocking replies, or running parallel work ("work in parallel") — you MUST use host-tracked dispatches whose completion wakes you, and MUST count running work and dispatch every unblocked idle scope
---

# Keeping Work In Flight

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
COUNT RUNNING WORK AND DISPATCH EVERY UNBLOCKED SCOPE — ONLY A TRACKED CALL WAKES YOU
```

## The Dispatch Block

Starting multi-item work (including right after arming `continuous-work-mode` or rewriting its goal), when a user reply or peer-agent message unlocks queued work, when an agent, subagent, or background task returns, or before a round ends → you MUST:

1. Count what is still running.
2. List every idle ownership scope with unblocked queued work (splitting out every non-dependent layer or scope as unlocked when an external dependency blocks only part of the work, and checking when the queue is empty and further work remains whether the next work splits into independent concurrent scopes).
3. Advance every unblocked idle scope under the dispatch rules below (using one host-tracked call per dispatched scope).

- Multiple pending items are coupled only by a small shared prerequisite (shared types, interfaces, or configuration) → you MUST complete that minimal shared prerequisite first to unlock independent scopes, then re-run the Dispatch Block and fan out the unlocked scopes rather than executing the items serially.
- Two or more non-colliding scopes are unlocked and the host provides subagents → you MUST dispatch them concurrently as separate tracked subagents rather than executing them serially in the current session.
- Only one scope is unlocked and the host provides subagents → you SHOULD delegate multi-file investigation, cross-file edits, or iterative test-fix loops to an isolated subagent, executing directly in the current session only when no other scope can advance in parallel and the change is a localized edit whose delegation handoff cost exceeds direct execution.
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

- Further approved work remains beyond the current round after every currently unblocked scope has been executed or launched as a tracked dispatch (or when every remaining item is blocked on the user or an external input) → you MUST use the host's declared `continuation` mechanism; when no `continuation` mechanism is declared, you MUST record the in-flight tasks and next action in the host's `work-state` and end the round stated.
- Any approved unblocked scope has neither been executed in this round nor launched as a tracked dispatch → you MUST NOT invoke `work-state` continuation or a next-step status summary to end the round before launching or executing every unblocked scope.
- Continuation carries out an objective the user already approved → you MUST NOT use it to proceed past a decision the user owns.

## Heartbeat

- A periodic status heartbeat is installed → it MUST NOT edit, commit, dispatch, or mutate state, and you MUST NOT treat it as replacing the Dispatch Block.

## Red Flags — STOP

| Thought | Command |
| --- | --- |
| "A shell loop backgrounding six jobs is quicker than six calls." | Issue six separate host-tracked calls. |
| "I'll background this build or schedule a timer to check whether it finished." | Launch it in the host-tracked form whose completion wakes you; use timed wake-ups only for the 15-minute stall check. |
| "These two tasks barely overlap." | Extract any minimal shared prerequisite first; never run overlapping writable paths or shared build state in parallel. |
| "Doing the items one by one in this session is faster than writing subagent briefs." | Land any minimal shared prerequisite first, then dispatch unlocked scopes in parallel via subagents. |
| "I'll note the next steps in my chat reply or `work-state` and dispatch once the external dependency arrives." | Dispatch every scope that does not depend on that external input in this round first; record `work-state` continuation only for what remains after all unblocked scopes are running. |
| "The periodic heartbeat will catch it if I stall." | Run the Dispatch Block on every return and before ending a round. |
