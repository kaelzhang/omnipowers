---
name: resolving-merge-conflicts
description: Use when resolving conflicts in an in-progress git merge, rebase, or cherry-pick ("both modified", conflict markers) — you MUST resolve each hunk by source intent without inventing behavior
---

# Resolving Merge Conflicts

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
RESOLVE BY INTENT, NOT BY TEXT — NEVER INVENT BEHAVIOR IN A CONFLICT HUNK
```

Side orientation — in a `merge`, `"ours"` (`:2:`) is the current branch and `"theirs"` (`:3:`) is the branch being merged in; in a `rebase` or `cherry-pick`, `"ours"` (`:2:`) is the target branch and `"theirs"` (`:3:`) is the commit being replayed.

## 1. Survey & Per-Hunk Intent Archaeology

- Before resolving any hunk → you MUST establish the operation in progress, its stated goal, and its side orientation.
- A hunk is purely mechanical and self-evident from `:1:`, `:2:`, and `:3:` (lockfiles, non-overlapping import lists, version bumps) → you MAY resolve it directly from the three stages instead of inspecting commit history.
- Resolving a lockfile conflict → you MUST resolve the manifest file first and then regenerate the lockfile with the package manager.
- Resolving any semantic hunk → you MUST inspect each side's introducing commit message and diff and state in one sentence per side what that side intended before writing the resolution:

```bash
git log --merge --oneline -- <file>
git show :1:<file>                    # base (:2: ours, :3: theirs)
git blame <side> -- <file>
git show <commit>
```

## 2. Resolution Contract & Forbidden Shortcuts

- Both sides' intents can coexist in a hunk → the resolution MUST preserve both intents.
- Both sides' intents cannot coexist in a hunk → you MUST resolve in favor of the side serving the operation's stated goal and record the sacrificed intent, its introducing commit, and the rationale in the concluding commit message.
- Resolving any hunk → you MUST NOT invent behavior absent from both sides, and you MUST defer any newly discovered improvement to a separate follow-up commit after the operation finishes.
- Resolving any conflict → you MUST NOT blind-pick a side (`git checkout --ours` / `--theirs`, `-X ours` / `-X theirs`, or editor "accept all"), concatenate both sides to "keep everything", or choose by timestamp, diff size, or branch bias.

## 3. When the Operation Itself Looks Mistaken

- Conflicts are numerous, tedious, or hard → you MUST NOT run `--abort` on those grounds.
- Archaeology reveals the operation itself may be mistaken (wrong merge base or target branch, half-landed refactor, or already-merged branch) → you MAY abort ONLY after presenting the evidence, options (including continuing), impacts, and recommendation under `confirming-with-the-user` and receiving explicit user approval to abort.

## 4. Proportional Verification & Concluding the Operation

- Stepping through an intermediate conflicted commit in a multi-commit `rebase` or `cherry-pick` → you MUST verify zero conflict markers (`git diff --check`) and pass fast scoped checks on the conflicted module per step, deferring the full project gate until all commits finish replaying.
- Staging and concluding any merge, rebase, or cherry-pick step → you MUST follow `committing-work` (including its mid-operation commit rules for protecting unrelated working-tree entries).
- Completing the entire `merge`, `rebase`, or `cherry-pick` → you MUST verify zero conflict markers (`git diff --check` and empty `git grep -n "^<<<<<<<"`), confirm no `MERGE_HEAD`, `CHERRY_PICK_HEAD`, `rebase-merge`, or `rebase-apply` state remains, and (outside the refactor-only integration branch and pre-handoff merges that `finishing-a-development-branch` exempts) pass the host project's full build/typecheck, test, and lint gate under `verification-before-completion`, fixing any integration breakage rather than dismissing it as pre-existing.
