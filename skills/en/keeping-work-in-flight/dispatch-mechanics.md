# Dispatch Mechanics

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Background Forms

- **Tracked background form** — the host's active-work background call that triggers a wake-up on exit.
- **Detached foreground form** — `(cmd &)` or `nohup cmd & disown` inside a foreground call, producing no wake-up.
- **Session-detached form** — a command such as `setsid cmd &` that detaches into a new session and reports completion early while the process keeps running.
- **Timed-out foreground call** — a foreground call that exceeded its wait window while retaining its task identity.

- Launching a subagent, delegated CLI run, or any work whose result you need → you MUST NOT use the detached foreground form or the session-detached form, and MUST NOT poll a running job.
- A foreground call exceeds its wait timeout → you MUST NOT assume the underlying command finished.

## Delegated CLI Runs & Process Termination

- A delegated CLI run inherits the caller's stdin → you MUST close stdin explicitly (`</dev/null` or redirected input file), and any report it produces MUST be written to an explicit file path rather than stdout.
- Terminating a process you started → you MUST target that single process and MUST verify afterward that only it exited; for a process you did not start → you MUST NOT terminate it before establishing what depends on it.
- Counting matching processes → you MUST exclude the search command itself, and MUST NOT act on a count that includes your own filter process.
