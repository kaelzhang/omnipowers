---
name: writing-skills
description: Use when creating, editing, hardening, or pruning a skill ("SKILL.md", "write a skill", "prune a skill") — you MUST verify new behavioral rules against an observed no-skill baseline failure first
---

# Writing Skills

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Standards & Scope

- Editing skills in this repository → you MUST obey the authoring, progressive-disclosure, artifact-role, policy-axis, and locale-parity rules in `AGENTS.md`, and MUST evaluate skill retention or retirement under `FITNESS.md`.
- Editing skills in another host project → you MUST follow that host project's skill authoring standard and directory layout.
- A technique is reusable across tasks and non-obvious to the current model → you SHOULD package it as a skill.
- A rule is one-off, project-specific, or mechanically enforceable by a script, regex, linter, or hook → you MUST NOT create a skill; automate mechanical checks instead.
- Authoring a guardrail skill that prevents agent shortcuts on ordinary tasks → the skill MUST be model-invoked.
- Authoring a heavyweight orchestrator or a skill with outward side effects → its `description` SHOULD restrict activation to an explicit user request and forbid unprompted firing.

## The Iron Law

```
NO NEW SKILL OR BEHAVIORAL RULE WITHOUT AN OBSERVED BASELINE FAILURE FIRST
```

- Authoring a new skill or adding a new behavioral constraint (except a pure reference skill) → you MUST observe a fresh-context agent fail without the rule first (`RED → GREEN → REFACTOR`), MUST complete verification of that skill before starting another new skill, and MUST NOT batch-author unverified new rules.
- You drafted a new skill or behavioral rule before running the no-skill baseline → you MUST discard the draft and run the baseline first, and MUST NOT keep or adapt the unverified draft.
- Pruning obsolete rules backed by fitness or benchmark evidence, resolving cross-skill contradictions, or syncing cross-skill references → you MAY apply the changes in cohesive batches verified by structural, locale-parity, style, and contract tests.

Pure reference skill — a skill that only retrieves facts or API syntax and states no behavioral rule an agent has incentive to bypass.

## RED → GREEN → REFACTOR

### 1. RED — Observe the Baseline Failure

- Running RED → you MUST test a realistic task that tempts the failure under combined concrete pressures (time, sunk cost, exhaustion, or authority) against a fresh-context no-skill control, MUST record the agent's choices and rationalizations verbatim, and MUST NOT substitute an academic `"what is best practice?"` prompt.
- Running fresh-context scenarios → you MUST isolate each sample in a fresh subagent (when the host provides subagents) or a separate fresh session.
- The no-skill control already complies without the proposed rule → you MUST stop and MUST NOT add the rule.

### 2. GREEN — Match the Minimal Rule to the Failure

- Writing GREEN → you MUST address only the specific failures observed in RED, MUST NOT add speculative rules for unobserved failures, and MUST match the rule's form to the observed failure class:

| Observed baseline failure | Form to write | Form to avoid |
| --- | --- | --- |
| Knows the rule, skips it under pressure | Explicit prohibition naming the specific workaround + red-flag self-check | Soft advice ("consider", "prefer") |
| Complies, but output has the wrong shape | Positive structural contract listing parts in order | Prohibition list ("do not restate") |
| Omits an element from an existing artifact | Explicit slot in the template | Prose reminders outside the template |
| Behavior depends on context | Conditional rule keyed to an observable predicate | Unconditional rule with prose exemptions |
| Stops early or declares done prematurely | Checkable completion predicate | Vague exhortations ("be thorough") |

- After writing GREEN → you MUST re-run the baseline scenarios with the skill loaded to verify compliance, and MUST NOT declare success merely from reading the draft.

### 3. REFACTOR & Pruning

- Added pressure exposes a new rationalization → you MUST close that specific loophole explicitly and re-test until no new bypass appears.
- An agent loads the skill and still fails → you SHOULD ask the failed agent directly how the wording permitted the wrong choice, and tighten the ambiguous structure before adding length.
- Editing an existing skill → you SHOULD delete lines the current model already follows in a no-guidance control so obsolete model-era sediment does not accumulate.

## Pure Reference Skills

- Verifying a pure reference skill → you MUST test with a fresh-context agent that it retrieves the right entry, applies it accurately, and covers common cases, and MUST NOT classify a rule-bearing skill as pure reference to skip RED.
