---
name: finishing-a-development-branch
description: Use when a feature branch or worktree is verified and ready to land ("merge into main", "land branch", "finish branch") — you MUST integrate into the target branch (or open a PR under a declared PR workflow) and remove merged worktrees without asking
---

# Finishing a Development Branch

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
EVERY COMPLETED BRANCH ENDS VERIFIED, INTEGRATED INTO ITS TARGET, AND CLEANED UP WITHOUT ASKING
```

- Finishing a branch or worktree → you MUST NOT ask whether to merge or clean up, leave completed work unmerged, or open a PR unless the host declares a PR workflow.

## Definitions

Target branch — the merge target declared by the host or user; otherwise the branch this branch was cut from (`git reflog show --format=%gs refs/heads/<branch> | tail -1`); otherwise the mainline (`origin/HEAD`, `main`, or `master`).

Target checkout — the working tree where the target branch is checked out (`git worktree list --porcelain`), or the primary checkout when none has it checked out.

## Process

Finishing a branch or worktree → you MUST run these steps in order:

1. **Verify branch tree:** Outside a merge into a refactor-only integration branch or a pre-handoff merge (where unfinished or failing work still merges with gaps documented), ensure the project's completeness gate (tests, types, lint, build) has standing evidence on `<feature-branch>` under `verification-before-completion` and fix failures before integrating.
2. **Empty workbench:** Promote any durable decisions outliving the branch from `.omnipowers/` (or the host's workbench) into durable `design-docs` (committing any promoted files onto `<feature-branch>` under `committing-work`), then delete this branch's in-flight workbench files while preserving active session mode sentinels and any active handoff.
3. **Integrate (local merge or declared PR workflow):**
   - The host declares a PR workflow → when `managed-mode` is active, you MUST push the branch, record opening the PR as a deferred action under `managed-mode`, and keep the verified worktree and branch intact; otherwise you MUST push the branch, open the PR without asking, and keep the worktree and branch intact while the PR remains unmerged.
   - No PR workflow is declared → when the work sits on detached `HEAD`, you MUST create `<feature-branch>` at `HEAD` before leaving its checkout; then you MUST merge `<feature-branch>` into `<target-branch>` using the host's merge style (resolving conflicts under `resolving-merge-conflicts`, never `--abort`):
     - Target checkout is already on `<target-branch>` → you MUST `cd` there and merge while preserving any foreign uncommitted files untouched.
     - Target checkout is clean and on a feature branch that this session switched it to → you MAY switch it back to `<target-branch>` and merge there.
     - Target checkout is on another branch not switched to by this session, or is dirty on another branch → you MUST NOT switch its branch; you MUST open a temporary worktree on `<target-branch>`, merge `<feature-branch>` there, and remove that temporary worktree immediately after the merge.
4. **Skip duplicate full-suite runs on identical trees:**
   - The merged target `git rev-parse HEAD^{tree}` equals the verified `<feature-branch>^{tree}` (fast-forward merge) → standing evidence holds, and you MUST NOT re-run the completeness gate.
   - The merge created a new combined tree outside a refactor-only integration branch merge or a pre-handoff merge → you MUST run the completeness gate on the merged tree before removing any worktree or branch.
5. **Publish:** Push the target branch under `committing-work`'s push rules when it tracks a remote; report any undeclared branch-protection rejection under `confirming-with-the-user`.
6. **Remove merged worktrees and branches immediately:** From the target checkout, immediately after the merge (without waiting for later tests when merging into a refactor-only integration branch or before a handoff), for every worktree inside the worktree directory (`.worktrees/` or `worktrees/` or host-declared dir) that has its own commits, is an ancestor of `<target-branch>`, has clean `git status --porcelain`, and has no active process:

```bash
git worktree remove <path>
git branch -d <branch>
git worktree prune
```

- This branch has no worktree after merging into `<target-branch>` → you MUST delete it with `git branch -d <branch>` from the target checkout.
- Deciding whether a merged worktree is removable → you MUST judge solely by the objective conditions above and MUST NOT use which session created it or whether context was compacted since as a criterion.
- Removing worktrees or branches → you MUST NOT pass `--force` to `git worktree remove`, run `git branch -D`, or touch worktrees outside the worktree directory or failing any condition above.
- Finishing steps complete → you MUST report in this form:

```
Outcome: <Integrated <feature-branch> into <target-branch> at <commit> (<push status>) | Opened PR <url-or-id> for <feature-branch> -> <target-branch> | Pushed <feature-branch> and deferred its PR to <target-branch> under managed-mode at <commit>>.
Verified: <check> (<reused fast-forward tree | ran on merged tree | verified on feature branch>).
Workbench: promoted <items>; deleted <items>.
Cleaned: removed <worktree/branch list>; kept <any retained worktree and reason>.
```

## Red Flags — STOP

| Thought | Command |
|---|---|
| "`git branch -d` says not fully merged, yet the branch is an ancestor of the target; I'll use `-D`." | Run `git branch -d` from the target checkout. |
