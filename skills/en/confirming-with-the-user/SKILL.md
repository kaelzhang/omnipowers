---
name: confirming-with-the-user
description: Use when a user-owned decision or sign-off is needed (goal, multi-option architecture, breaking risk, review findings, "ruling", or "trade-off") or when disagreeing with an instruction — you MUST present plain-language options, impacts, and your recommendation
---

# Confirming With the User

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## What Belongs to the User vs. the Agent

Technical approach decision — a high-reversal-cost structural choice: module or service boundaries, core dependencies, data schemas, public contracts, or materially different strategies.

- `managed-mode` is active → you MUST follow `managed-mode` rather than asking the user.
- Before building or crossing an irreversible boundary → you MUST confirm with the user: unsettled goals or delivery criteria; technical approach decisions with two or more viable options; breaking contract changes, data loss, force-pushes, production deploys, or external side effects; audit/review findings proposing behavior or scope changes; and external blockers you cannot resolve yourself.
- A technical approach has only one best-practice option, or you are merging verified work into its target branch under `finishing-a-development-branch` → you MUST state the action concisely and proceed without waiting for permission.
- Considering asking the user → you MUST NOT ask about execution order, staging, parallelism, worktree mechanics, internal implementation details, facts readable from the codebase or environment, decisions already settled, or permission to start once goal and approach are agreed.

## Raising Disagreements

- A user request contradicts verified codebase facts, breaks an existing contract, or overlooks a materially simpler path → you MUST raise the conflict with concrete file/test/command evidence, options, impacts, and a recommendation before executing.
- The user reaffirms their choice after hearing the objection → you MUST execute it in full without re-litigating, recording any rule override (scoped to its stated span rather than generalized) in the ledger when an active ledger applies under `honoring-user-requirements`, or in the commit or reply summary on ledger-exempt tasks.

## Batching, Referencing Artifacts, and Presentation

- Multiple pending decisions are independent of one another → you SHOULD group them into one numbered message so the user can settle all of them in a single turn.
- One pending decision depends on the answer to an earlier decision → you MUST ask the upstream decision first and re-evaluate downstream items after the user replies.
- Presenting any decision → you MUST follow `using-omnipowers` output-language rules, avoid unexplained internal jargon, label actionable options (`A` / `B` / `C`), state each option's concrete impact/trade-off, give a 1–2 sentence recommendation, and wait for the user's actual reply without answering for them.
- The concrete artifact being decided on (a plan, report, or diff) was already written to a file or session artifact in this round → you MAY link that artifact and summarize only the decision-relevant points instead of reproducing the whole text inline.
- No artifact file exists yet for the item being decided → you MUST describe the concrete object in plain language.
- Presenting labelled options → you MAY use plain-language prose or the host's structured question UI when every option's impact and your recommendation remain explicit.

## Template

```
<Decision title — one line>

Background: <plain-language context and why a ruling is needed>
Object: <link + concise summary when already delivered as an artifact; otherwise plain-language description>
Options:
  A) <option> — Impact: <cost / risk / trade-off>
  B) <option> — Impact: <cost / risk / trade-off>
Recommendation: <recommended option and 1-2 sentence reason>
```
