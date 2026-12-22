---
name: committing-work
description: Use when staging or committing changes ("commit", "git commit", "commit changes") — you MUST form coherent verified commits with explicit paths and zero tool attribution, push the working branch at round end unless told otherwise, and MUST NOT commit after every intermediate edit
---

# Committing Work

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
EVERY COMMIT IS ONE COHERENT VERIFIED CHANGE, STAGED AND COMMITTED BY EXPLICIT PATHS
```

## When to Commit and Push

- Multi-step implementation or debugging is still in flight → you MUST NOT create intermediate micro-commits after every small edit.
- A coherent milestone is complete and verified, or the user asks to commit → you MUST form the commit under this skill.
- The host declares a `vcs` convention → it governs form (message format, command form, and when or where commits and pushes happen) and overrides this skill's defaults, but you MUST NOT read it as relaxing the Iron Law or authorizing tool attribution trailers when unmentioned.

Unmet quality bar — coverage below target, an unmet benchmark, an unhandled follow-up case, or a known blocker, distinct from a failed coherence check.

Gap record — a plain statement in the commit body of what is not yet met, a comment at the code site when one exists, and an entry in the host's `work-state` document (resolved per `using-omnipowers`, fallback `.omnipowers/`).

- A quality bar is unmet → you MUST NOT withhold the round's commits on that ground, and you MUST write a gap record without presenting blocked work as finished.
- A round ends with uncommitted changes from this round remaining in the working tree → you MUST list those files and why they were not committed in your final response.
- A round produces commits and neither the user nor the host's declared `vcs` policy says otherwise → you MUST push the current working branch before your final response without asking (setting upstream with `git push -u origin <branch>` when none exists), MUST NOT push any other branch, and MUST report the branch, remote, and commits (or state it ended committed locally when no remote exists).
- A push is rejected after the remote moved ahead → you MUST integrate and retry, and MUST NOT force-push.
- Pushing tags to a remote (including `--tags` or `--follow-tags`) → you MUST leave it to the user or obtain explicit user approval first.

## 1. Coherent Unit & Explicit Staging

- Forming a commit → it MUST represent one coherent logical change, keeping tests, docs, and config with the implementation they complete; when a round touches multiple independently reviewable and verifiable units, each unit MUST be its own commit.
- Pure mechanical sweeps (renames, formatting, lockfile refreshes) can be verified on their own → they MUST be committed separately from behavior changes.
- Forming a commit → you MUST NOT include unrelated changes or pre-existing dirty files.
- Staging files → you MUST stage explicit paths.
- A directory is wholly owned by this commit's logical change → you MAY use `git add <directory>` ONLY under that condition.
- Staging files → you MUST NOT use hunk-level staging (`git add -p` / `--patch`); complete and commit two changes in one file one at a time.
- Staging or committing → you MUST NOT run `git add -A`, `git add --all`, `git add .`, `git add :/`, `git add -u`, `git add --update`, or `git commit -a` / `-am`.

## 2. Pre-Commit Inspection & Coherence Check

Temporary diagnostic artifacts — temporary output added to diagnose an issue and not meant to ship (excluding production logging), commented-out experimental code, and absolute paths valid only on the local machine (excluding documentation example paths).

First-added date — the current date for a file added by this commit, or the date of its first commit from `git log --diff-filter=A -- <file>` for an existing file.

- Before committing → you MUST inspect `git status --short` and `git diff --cached -- <paths>`.
- Staged diffs contain secrets, credentials, temporary diagnostic artifacts, build outputs, generated caches, logs, coverage artifacts, or OS/editor metadata → you MUST NOT commit them, and any new generator's ignore rule MUST land in the same commit or earlier.
- A code file in this commit with a first-added date on or after 2026-01-01 exceeds 1000 lines → you MUST split it by responsibility before committing.
- A documentation file (Markdown, docs) in this commit exceeds 2000 lines → you MUST split it by topic before committing.
- The host declares a lower file-length limit → you MUST apply the host's limit; a host limit higher than the limits above MUST NOT be applied.
- A file is a data file (JSON, YAML, CSV, TOML data), configuration file, lockfile, generated code or artifact, vendored third-party code, test fixture, snapshot or golden file, database migration, or static lookup table → it MAY exceed both limits.
- A file belongs to one of those exempt types → you SHOULD NOT split it solely for length, splitting only when structure or host rules require it.
- The host enforces pre-commit checks → you MUST satisfy them before committing.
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

## Red Flags — STOP

| Thought | Command |
|---|---|
| Reaching for `git add -p` to separate two changes inside one file | complete and commit one at a time. |
