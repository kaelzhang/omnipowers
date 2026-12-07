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

- The request is a single-round, self-contained instruction with no standing rule, or a loaded host entrypoint forbids recording that requirement class in a ledger (such as `AGENTS.md` forbidding ledgers for agent-behaviour requirements) → you MUST NOT create or update a ledger entry for it; follow the host entrypoint or verify directly against the user's message before claiming completion.
- Otherwise, the user states a standing requirement, or the work spans multiple rounds or constraints → you MUST record the requirement verbatim in the corresponding ledger (without narrowing or widening it, and without duplicating rules already in host entrypoints or loaded skills).

Standing ledger format:

```markdown
# Standing requirements

- S1 — "<the user's exact words>" (stated <date>)
  - appeal: <proposal> → <user answer and date>
```

Work ledger format:

```markdown
# Requirements

- [ ] R1 — "<the user's exact words>" (stated <date>; verify by: <check>)
  - evidence: <file:line, command output, or commit>
```

## Loading, Appeals, and Pre-Completion Verification

- At conversation start, after context compaction, or when starting new work → you MUST read any existing standing-requirements document (`design-docs` role) and open `work-state` ledger resolved per `using-omnipowers` not yet read on their current file state in this session (and after compaction, original entrypoint rules) before acting, trusting verbatim file text over memory.
- Writing a subagent brief → you MUST include only the concrete constraints affecting that subagent's owned scope rather than pasting the entire ledger.
- You disagree with a requirement or find a better option → you MUST raise an appeal under `confirming-with-the-user` and record the answer before deviating.
- Before claiming work is complete, fixed, or ready → you MUST verify every applicable standing rule, open work-ledger entry, and entrypoint requirement with concrete evidence, fixing any violation before making the claim.
