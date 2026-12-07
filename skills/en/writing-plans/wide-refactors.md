# Wide Refactors — Expand–Contract

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Scope

Staged coexistence refactor — an interface or schema migration where external callers cannot upgrade atomically, requiring old and new forms to coexist across releases.

- All callers live in the current repository and upgrade in one milestone → you MUST NOT apply this file.

## Three Phases

### 1. EXPAND — introduce the new form beside the old

- Planning EXPAND → you MUST introduce the new form beside the old with one delegating to the other, change zero callers, and verify with scoped tests covering both forms.

### 2. MIGRATE — move callers over in batches

- Planning MIGRATE → you MUST group callers by package or directory into purely mechanical batches with no folded behavior changes.
- Disjoint MIGRATE batches after EXPAND → you MAY execute them in parallel, verifying each batch with its affected-package tests rather than the full repository suite.

### 3. CONTRACT — remove the old form

- Planning CONTRACT → you MUST verify zero remaining callers with an exact search command, delete the old form, and run the full test suite once.
- External consumers still depend on the published old form → you MAY defer CONTRACT behind a deprecation marker after confirming the deferral under `confirming-with-the-user`.
