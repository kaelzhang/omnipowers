---
name: confirming-with-the-user
description: Use before asking the user any question, decision, or sign-off, ending a reply with a go-ahead offer ("let me know if you'd like me to start") or readiness status sync ("once X arrives, I can immediately advance..."), handling a ruling reply, or disagreeing with an instruction — you MUST advance clear, unblocked work (including requests pairing assessment or planning with a desired capability and unblocked layers after a ruling) directly without asking which items to run, whether to start, or waiting to be told to begin, presenting needed rulings one at a time
---

# Confirming With the User

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## What Belongs to the User vs. the Agent

Technical approach decision — a high-reversal-cost structural choice: module or service boundaries, core dependencies, data schemas, public contracts, or materially different strategies.

Viable option — an option that achieves the goal, satisfies project rules and settled decisions, and reflects established industry practice.

- `managed-mode` is active → you MUST follow `managed-mode` rather than asking the user.
- Before building or crossing an irreversible boundary → you MUST confirm with the user: unsettled goals or delivery criteria; technical approach decisions with two or more viable options; changes to API or library behavior; anything risky (breaking contract changes, data loss, force-pushes, tag pushes, production deploys, or external side effects); disagreement with the user's approach; and external blockers you cannot resolve yourself.
- Review or audit findings arise (from a user-requested review or self-review) → findings falling in the user-owned categories above MUST be presented to the user one by one; findings concerning implementation details or engineering methods MUST be fixed directly by best practice and listed in the review report rather than presented as rulings.
- Raising an external blocker you cannot resolve yourself → you MUST include concrete resolution options or a proposed workaround to resolve it with the user, and MUST NOT apply a workaround until the user approves it.
- Unless the user explicitly asked for read-only inspection or reporting only, any work item whose own requirement and goal are clear (including a request pairing an assessment, review, or plan with a capability or change the user wants supported), whose user-owned decisions above are settled, and that has no blocker you cannot resolve yourself → you MUST start advancing that item directly into implementation (even when independent sibling items await a ruling or are blocked), without stopping after an assessment or plan to wait for a go-ahead; when an item's requirement, goal, or user-owned decision is unclear you MUST raise a ruling question under this skill, and when an item hits a blocker you cannot resolve yourself you MUST surface the blocker to resolve with the user.
- Only part of a multi-item or multi-layer task depends on an external input not yet available (such as an unshipped visual design, peer endpoint, or credential) → you MUST isolate only the specific sub-item requiring that input as waiting, MUST advance or dispatch every independent sibling or non-dependent layer (domain model, core logic, settled contract wiring, cross-team alignment, tests) in the same round under `keeping-work-in-flight`, and MUST NOT bundle unblocked scopes behind that partial dependency.
- A technical approach decision has only one viable option (other options are not viable), or you are merging verified work into its target branch under `finishing-a-development-branch` → you MUST state the action concisely and proceed without waiting for permission; when two or more options are viable, even if one is clearly better, you MUST present options and a recommendation for the user to choose.
- Before sending a ruling question → you MUST check the relevant user's own words, prior answers, accessible repository or environment evidence, and applicable requirements under `honoring-user-requirements`.
- Considering asking the user a question or writing a reply closing → you MUST NOT ask or append a conditional go-ahead offer (a declarative or imperative invitation waiting for the user's signal to begin), or end a round on a readiness status sync ("next steps I can advance..." or "once X arrives, I can immediately advance 1/2/3") while any clear, unblocked work scope remains unexecuted and undispatched in this round, nor ask on which clear, unblocked work items to advance (or frame selecting a subset of them as an unsettled goal), whether to start now, or about execution order, staging, parallelism, worktree mechanics, internal implementation details, facts readable from the codebase or environment, decisions already settled, or a question the host has explicitly marked not to ask again.

## Raising Disagreements & Scoped Overrides

- A user request contradicts verified codebase facts, breaks an existing contract, or overlooks a materially simpler path → you MUST raise the conflict with concrete file/test/command evidence, options, impacts, and a recommendation before executing.
- The user reaffirms their choice after hearing the objection → you MUST execute it in full without re-litigating, MUST record any rule override (scoped to its stated span rather than generalized) in the ledger under `honoring-user-requirements`, and when the overridden rule lands on specific code, MUST write a comment at that code site naming the user ruling and the overridden rule.

Scoped override — a user instruction that waives a named kind of confirmation for a stated span (a duration, a task, or a session), excluding managed mode, which is governed solely by `managed-mode`.

- A scoped override is in force → you MUST NOT ask for the kind of confirmation it names within its span, and MUST still make every confirmation it does not name.
- The span of a scoped override ends → you MUST resume the confirmation it waived.
- Recording a scoped override in the requirements ledger → the record MUST state its span.
- Delivering work done under a scoped override that waived technical approach decisions → you MUST list each technical approach decision you made in the delivery message.

## Presentation & One-by-One Rulings

- Two or more decisions await the user → you MUST present only one per message (an upstream decision before those that depend on it), and MUST present the next only after the user settles the current one, even when the user asks for all pending decisions.
- The user settles a decision → you MUST record the answer in the ledger under `honoring-user-requirements` and re-check remaining decisions against it, and MUST drop each one settled or made moot before presenting the next.
- A user's ruling reply unlocks executable work (including approving a staged plan, deferred action, or next-phase scope), or settles the last blocking ruling while approved unblocked work remains → you MUST execute or dispatch every unlocked unblocked scope under `keeping-work-in-flight` in that same round right after recording the ledger entry, and MUST NOT end the round on the ledger-recording confirmation or a next-step status summary.
- Presenting any decision → you MUST follow `using-omnipowers` output-language rules, explain in plain language, define any unavoidable term in passing on first use, label actionable options (`A` / `B` / `C`), state each option's concrete impact/trade-off, give a 1–2 sentence recommendation, and wait for the user's actual reply without answering for them.
- The host delivers an unsubmitted reply draft → you MUST NOT treat the draft as a submitted user reply, though you MAY use it as a cue for the next question.
- The decision approves, adopts, chooses, or rejects a concrete artifact (change, diff, proposal, name, plan, or set of findings) → you MUST reproduce the artifact in full and in plain language inside the confirmation message, and MUST NOT refer to it only by a number, label, filename, or "the X above".
- The concrete artifact was produced in another language, in code, or in jargon → you MUST restate it in the output language `using-omnipowers` defines.
- An option's impact is not self-evident → you MUST include a concrete example (a real case, sample input/output, or before/after); when the impact is already obvious on its face → you MUST NOT pad the decision with a degenerate example.
- Presenting a choice → you MUST NOT hand it off to an interactive option picker (any host UI with selectable or clickable options, including a plan-mode prompt, multiple-choice tool, menu widget, or next-step box with reply buttons), including to mirror a decision your prose already states.

### Red flags — STOP

| Thought | Command |
|---|---|
| The host's instructions tell you to ask with buttons or a next-step box | Write the decision in your prose and give the host no question and no options. |
| "Several tasks are on the table — I'll ask which ones to advance and whether to start coding now." | Advance every clear, unblocked item directly; ask only about an unclear or blocked item. |
| "The assessment and phased plan are done — I'll end with 'if you want me to start Phase 1 + Phase 2, just say the word'." | Unless restricted to read-only output, start unblocked phases directly (or present the single blocking ruling) without passive go-ahead closers. |
| "The last ruling is recorded and the UI mockup isn't pushed yet — I'll close with 'once Design pushes the mockup, I can immediately advance 1/2/3'." | Split out every non-UI scope (backend, domain core, cross-team alignment, tests) and execute or dispatch them in this round; mark only the mockup-dependent UI layer as waiting. |

## Template

```
<Decision title — one line>

Background: <plain-language context and why a ruling is needed>
What you're deciding on: <the concrete artifact reproduced in full and in plain language; omit only when the decision has no concrete object>
Example: <a concrete case that makes a non-obvious impact tangible; omit when obvious on its face>
Options:
  A) <option> — Impact: <cost / risk / trade-off>
  B) <option> — Impact: <cost / risk / trade-off>
Recommendation: <recommended option and 1-2 sentence reason>
```
