---
name: writing-handoffs
description: Use only when the user explicitly asks to hand off or compact this session for another agent ("handoff", "continuation doc", "resume doc") — you MUST produce a handoff document a zero-context agent can resume from, and MUST NOT fire without that explicit request
---

# Writing Handoffs

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## User-Initiated Only & Scope

- Without an explicit user request to hand off or compact the session → this skill MUST NOT fire or write a handoff document.
- You judge that a handoff would help → you MAY mention that option in one sentence.
- Writing a handoff → the handoff and its referenced artifacts MUST be sufficient for an agent with zero access to this conversation to resume (scoped to the user's stated next-session purpose with one-line pointers for unrelated threads, or covering all open work when no purpose is stated), and MUST NOT reference this conversation itself ("as discussed above", "our earlier message") or copy full artifact contents inline.
- The host already maintains live `work-state` documents → you MUST update those documents first and write `Current state`, `Next steps`, and `Open questions / blockers` in the handoff as concise `file:section` pointers rather than duplicating prose.

## Section Rules & Template

- Authoring the handoff → you MUST include every section in the template below in order: `Goal` MUST state a stop condition readable alone; every `DONE` item MUST cite observed verification evidence while unverified items MUST be labeled `UNVERIFIED`; `Next steps` MUST be specific enough to start without re-deriving analysis; and `Suggested skills` MUST list each skill to invoke and its purpose.
- Resuming from a handoff → the successor agent SHOULD invoke the listed `Suggested skills` for their stated purposes, skipping one only when its trigger condition no longer applies.

```markdown
# Handoff — <purpose> (<date>)

## Goal
<what the work achieves; observable definition of done>

## Current state
- DONE: <item or file:section pointer> — evidence: <command/test/review observed and result>
- IN PROGRESS: <item or file:section pointer> — <exact current state>
- UNVERIFIED: <item> — <verification still owed>

## Artifact index
- <path | commit hash | id> — <one line of relevance>

## Next steps
1. <concrete ordered action, or file:section pointer into updated live work-state>

## Open questions / blockers
- <unresolved decision, missing input, blocker, file:section pointer, or "none">

## Suggested skills
- <skill name> — <invoke for what>

## Constraints
- <binding user preference, project rule, locked decision, or ruled-out option>
```

## Redaction & Location

Handoff location — a `work-state` artifact resolved per `using-omnipowers` with fallback `.omnipowers/handoffs/YYYY-MM-DD-<purpose>.md` (`<purpose>` in kebab-case).

- Before writing the handoff file to disk → you MUST scan for and redact all secrets, credentials, API keys, tokens, connection strings, and PII.
- Before writing any handoff → you MUST commit all changes and merge any branch or worktree back into its target branch via `finishing-a-development-branch` (even when unfinished or containing known bugs, recording unfinished parts and known issues in the handoff), and you MUST NOT leave merging to the recipient.
- After writing any handoff → you MUST report the handoff file path to the user.
