---
name: writing-documentation
description: Use when creating, restructuring, or editing durable Markdown documentation ("write a README", "document this module", "reorganize the docs") — you MUST keep every document reachable from one entrypoint per set
---

# Writing Documentation

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Scope & Navigation Models

Repository Markdown set — agent- or contributor-facing Markdown files in a repository (`README.md`, architecture/engineering/ops docs, contributor and agent entrypoints) navigated directly as repository files.

Doc-framework site — a documentation site driven by its own navigation manifest (VitePress, Docusaurus, MkDocs, Sphinx, or an equivalent site generator).

Skill boundaries — `writing-skills` governs skills, `writing-handoffs` governs session handoffs, `writing-plans` governs implementation plans, `researching` governs claim citations inside research files, and `domain-modeling` governs glossary term meanings and ADR gating.

- Writing transient text (chat, commit messages, PR descriptions, review comments) → you SHOULD keep prose clear and link any authoritative document it depends on.
- Editing a doc-framework site → you MUST follow the host documentation framework's navigation manifest and page conventions rather than imposing Markdown `Loading Map` / `Required Reading` tables or banning config-driven navigation.

## Entrypoint & Resolver Contract (Repository Markdown Sets)

```
EVERY REPOSITORY MARKDOWN DOCUMENT IS REACHED FROM ITS SET'S ENTRYPOINT — NEVER BY DIRECTORY SCANNING
```

- Authoring or restructuring a repository Markdown set → the set MUST have one live entrypoint (never leaving two live entrypoints, never requiring readers to scan every file in a directory, and never routing through a generated index, manifest, data file, or script), answering: (1) what work the set governs in one line, (2) whether files are selected by task signal (`Shape A`) or read in full (`Shape B`), (3) exact paths resolved from the entrypoint's directory, and (4) neighbouring files skipped by default plus what to do when no signal matches:

```markdown
# <Area>
<One line: the work this set governs.>

## Loading Map          <!-- Shape A: task-selected; or "## Required Reading" bullet list for Shape B -->
| Task signal | Read | Skip unless the task expands |
| --- | --- | --- |
| <what the reader is about to do> | `<exact-file.md>` | `<neighbouring files>` |

No signal matches → <read the smallest plausible document, or ask>.
```

- Non-routing generated indexes or manifests serve tooling outside reader routing → those artifacts MAY exist, provided the entrypoint does not route readers to them.
- Writing `Loading Map` rows in a repository Markdown set → task signals MUST describe what the reader is about to do rather than restating document titles, every file in the set MUST appear in `Read` or `Skip unless the task expands`, and any signal pulling in most of the set MUST be split into narrower signals.
- Writing a `Loading Map` signal → each signal SHOULD resolve to a minimal file set.

## Paths, Signal Density & Same-Change Obligations

- Writing relative paths in documentation → paths MUST resolve from the directory of the document carrying them (or state another base such as repository root immediately next to the path), and real file references MUST resolve on disk.
- Describing a naming convention in documentation → placeholder patterns MAY describe the convention.
- Writing durable prose → you SHOULD use the shortest wording preserving normative meaning, omitting rationale that does not alter application and examples that do not disambiguate.
- Deduplicating across documents in a set → each rule MUST have one authoritative source, except that a document designed to be loaded alone MUST retain everything needed to apply it safely (with the entrypoint naming which copy is authoritative).
- Adding, removing, splitting, renaming, or re-scoping a document → you MUST update the set's entrypoint (or the doc-framework navigation manifest) and resolve any redundancy introduced or exposed in neighbouring files in the same change.
- The entrypoint lies outside your write authority in the host project → you MAY land the document change without updating the entrypoint ONLY under this condition.
- Using this write-authority exception → you MUST state in your reply the entrypoint's exact path, the exact row or line needed, and obtain explicit user direction under `confirming-with-the-user` before treating the change as done.
- The repository Markdown set you are about to change has no entrypoint, has multiple entrypoints, or has an entrypoint out of sync with disk → read `@repairing-a-doc-set.md` and apply it.
- Discovering redundancy, dead paths, or structural defects outside your assigned scope → you MUST report the exact path and defect in your reply and MUST NOT restructure out-of-scope files or host `standards` documents unprompted.
- A document describes a specific directory or module and the host does not centralize docs → the document SHOULD live in that directory.
- Creating a new documentation set with no existing home → you MUST use artifact role `design-docs` resolved per `using-omnipowers` (fallback `docs/`), and you MUST NOT introduce a second entrypoint filename where the host already uses one.
