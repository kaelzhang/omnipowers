---
name: domain-modeling
description: Use when the project maintains CONTEXT.md or docs/adr/ and domain terms conflict with code, or when asked to model domain terms or record an ADR — you MUST converge each ambiguous term to one canonical definition
---

# Domain Modeling

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## The Four Actions

- While designing or discussing the domain, a term is used in conflict with its glossary definition → you MUST call out the conflict immediately.
- A domain word is vague or overloaded → you MUST propose one canonical term and name the displaced alternatives.
- A domain definition or relationship is proposed → you SHOULD probe its boundaries with concrete edge-case scenarios unless existing code or domain standards already make them unambiguous.
- A claim is made about how the domain works → you MUST check whether the code agrees and surface any contradiction.

## Recording Resolutions & Three-Gate ADRs

- Terms are resolved in a project using a glossary (or when asked to create one) → you MUST update the glossary file at the location resolved below before ending the round, batching same-round term updates into one write.
- Writing or updating the glossary → read `@context-format.md` and apply it.
- **ADR three-gate test** — a decision is (1) hard to reverse, (2) surprising to a future reader without context, and (3) chosen from real alternatives after weighing concrete trade-offs.
- A decision does not satisfy all three ADR gates → you MUST NOT create an ADR.
- A decision satisfies all three ADR gates → read `@adr-format.md` and apply it.

## Artifact Locations & Lazy Creation

- Glossary and ADR artifact role — `design-docs`, resolved per `using-omnipowers`, with fallback `CONTEXT.md` at the host project root for the glossary and `docs/adr/` for ADRs.
- Placing or bootstrapping artifacts → you MUST NOT place a glossary or ADR under `.omnipowers/` or any agent-only directory, scaffold empty `CONTEXT.md` or `docs/adr/` ahead of need, or nag when either artifact is absent.
