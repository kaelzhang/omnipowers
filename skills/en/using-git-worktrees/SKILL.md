---
name: using-git-worktrees
description: Use when parallel agents edit one repo, a deep refactor needs workspace isolation, the current checkout holds unrelated dirty edits, or a worktree is requested — you MUST detect existing isolation first and set up a clean worktree without nested trees
---

# Using Git Worktrees

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
DETECT ISOLATION FIRST — ISOLATE ONLY WHEN NEEDED — SKIP REDUNDANT COLD REBUILDS
```

## When a New Worktree Is Needed

- Single-agent work runs on a clean checkout with no competing edits and neither the host `isolation` policy nor the user requests a worktree → you MAY work directly on a feature branch without creating a worktree.
- Parallel agents write to the repository, `refactoring-architecture` runs, the current checkout holds unrelated uncommitted edits, or the host `isolation` declaration or user requests worktree isolation → you MUST ensure an isolated worktree through the steps below without asking permission.
- The host declares an `isolation` unit or mainline-only paths → you MUST honor that unit and read or write mainline-only paths in the main checkout rather than copying them into a worktree.

## Step 0 — Detect Existing Isolation

Before creating any worktree → you MUST inspect the active checkout:

```bash
GIT_DIR=$(cd "$(git rev-parse --git-dir)" 2>/dev/null && pwd -P)
GIT_COMMON=$(cd "$(git rev-parse --git-common-dir)" 2>/dev/null && pwd -P)
BRANCH=$(git branch --show-current)
```

- `GIT_DIR != GIT_COMMON` (already inside a linked worktree) → you MUST NOT create a nested worktree; proceed directly to Step 2.

## Step 1 — Create the Worktree (Native First, Git Fallback Second)

- The host offers a native worktree tool or flag → you MUST use it instead of `git worktree add`.
- No native tool exists → you MUST resolve `LOCATION` in priority order (host/user-declared directory, existing `.worktrees` or `worktrees`, otherwise `.worktrees` at project root), ensure any project-local `$LOCATION/` is git-ignored by recording `$LOCATION/` in `$(git rev-parse --git-common-dir)/info/exclude` when not already ignored, and create the worktree:

```bash
git check-ignore -q "$LOCATION/" 2>/dev/null || printf '%s/\n' "${LOCATION%/}" >> "$(git rev-parse --git-common-dir)/info/exclude"
git worktree add "$LOCATION/$BRANCH_NAME" -b "$BRANCH_NAME"
```

- Ensuring `$LOCATION/` is ignored → you MUST NOT commit `.gitignore` onto the current checkout before creating the worktree (commit `.gitignore` inside the new feature branch only when the host `vcs` policy requests tracking it).

- Sandbox permissions block `git worktree add` → you MUST inform the user and continue in the current checkout.

## Step 2 & Step 3 — Lightweight Setup, Baseline, and Return

- Entering a new worktree → you MUST install third-party dependencies only when missing for the target toolchain, and you MUST NOT trigger an unconditional full project compile (`cargo build`) before editing code.
- Establishing baseline state (outside `refactoring-architecture`, which skips pre-refactor baseline tests until Phase 5) → you MUST reuse a known CI or current-session pass on the same commit when available, or run only the fast scoped tests covering the area you will touch (recording any pre-existing failure without stopping to ask).
- Isolated branch work is complete and verified → you MUST integrate and clean up the worktree via `finishing-a-development-branch` (mid-flight handoffs before completion record the active worktree path in `writing-handoffs`).
