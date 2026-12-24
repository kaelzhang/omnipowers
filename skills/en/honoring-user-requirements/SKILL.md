---
name: honoring-user-requirements
description: Use when the user states standing project rules or multi-constraint task requirements ("standing rule", "record this requirement", "follow strictly") — you MUST preserve confirmed requirements verbatim and verify each with evidence before claiming completion
---

# Honoring User Requirements

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law

```
READ STANDING RULES FIRST — PRESERVE EXACT USER WORDS — VERIFY WITH EVIDENCE BEFORE COMPLETION
```

## Ledgers & When to Write Files

Standing requirement — a user rule outliving one task (every session or the whole project), stored in one `design-docs` artifact resolved per `using-omnipowers` with fallback `docs/design/standing-requirements.md`.

Work ledger — a `work-state` artifact resolved per `using-omnipowers` with fallback `.omnipowers/requirements.md`, storing verbatim constraints for multi-round or multi-constraint work.

Entrypoint requirement — a user rule already written in a loaded `AGENTS.md`, `CLAUDE.md`, or `GEMINI.md` file.

- The request is a single-round, self-contained instruction containing no rule (no ruling, product direction, design approach, or standing rule), or a non-ruling requirement class explicitly excluded from ledgers by a loaded host entrypoint → you MUST NOT create or update a ledger entry for it; follow the host entrypoint or verify directly against the user's message before claiming completion.
- Otherwise — including every ruling, every instruction containing a rule (product direction, design approach, or standing rule) regardless of round count, and any multi-round or multi-constraint work → you MUST record the requirement verbatim in the corresponding ledger before acting on it (without narrowing or widening it, and without duplicating rules already in host entrypoints or loaded skills), and MUST NOT defer entries to a round-end batch.
- The user's reply uses an option label or context-dependent shorthand (not self-contained without the prompt it answers) → you MUST keep the user's exact words in quotes and record the answered question and chosen option or proposal text in the same entry.
- Writing to a ledger → you MUST check for duplicates first (updating an existing synonymous entry instead of adding another) and MUST continue existing numbering without reusing numbers.
- A ledger entry's source is a relay → you MUST NOT treat it as the user's own words to override or narrow what the user personally stated until the user confirms it.

Standing ledger format:

```markdown
# Standing requirements

- S1 — "<the user's exact words>" (stated <date>; context if shorthand: <answered question> → <chosen option or proposal>)
  - appeal: <proposal> → <user answer and date>
```

Work ledger format:

```markdown
# Requirements

- [ ] R1 — "<the user's exact words>" (stated <date>; source: this-session user message | relay: <session or file> | search: <past session date>; context if shorthand: <answered question> → <chosen option or proposal>; verify by: <check>)
  - evidence: <file:line, command output, or commit>
```

## Loading, Appeals, and Verification

- At conversation start, or when starting new work and the file is not already in context on its current state → you MUST read any existing standing-requirements document (`design-docs` role) and open `work-state` ledger resolved per `using-omnipowers` before acting, trusting verbatim file text over memory.
- After context compaction or interruption recovery → you MUST re-read the original text of the standing-requirements document, open `work-state` ledger, and entrypoint requirements before acting (reads before compaction do not count).
- The user corrects you, points out a violated requirement, or notes something they already stated → you MUST first re-read the original text of the standing-requirements document, open `work-state` ledger, and relevant entrypoint files and search the user's prior statements before responding or acting, and MUST check remaining open items for the same deviation and fix them together.
- Writing a subagent brief → you MUST include only the concrete constraints affecting that subagent's owned scope rather than pasting the entire ledger.
- You disagree with a requirement or find a better option → you MUST raise an appeal under `confirming-with-the-user` and record the answer before deviating.
- At a task return → you MUST verify every applicable standing rule, open work-ledger entry, and entrypoint requirement that the task could have affected with concrete evidence, fixing any violation before proceeding.
- Before claiming work is complete, fixed, or ready → you MUST verify every applicable standing rule, open work-ledger entry, and entrypoint requirement with concrete evidence, fixing any violation before making the claim.
