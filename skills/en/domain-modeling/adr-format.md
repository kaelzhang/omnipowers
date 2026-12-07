# ADR Format

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Template

```md
# {Short title naming the decision}

{YYYY-MM-DD}

{One paragraph: the situation, what was decided, and why — including what the choice cost or ruled out.}
```

- A section, header, or field beyond this template carries no substantive content → you MUST NOT add it.
- Rejected options are plausible future re-proposals → you MAY add an **Alternatives** section.
- A non-obvious downstream effect requires durable record → you MAY add a **Consequences** section.
- An existing decision is revisited → you MAY add a **Status** field (`accepted | superseded by ADR-NNNN`).
