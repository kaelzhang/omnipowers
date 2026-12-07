---
name: committing-work
description: Use when staging or committing changes ("commit", "git commit", "commit changes") — you MUST form one coherent verified commit with explicit paths and zero tool attribution, and you MUST NOT commit or push unprompted after every intermediate edit
---

# Committing Work

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
EVERY COMMIT IS ONE COHERENT VERIFIED CHANGE, STAGED AND COMMITTED BY EXPLICIT PATHS
```

## When to Commit and Push

- Multi-step implementation or debugging is still in flight → you MUST NOT create intermediate micro-commits after every small edit.
- A coherent milestone is complete and verified, or the user asks to commit → you MUST form the commit under this skill, yielding to the host's declared `vcs` policy when present.
- Unless the user explicitly asks to push, or `managed-mode` is not active and either the host's declared `vcs` policy requires pushing or `finishing-a-development-branch` pushes a feature branch to open a PR under a declared host PR workflow → you MUST NOT run `git push`, and you MUST keep commits local and report the local commits.

## 1. Coherent Unit & Explicit Staging

- Forming a commit → it MUST represent one coherent logical change, keeping tests, docs, and config with the implementation they complete.
- Pure mechanical sweeps (renames, formatting, lockfile refreshes) can be verified on their own → they MUST be committed separately from behavior changes.
- Forming a commit → you MUST NOT include unrelated changes or pre-existing dirty files.
- Staging files → you MUST stage explicit paths.
- Separating changes within a file or staging a directory wholly owned by the commit → you MAY use `git add -p` or `git add <directory>`.
- Staging or committing → you MUST NOT run `git add -A`, `git add --all`, `git add .`, `git add :/`, `git add -u`, `git add --update`, or `git commit -a` / `-am`.

## 2. Pre-Commit Inspection & Coherence Check

- Before committing → you MUST inspect `git status --short` and `git diff --cached -- <paths>`.
- Staged diffs contain secrets, credentials, build outputs, generated caches, logs, coverage artifacts, or OS/editor metadata → you MUST NOT commit them, and any new generator's ignore rule MUST land in the same commit or earlier.
- The host enforces file-length limits or pre-commit checks → you MUST satisfy them before committing.
- Before committing → you MUST have valid evidence on the staged tree under `verification-before-completion` from the smallest sufficient check (`git diff --check` for prose/docs only; scoped tests and required type or lint checks for code).

## 3. Explicit Pathspec & Standalone Message

- Concluding an in-progress merge, rebase, cherry-pick, or revert where Git rejects pathspecs → read `@mid-operation-commit.md` and apply it.
- Outside that mid-operation case → `git commit` (including content-changing `--amend`) MUST list explicit paths after `--`, with zero edits between reading the staged diff and committing:

```bash
git commit -m "<subject>" -- path/to/file path/to/other
```

- The host has no commit-message convention in user instructions, `vcs` policy, contributor docs, or recent `git log` → read `@message-convention.md` and apply it.
- Writing any commit message → the subject and body MUST stand alone without relying on chat history, and breaking changes MUST carry the host's breaking-change marker (or `!` / `BREAKING CHANGE:`).
- Writing any commit message → you MUST NOT credit any model, agent, assistant, CLI, or harness (including `Co-Authored-By:` or `Generated-by:` variants), stripping or amending away any default harness trailer before publication.

## 4. History Integrity

- Commits are published to a shared branch → you MUST NOT rewrite them via amend, rebase, squash, or `--force` push unless the user explicitly instructs a force-push.
