---
name: using-git-worktrees
description: Use when two pieces of work conflict in one checkout, the current checkout holds unrelated dirty edits, or a worktree is requested — you MUST detect existing isolation first and set up a clean worktree without nested trees
---

# Using Git Worktrees

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
DETECT ISOLATION FIRST — ISOLATE ONLY WHEN NEEDED — SKIP REDUNDANT COLD REBUILDS
```

## When a New Worktree Is Needed

- No two pieces of work conflict in the current checkout and neither the host `isolation` policy nor the user requests a worktree (including parallel modules that are already architecturally isolated into separate packages) → you MUST work in the current checkout without creating a worktree.
- Two pieces of work conflict in the same checkout (including when other work conflicts with an active refactor), the current checkout holds unrelated uncommitted edits, or the host `isolation` declaration or user requests worktree isolation → you MUST ensure an isolated worktree through the steps below without asking permission.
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
- No native tool exists → you MUST resolve `LOCATION` in priority order (host/user-declared directory, existing `.worktrees` or `worktrees`, otherwise `.worktrees` at project root), verify any project-local `$LOCATION/` is git-ignored, and when not ignored add `$LOCATION/` to `.gitignore` in its own commit before creating the worktree:

```bash
git check-ignore -q "$LOCATION/" 2>/dev/null || { printf '%s/\n' "${LOCATION%/}" >> .gitignore && git add .gitignore && git commit -m "chore: ignore ${LOCATION%/}" -- .gitignore; }
git worktree add "$LOCATION/$BRANCH_NAME" -b "$BRANCH_NAME"
```

- A project-local `$LOCATION/` is not git-ignored → you MUST NOT create a worktree inside it.

- Sandbox permissions block `git worktree add` → you MUST inform the user and continue in the current checkout.

## Step 2 & Step 3 — Lightweight Setup, Baseline, and Return

- Entering a new worktree → you MUST install third-party dependencies only when missing for the target toolchain, and you MUST NOT trigger an unconditional full project compile (`cargo build`) before editing code.
- Establishing baseline state → you MUST reuse a known CI or current-session pass on the same commit when available, or run only the fast scoped tests covering the area you will touch (recording any pre-existing failure without stopping to ask).
- Isolated branch work is ready to land or before any handoff → you MUST integrate into the target branch and immediately remove the worktree via `finishing-a-development-branch`, and you MUST NOT let merged worktrees accumulate or defer merging to the handoff recipient.
