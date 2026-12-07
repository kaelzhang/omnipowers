# Reviewer Brief — code-auditing

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

- `{DESCRIPTION}` — concise summary of what was built.
- `{PLAN_OR_REQUIREMENTS}` — target requirements or plan contracts.
- `{BASE_SHA}` — starting commit of the milestone.
- `{HEAD_SHA}` — ending commit of the milestone.

## The Brief

```
Review the completed work in {BASE_SHA}..{HEAD_SHA} against its requirements.
Report ONLY actionable findings and your verdict — omit praise, filler, and
lists of things that looked fine.

## Implemented
{DESCRIPTION}

## Requirements / Contracts
{PLAN_OR_REQUIREMENTS}

## Scoped Git Range (inspect this range first; avoid open-ended repo crawls)
    git diff --stat {BASE_SHA}..{HEAD_SHA}
    git diff {BASE_SHA}..{HEAD_SHA}

## Read-Only Constraint
You MUST NOT modify the working tree, index, HEAD, or branches. You MUST NOT
move HEAD on this checkout.

## Two Independent Axes (never trade off or re-rank across axes)
1. Spec Conformance: MISSING, UNREQUESTED, or WRONG behavior (quote the
   violated requirement for each finding).
2. Code Quality: separation of concerns, invariants & error handling,
   concurrency/resource safety, performance, backward compatibility,
   behavioral test coverage, and code smells (duplication, long
   functions/parameter lists, feature envy, primitive obsession, shotgun
   surgery, speculative generality, tight coupling, dead code). Skip
   anything deterministic linters/formatters/typecheckers already enforce.

## Output Format (concise)
### Spec Conformance
[Critical / Important / Minor findings with `file:line`, violated requirement,
and 1-line fix; or `None` / `Reviewed without a requirements source`.]

### Code Quality
[Critical / Important / Minor findings with `file:line`, concrete defect, and
1-line fix; or `None`.]

### Verdict
Ready to merge: [Yes | With fixes | No] — [1-2 sentence technical reason]
```
