# Fallback Commit Message Convention

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

Allowed types — `feat`, `fix`, `docs`, `test`, `refactor`, `perf`, `style`, `build`, `ci`, `chore`, `revert`.

Scope — the changed module, package, service, subsystem, or documentation area.

## Template

```text
<type>(<scope>): <imperative summary>

<gap in current behavior, change made, and verification run>

BREAKING CHANGE: <migration step for callers when compatibility breaks>
```

## Rules

- Writing the subject → you MUST use `<type>(<scope>): <imperative summary>` (or `<type>: <imperative summary>` when repo-wide) with one of the allowed types, an imperative verb phrase, and no trailing period.
- Writing the subject → you SHOULD keep the line within 72 characters, exceeding it only when an indivisible identifier or required prefix does not fit.
- Naming `<scope>` → you MUST NOT name an agent, model, assistant, tool, or runtime environment.
- The diff does not make the rationale self-evident → you MUST include a standalone body stating the problem gap, the change made, and the verification run without referencing chat history or private notes.
- A material design alternative was rejected → the body SHOULD state the rejected option and the technical trade-off, omitting it only when a linked design document already records it.
- The commit breaks backward compatibility → you MUST append `!` before `:` in the subject or add a `BREAKING CHANGE:` footer.
