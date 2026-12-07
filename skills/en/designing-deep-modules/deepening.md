# Deepening Shallow Modules

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## 1. Classify Dependencies Before Merging

- **In-process dependency** — pure computation and in-memory state with no I/O.
- **Local-substitutable dependency** — infrastructure with a faithful local stand-in runnable inside the test suite.
- **Remote-owned dependency** — the host project's own networked services.
- **True external dependency** — third-party services outside the host project's control.

- Before deepening a cluster of shallow modules → you MUST classify every dependency of the resulting module into one of the four categories above.
- A faithful local stand-in exists → you MUST NOT expose the dependency as an interface port merely for testing.
- A dependency is true external → the deepened module MUST accept it through an injected port.

## 2. Seam Discipline & Test Migration

- Structuring the deepened implementation → you MAY keep private internal seams.
- Private internal seams make tests convenient → you MUST NOT expose them on the public interface on that basis.
- Deepening absorbs shallow modules → you MUST write interface-level tests asserting observable caller-visible outcomes for every behavior the old tests guarded, verify coverage equivalence, and delete the implementation-coupled internal tests rather than keeping duplicate suites.
- `refactoring-architecture` freezes public-interface tests during Phase 4 → you MUST replace or delete only internal module tests during Phase 4 (without running them) and defer any public-interface test edits until Phase 5.
