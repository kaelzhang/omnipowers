# Dispatching Codex from Claude Code

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

<!-- Override record (Kael, 2026-10-24): this file and the detached-form rule in dispatch-mechanics.md were added at the user's explicit instruction, overriding the writing-skills requirement of a failing no-skill baseline; the Codex baseline control did not reproduce the detached launch. -->

Scope — a Claude Code agent launching `codex exec` as a subagent (`Codex round`).

## Launch & Workspace

- Launching N Codex rounds → you MUST issue N separate `Bash` calls with `run_in_background: true` whose command is `codex exec` directly, and MUST NOT wrap it in a loop, subshell, wrapper script, watcher, `nohup`, `disown`, or `setsid`; a resource-control prefix specified by the user or host that keeps the command a tracked call MAY precede `codex exec`:

```bash
codex exec -m <model> -c model_reasoning_effort=<effort> -s <sandbox> -C <workdir> -o <last-message-file> - < <brief-file>
```

- Constructing the command → stdin MUST come from `- < <brief-file>` or `</dev/null`, `-m` and `model_reasoning_effort` MUST follow the user's or host's instruction, `<workdir>` outside a trusted git repository MUST add `--skip-git-repo-check`, and concurrent rounds MUST use distinct `-o` and report paths.
- Concurrent rounds do not conflict → `-C` MUST point at the current workspace; when two rounds' work conflicts, `-C` MUST point at each conflicting round's dedicated worktree, bringing any target-branch updates or unmerged dependency branches into that worktree before dispatch (and MUST NOT merge unmerged dependency branches into the target branch early).

## Sandbox

- A round only reads → you SHOULD use `-s read-only`, escalating only when writes or restricted syscalls are needed; a round writes, builds, or tests → you SHOULD use `-s workspace-write`, escalating only when restricted syscalls or network access are needed.
- A round runs under `-s workspace-write` → its brief MUST instruct Codex to report `"cannot prove"` (never `0`) when `ps` or `sysctl` is denied.
- A round binds Unix sockets, starts observable daemons, counts processes, reads `sysctl`, or uses the network → you MUST use `-s danger-full-access` and state why in the brief; when `-s workspace-write` fails with `Operation not permitted`, you MUST NOT classify it as environmental before rerunning under `-s danger-full-access`.

## Brief Contract

- Writing a round's brief → the brief MUST state: (1) exact writable paths assigned by the caller's plan (including both production and test paths when assigned to the same module), keeping every other path off limits, stating the round MUST NOT weaken assertions, narrow inputs, or skip or delete existing tests, and requiring the round to stop and report when an unassigned file or an existing test looks wrong; (2) no branch changes, commits (except by `overhauling-codebase` module workers), pushes, or attribution trailers; (3) foreground-only build or test steps when authorized (no `&`, `nohup`, or poll loops), logging exact command, log path, and cwd if backgrounded by a tool; and (4) report path outside committable writable directories, requiring incomplete items to be reported and stating the round MUST NOT narrow scope silently.

## Results, Liveness & Concurrency

- Before the round's final exit notification → you MUST NOT read its result or touch its worktree; on exit → you MUST read its `-o` and report files (MUST NOT rely on harness stdout) and MUST verify claims per `verification-before-completion` (running decisive checks on the host when the sandbox lacked permissions, without blindly re-running checks already logged in the same environment).
- Checking Codex process liveness during a stall check → you MUST run `ps ax -o command=` matching `$1 ~ /codex$/` with no leading columns and no argument-string matching.
- Stopping a round → you MUST use `TaskStop` (MUST NOT use `kill` or `pkill`), report any surviving Codex process to the user by executable column and worktree path, inspect partial worktree edits before keeping or discarding, and MUST NOT run `git restore` or `git reset` on paths another round may be writing.
- Concurrent rounds in separate worktrees execute `cargo` commands → each worktree MUST set its own `CARGO_TARGET_DIR`.
- Two concurrent rounds touch overlapping paths or execute builds in the same package in the same workspace → you MUST NOT run them concurrently.
