# Testing Anti-Patterns

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Core Prohibitions

- Writing or reviewing a test → assertions MUST verify real production behavior, and MUST NOT verify merely that a mock, stub, or test double exists or ran.
- Designing production types and modules → you MUST NOT add test-only methods, flags, or lifecycle hooks to production code; test setup and teardown MUST live in test utilities driving public seams.
- Before mocking any dependency → you MUST identify the real side effects the path under test depends on, and MUST NOT mock out state transitions or writes required by the assertion.
- Constructing mock or fixture data → you MUST supply the complete real data shape (including metadata and optional envelopes downstream code reads), and MUST NOT stub only the subset of fields read on one line.
- Specifying expected values → expected outputs MUST come from an independent source of truth (hand-computed constant, reported requirement, or golden fixture), and MUST NOT recompute the answer using the production formula.

## Boundary Rules

- Collaborators owned inside the same codebase (internal functions, structs, classes, modules) → you MUST NOT mock them.
- External or non-deterministic boundaries outside the unit (network services, third-party APIs, wall clocks, randomness, OS/filesystem faults, external queues) → you MAY mock, stub, or fake them at the boundary seam.
- Mock setup grows larger than the test assertions themselves → you SHOULD replace the mock-heavy unit test with an integration test over real components, unless the real components are external or non-deterministic boundaries that cannot run locally.
