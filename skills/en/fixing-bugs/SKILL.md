---
name: fixing-bugs
description: Use when fixing a bug, crash, test failure, regression, or build or performance fault ("fix bug", "regression test", "debug") — you MUST reproduce it red and name the root cause before changing production code
---

# Fixing Bugs

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## The Iron Law

```
REPRODUCE IT RED — NAME THE ROOT CAUSE — ONLY THEN CHANGE PRODUCTION CODE
```

- (Outside Phase 4 confirmed-cause batch edits under `overhauling-codebase`) Until a test reproduces the bug and you have watched it fail for the bug's reason → you MUST NOT modify production code.
- Before you can state the root cause → you MUST NOT propose or apply a fix.
- A fix was written first → you MUST stash or remove it from the working tree, run the reproducing test red against unfixed code, and only then restore the fix; you MUST NOT run the red test with the fix active.
- Any technical failure (bug, crash, wrong output, regression, test failure, build or performance fault) → you MUST apply this skill, MUST NOT skip it when the change looks trivial, and MUST NOT stretch it to feature work.

## 1. Reproduce Red

- Reproducing the bug → you MUST reconstruct the triggering input and state through the host project's own test runner (or through the failing build command for a build fault, or the feedback loop selected below when no test-runner seam exists), MUST assert the exact expected behavior, and MUST NOT assert buggy behavior or call a test that passes on unfixed code a regression test.
- Outside Phase 4/5 batch convergence under `overhauling-codebase` → each reproducing test MUST cover one defect and MUST be named after the behavior it pins.
- The fault is a performance regression → the reproducing check MUST measure against a captured baseline rather than reading logs.
- No clean module-level seam exists without coupling to private internals → you MUST write the reproducing test at the nearest outer caller or integration boundary that exercises the path and MUST record the missing seam as follow-up.
- Verifying the red run → you MUST confirm the test fails (not merely errors on setup or syntax) for the bug's exact manifestation, and when it passes or fails differently you MUST fix the test before touching production code.
- No obvious feedback loop is available → read `@building-a-feedback-loop.md` and apply it.
- A test or intermittent failure waits on an arbitrary delay → read `@condition-based-waiting.md` and apply it.
- The reproducing test needs a mock, stub, fake, or test-only hook → read `@testing-anti-patterns.md` and apply it.

## 2. Name the Root Cause

- Tracing the failure → you MUST trace backward along the call chain from the failing assertion to the origin where invalid state enters, and MUST NOT patch the symptom or stop at the first editable frame.
- The root cause is not evident from the failing test, three fixes have failed, or each fix exposes a new problem elsewhere → read `@investigating.md` and apply it.

## 3. Fix Minimally & Verify Green

- Applying the fix → you MUST make the minimal change at the root cause in the actual shipped production code, MUST NOT bundle unrelated refactoring or feature work, and MUST NOT substitute an unapplied code snippet.
- A test fails → you MUST fix the production code, and MUST NOT weaken assertions, narrow inputs, skip, or delete a test without quoting the contradicted user requirement and obtaining explicit user approval.
- Verifying the fix → you MUST confirm the reproducing test and affected-area tests pass with zero new errors or warnings, and MUST state the confirmed root cause in one line in your change description.
- Diagnostic probes were inserted during investigation → a grep for your probe tag MUST return empty before calling the fix verified.
- Throwaway harnesses or reproduction scripts were created → you MUST delete them (or deliberately promote them into the test suite) before calling the fix verified.

## 4. Sweep & Harden

- After the fix passes → you MUST search the codebase for every other site that shares this root cause, MUST report the exact searches run (or state that only one site exists), and MUST NOT claim `"no other sites"` without running those searches.
- Another site shares the defect → when `managed-mode` is active and the site lies outside the active goal, you MUST leave it untouched and record it under `managed-mode`; otherwise you MUST fix it in this change under test coverage (or make a latent site safe or record it in host follow-up work), without restarting the investigation cycle per site.
- Covering multiple swept sites → one regression test MAY cover several sites.
- Tests are green → you SHOULD add tests for adjacent boundary, null, empty, or concurrent cases of the same defect.
- Tests are green and an invalid value crossed multiple layers or the bug recurred → multi-layer defensive validation, assertions, or lint guards MAY follow as a separate change.
- Adding multi-layer defensive validation or refactoring cleanup → you MUST NOT bundle prevention work into the minimal fix or alter behavior while keeping tests green.

## The Only Exception

You MAY skip the reproducing test ONLY when reproduction is impossible in any automated or human-driven harness after exhausting every feedback-loop route (not when reproduction is merely difficult, in third-party usage, or done manually), and only after completing all three steps:

1. You MUST summarize the concrete reasons no boundary or harness can reproduce the bug.
2. You MUST obtain the user's explicit permission under `confirming-with-the-user` to proceed without a reproducing test.
3. You MUST add a durable comment in the changed production code recording why no regression test exists.

## Red Flags — STOP

| Thought | Command |
| --- | --- |
| "Quick fix now, investigate later" / "It's probably X, let me try changing it" | Revert the edit; reproduce red and name the root cause first. |
| "It's a one-line fix; I reproduced it manually" | Write the automated reproducing test and watch it fail first. |
| "No clean unit seam exists, so I'll skip the test or poke private fields" | Test at the nearest outer caller or integration boundary and record the missing seam. |
| "That assertion is too strict — I'll adjust the test" | Fix production code; never weaken a test without explicit user approval. |
| "Here is the corrected snippet" | Patch and verify the host project's actual production file. |
| "One more try" after three failed fixes | Stop patching and run `@investigating.md` architectural escalation. |
