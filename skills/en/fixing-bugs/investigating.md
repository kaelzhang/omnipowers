# Investigating a Root Cause

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Gather Evidence & Compare

- Starting investigation → you MUST read the full error message, stack trace, warnings, recent diffs, dependency changes, and config or environment differences, and MUST NOT skip warnings.
- The failure crosses component boundaries → you MUST instrument inputs, outputs, and state at each boundary, run once, and read the evidence rather than guessing which layer failed.
- Investigating across a boundary outside your write authority → you MUST use non-mutating inspection unless you first obtain probe authorization through the host's `write-authority` policy; any authorized probe MUST stay observation-only, carry one unique searchable tag prefix, remain uncommitted, and be removed and verified absent before finishing.
- The root cause lies in an area owned by another team or agent → you MUST route the fix and evidence to that owner via the host's mechanism rather than editing unauthorized paths.
- Similar working code exists in the codebase → you MUST compare every dependency, config, input, and assumption between the working and broken paths, and MUST NOT dismiss a difference unverified.

## Hypothesis & Probe Discipline

- Before probing → you MUST form falsifiable hypotheses (`"if X is the cause, probe P will show Q"`), and MUST map every probe to a specific prediction with one unique tag prefix rather than logging everything and grepping.
- Testing hypotheses (outside batch multi-module convergence under `overhauling-codebase`) → you MUST test one hypothesis per probe with the smallest possible change, MUST NOT change several things at once, and when a hypothesis is refuted MUST discard failed edits rather than stacking fixes.
- The host environment provides a debugger or REPL → you SHOULD prefer it over source-file print probes unless pausing execution alters timing or cannot observe the failure.

## Escalation & Non-Code Causes

- Three fixes have failed, or each fix exposes a new failure elsewhere → you MUST stop patching, MUST NOT attempt fix #4, and MUST raise with the user under `confirming-with-the-user` whether the underlying architecture or pattern is unsound.
- Completed investigation proves an environmental, timing, or external root cause → you MUST record the evidence and add explicit resilience handling (timeout, retry, or actionable error) plus diagnostic logging.
