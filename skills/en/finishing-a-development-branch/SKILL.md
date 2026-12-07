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

1. **Verify branch tree:** Ensure the project's completeness gate (tests, types, lint, build) has standing evidence on `<feature-branch>` under `verification-before-completion`; fix failures before integrating.
2. **Empty workbench:** Promote any durable decisions outliving the branch from `.omnipowers/` (or the host's workbench) into durable `design-docs` (committing any promoted files onto `<feature-branch>` under `committing-work`), then delete this branch's in-flight workbench files while preserving active session mode sentinels.
3. **Integrate (local merge or declared PR workflow):**
   - The host declares a PR workflow → when `managed-mode` is active without explicit user push authorization, you MUST record pushing and opening the PR as a deferred action under `managed-mode` and keep the verified worktree and branch intact; otherwise you MUST push the branch, open the PR without asking, and keep the worktree and branch intact while the PR remains unmerged.
   - No PR workflow is declared → when the completed work sits on detached `HEAD`, you MUST create `<feature-branch>` at `HEAD` before leaving its checkout; then you MUST `cd` to the target checkout, verify or check out `<target-branch>` when clean (preserving any foreign uncommitted files untouched and using a dedicated worktree on `<target-branch>` when the primary checkout sits dirty on another branch), and merge `<feature-branch>` using the host's merge style (resolving conflicts under `resolving-merge-conflicts`, never `--abort`).
4. **Skip duplicate full-suite runs on identical trees:**
   - The merged target `git rev-parse HEAD^{tree}` equals the verified `<feature-branch>^{tree}` (fast-forward merge) → standing evidence holds, and you MUST NOT re-run the completeness gate.
   - The merge created a new combined tree → you MUST run the completeness gate on the merged tree before removing any worktree or branch.
5. **Publish when applicable:** Push the target branch ONLY when the user explicitly requests pushing, or when the host's declared `vcs` policy requires pushing and `managed-mode` is not active (recording a deferred action under `managed-mode` instead when active, per `committing-work`); report any branch-protection rejection under `confirming-with-the-user`.
6. **Remove merged worktrees safely:** From the target checkout, for every worktree inside the worktree directory (`.worktrees/` or `worktrees/` or host-declared dir) that has its own commits, is an ancestor of `<target-branch>`, has clean `git status --porcelain`, and has no active process:

```bash
git worktree remove <path>
git branch -d <branch>
git worktree prune
```

- Removing worktrees or branches → you MUST NOT pass `--force` to `git worktree remove`, run `git branch -D`, or touch worktrees outside the worktree directory or failing any condition above.
- Finishing steps complete → you MUST report in this form:

```
Outcome: <Integrated <feature-branch> into <target-branch> at <commit> (<push status>) | Opened PR <url-or-id> for <feature-branch> -> <target-branch> | Deferred push/PR for <feature-branch> -> <target-branch> under managed-mode at <commit>>.
Verified: <check> (<reused fast-forward tree | ran on merged tree | verified on feature branch>).
Workbench: promoted <items>; deleted <items>.
Cleaned: removed <worktree/branch list>; kept <any retained worktree and reason>.
```
