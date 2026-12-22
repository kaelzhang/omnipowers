---
name: researching
description: Use when asked to investigate external or authoritative facts, compare technical options, or verify standards ("research", "authoritative practice", "survey options", "verify primary docs") — you MUST trace every claim to the primary source that owns it
---

# Researching

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Iron Law & Primary Sources

```
EVERY CLAIM TRACES TO THE PRIMARY SOURCE THAT OWNS IT
```

- Answering a question by investigation → you MUST trace every claim back to the source that owns it (official documentation, specification or standard, source code, release notes/changelog, or a recorded benchmark/experiment you ran) and answer only the exact question and scope asked without chasing unrequested leads.
- The owning primary source is reachable → you MUST NOT cite a secondary paraphrase (blog post, Stack Overflow answer, tutorial, or AI summary) as authority.
- Locating an owning primary source → you MAY use secondary sources to find where the primary source lives before verifying and citing the primary source directly.

## Output Contract & Too-Small Case

Pinned question — the exact question asked, including version and date constraints.

- The request is a single-round factual or codebase question answered within one reply → you MUST NOT create a Markdown research file; deliver the answer and inline primary-source citations directly in your reply.
- The investigation synthesizes multiple sources, compares options, or settles a decision → you MUST deliver one Markdown file answering the pinned question near the top: as a `design-docs` artifact resolved per `using-omnipowers` (fallback `docs/research/YYYY-MM-DD-<topic>.md`) when durable, or as a `records` artifact resolved per `using-omnipowers` (fallback `.omnipowers/research/YYYY-MM-DD-<topic>.md`) for ephemeral process logs.
- Stating any claim in a reply or findings file → it MUST carry an inline citation (URL with version or retrieval date when versioned or volatile, `file:line`, or recorded measurement command and environment); uncited claims MUST NOT be presented as findings (verify them, park them under an explicitly unverified `Leads` note, or drop them).

## Conflicting or Unreachable Sources

- Primary sources disagree → you MUST report each source's statement with its version and date rather than silently picking one side.
- Primary sources disagree → you SHOULD state which source is more authoritative and why (newer version or closer to the implementation), unless neither source outranks the other in authority.
- Web access is unavailable or the owning primary source is unreachable → you MUST state prominently that the response rests on built-in training knowledge, flag every affected claim as unverified, and MUST NOT present recall as verified research.

## Red Flags — STOP

| Red flag | Command |
| --- | --- |
| Citing a blog, forum answer, or AI summary when primary docs or code are reachable | Open the owning source, verify the claim there, and cite the owner. |
| Writing claims from memory without opening a source or flagging unverified recall | Verify against the primary source now, or mark each unverified claim explicitly. |
| Creating a research Markdown file for a single-round factual lookup, or answering three adjacent questions | Match output form and scope strictly to the pinned question; park extras in `Leads`. |
