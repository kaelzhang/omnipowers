---
name: keeping-work-in-flight
description: Use when launching background jobs or subagents, handling task returns, or running parallel work ("work in parallel") — you MUST use host-tracked dispatches whose completion wakes you and count running work before acting on returns
---

# Keeping Work In Flight

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
DISPATCH UNBLOCKED WORK FIRST — COUNT BEFORE YOU FINISH — ONLY A TRACKED CALL WAKES YOU
```

## The Dispatch Block

An agent, subagent, or background task returns, or a round is about to end → before starting serial local work or writing your reply, you MUST execute these four steps in order:

1. Count what is still running and inspect any wakeup-delivered status needed to identify newly unblocked work.
2. List every idle ownership scope with already-unblocked queued work (or, when the queue is empty and further work remains, check whether the next work splits into independent concurrent scopes).
3. Dispatch one host-tracked call per unblocked idle scope.
4. Read full reports in depth, run serial local work, or write your reply.

- Checking whether work splits into concurrent pieces or dispatching idle scopes → read `@fanning-out.md` and apply it.

## Tracked Dispatches — One Call Per Scope

- Starting work that outlives the call launching it → you MUST launch it in the form the host tracks as active work and whose completion wakes you, and MUST NOT background-and-poll, schedule a check-in timer, wait on a PID, or treat an untracked process as dispatched.
- Dispatching N concurrent units of work → you MUST issue N separate tracked calls, and MUST NOT background N processes inside one shell loop.
- Waiting on a task's result → that task MUST be the tracked call itself rather than a wrapper that exits early; starting a long-lived daemon with no completion result to await → it MUST outlive the shell that started it.
- Choosing a background form, closing a delegated run's stdin, or ending a process → read `@dispatch-mechanics.md` and apply it.
- Launching `codex exec` from a Claude Code agent → read `@codex-from-claude-code.md` and apply it.

## Continuation

- Further approved work remains beyond the current round → you MUST use the host's declared `continuation` mechanism; when no `continuation` mechanism is declared, you MUST record the next action in the host's `work-state` and end the round stated.
- Continuation carries out an objective the user already approved → you MUST NOT use it to proceed past a decision the user owns.

## Heartbeat

- Installing a periodic status heartbeat → you MAY report only running task count, idle scopes, last commit, and unpushed commit count.
- A periodic heartbeat is installed → it MUST NOT edit, commit, dispatch, or mutate state, and you MUST NOT treat it as replacing the Dispatch Block.

## Red Flags — STOP

| Thought | Command |
| --- | --- |
| "I'll read this full report and work locally first, then see what else to launch." | Count running work and dispatch already-unblocked idle scopes first. |
| "A shell loop backgrounding six jobs is quicker than six calls." | Issue six separate host-tracked calls. |
| "I'll background this build or schedule a timer to check whether it finished." | Launch it in the host-tracked form whose completion wakes you. |
| "These two tasks barely overlap." | Do not parallelize overlapping file or package scopes. |
| "I'll note the next step in my chat reply." | Use the host's `continuation` mechanism, or record it in `work-state`. |
| "The periodic heartbeat will catch it if I stall." | Run the Dispatch Block on every return and before ending a round. |
