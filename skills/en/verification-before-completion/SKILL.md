---
name: verification-before-completion
description: Use before claiming work is complete, fixed, passing, or ready, before committing or merging, or when asked to verify ("verify", "run verification") — you MUST run the proving check on the current tree and inspect its exit code and summary before any success claim
---

# Verification Before Completion

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
NO COMPLETION CLAIM WITHOUT FRESH VERIFICATION EVIDENCE ON THE CURRENT TREE
```

- The proving command has not run on the current tree in this session → you MUST NOT claim or imply that the work passes, is fixed, or is complete.

## The Gate & Standing Evidence

Standing evidence — a check that passed on the exact current Git tree or working files in this session, remaining valid until any file covered by that check changes.

- A skill or phase requests a check that already has standing evidence → you MUST reuse that standing evidence and MUST NOT re-run the command.
- No standing evidence exists for the claim you are about to make → you MUST run the proving command to completion, match its scope to the claim (scoped checks for module iteration or commit coherence; full suite for milestone completion), and state the claim with the observed result.

## Preserving Exit Codes Without Flooding Context

- Running a verification command → you MUST NOT place the command on the left side of a shell pipe that masks its exit code; redirect its output to a log file and echo its real exit code:

```bash
<command> > <log-file> 2>&1; echo "exit: $?"
```

- Inspecting `<log-file>` when `exit: 0` → you MUST read only the pass/fail count or summary lines and MUST NOT dump multi-thousand-line passing logs into context.
- Inspecting `<log-file>` when `exit` is non-zero → you MUST extract only the failing assertions, compiler diagnostics, and surrounding error context needed to fix the root cause.

## Required Proof by Claim

| Claim | Required proof | Insufficient |
|---|---|---|
| Tests pass | Current-tree run with `exit: 0` and 0 failures | Prior tree, "should pass" |
| Build / types / lint clean | Tool output with `exit: 0` and 0 errors | Partial check, inference |
| Bug fixed | Reproducing test watched red before fix and green after | Code edited, assumed fixed |
| Delegated work done | Actual diff, artifacts, and logged exit code inspected | Subagent's bare "done" message |
