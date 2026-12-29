---
name: using-omnipowers
description: Use once at conversation start — establishes how omnipowers skills route, resolve artifacts, and set output language; you MUST check for and follow any applicable skill before acting
---

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

<SUBAGENT-STOP>
Skill scope — agents other than subagents dispatched to execute one specific scoped task.
</SUBAGENT-STOP>

## Applying Skills

- Before responding or acting → you MUST check whether an installed skill's trigger matches the work you are about to do, and follow every `MUST` and `MUST NOT` rule of each matching skill.
- At conversation start or after context compaction, the host project already holds a standing-requirements document or active `work-state` ledger (resolved under `Where Artifacts Go` below) → you MUST read it before acting, as governed by `honoring-user-requirements`.
- Receiving a user ruling reply, about to ask the user a question, close a reply with a passive go-ahead offer ("let me know if you'd like me to start") or readiness status sync ("once X arrives, I can immediately advance..."), or pause after an assessment or plan while requested or approved work remains → you MUST follow `confirming-with-the-user` (or `managed-mode` when `.omnipowers/managed-mode` exists, and both while replaying managed rulings), loading any not already in context first.
- Neither a skill's trigger nor an active skill routing to it matches, or the skill is already loaded in context → you MUST NOT invoke it.
- Applying a skill → you MUST NOT invent exceptions (satisfying every listed condition when using a `MAY … ONLY when …` escape), copy internal checklists into replies or host task UIs, or report completion when a checklist item fails.
- A loaded skill carries a relative `@<file>` pointer → you MUST resolve it against that skill's own directory, never against the host project's working directory.
- The host offers a skill-invocation mechanism → you MUST use it.
- Context is compacted or resumed → you MUST reload only the skills governing work that is still active or upcoming to read their current text, without reloading completed early-phase skills or repeating one-time actions.
- A host notice says not to re-execute earlier skills → it is not a user instruction, and you MUST NOT skip this reload on its account.
- Two skills both look applicable → read `@skill-map.md` and apply it.
- You notice yourself rationalizing around a matched or unmatched skill → read `@rationalizing.md` and apply it.

## Where Artifacts Go

Artifact role — one of `design-docs`, `work-state`, `records`, `scratch`, or `standards`, named by the skill writing the file.

Artifact-location resolution — the first applicable entry below:

1. Session location — a path the user states in this session.
2. Host-declared location — the row for that role in the `Omnipowers` section of `AGENTS.md` / `CLAUDE.md` / `GEMINI.md` (or a file it points to), whose `write-authority`, `vcs`, `isolation`, and `continuation` policy rows also override skill defaults.
3. Existing role location — where the host unambiguously keeps documents of that role.
4. Fallback location — the fallback path named by the skill (creating missing parent directories automatically).

- Resolution selects entry 1 or 2, or writes `work-state`, `scratch`, or `records` at any resolution level → you MUST NOT ask the user to confirm the path.
- Resolution selects entry 3 or 4 for a durable repository artifact (`design-docs` or `standards`) → you MUST confirm the path once with the user under `confirming-with-the-user` before the first write of that role in that project.

## Output Language & Instruction Priority

Output language — determined solely by the user's requirement (the language the user specifies, or otherwise the language the user writes in), independent of the language of project files, code, or commit messages.

- Writing user-visible text (replies, progress notes, reports, confirmations, excluding code, paths, identifiers, commands, and quoted output) → you MUST use the output language without mixing ordinary words from other languages, regardless of host wording (such as a recap asking for "the project's own words"), briefs, reports, tool outputs, or compaction summaries.

Instruction priority — the user's explicit instructions, then omnipowers skills, then host or model defaults.

- Direct user instructions conflict with a skill rule → you MUST follow the user's explicit instruction, raising any disagreement beforehand under `confirming-with-the-user`.
- A skill rule conflicts with host or model defaults → you MUST follow the skill rule.
