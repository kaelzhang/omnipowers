---
name: designing-deep-modules
description: Use when designing or reshaping modules, interfaces, layers, or wrappers ("decouple", "layering", "extract interface") — you MUST build deep modules with small complete interfaces, zero pass-throughs, and no single-implementation abstractions
---

# Designing Deep Modules

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Vocabulary

- **Module** — any unit with an interface and an implementation (function, class, package, or service).
- **Interface** — everything a caller knows to use the module correctly, including unstated invariants, ordering, configuration, error modes, and performance guarantees beyond type signatures.
- **Depth** — behavior a caller exercises per unit of interface learned; a **deep module** hides substantial behavior behind a small interface, whereas a **shallow module** has an interface nearly as complex as its implementation.
- **Seam** — a module boundary where implementation varies without editing callers.
- **Justified abstraction** — an abstraction with at least two implementations serving a present need: a second production variant, or a test adapter for an external dependency that cannot run in tests.

## Core Design Rules

- Before accepting any new or reshaped module → you MUST run the **deletion test** (imagining the module deleted and re-reading its callers) and MUST be able to state in one sentence what callers gain from the module existing.
- Deleting the module leaves callers with the same pieces or delegating to identically shaped methods one level down → you MUST deepen the module by moving real behavior inside, or delete and inline it.
- Introducing an interface, trait, port, or wrapper layer → you MUST NOT create an abstraction with only one justified implementation or a pass-through layer added merely to keep layers separate.
- Designing any module → you MUST enumerate its complete interface contract: invariants, error modes and post-failure state, call-ordering constraints, required configuration, and caller-relied performance guarantees.
- Enumerating the contract reveals a sprawling interface over a thin implementation, or requires callers to read module source → you MUST redesign the module rather than documenting around the leak.

## Testability by Construction & Deepening

- Designing and testing a module → behavior MUST be testable through its interface alone by asserting observable outcomes; when testing requires reaching into internals, you MUST reshape the module rather than exposing internal state.
- Structuring a deep implementation → you MAY use private internal seams.
- Private internal seams make tests convenient → you MUST NOT promote them into the public interface on that basis.
- Designing module inputs and outputs → you SHOULD accept dependencies rather than constructing them internally, and SHOULD return results rather than mutating shared state, unless the dependency is a private in-process detail or in-place mutation is the module's explicit contract.
- Restructuring existing shallow wrappers into a deep module, classifying its dependencies, or migrating its old tests → read `@deepening.md` and apply it.

## Red Flags — STOP

| Design signal | Command |
| --- | --- |
| Methods mostly forward arguments to identically shaped methods one level down | Inline the wrapper or pull real policy and state inside. |
| Interface or port has one implementation and no concrete second today | Delete the abstraction and depend on the concrete module. |
| Tests import private helpers or assert internal fields | Reshape the interface and rewrite tests against observable outcomes. |
| Callers need source inspection to learn ordering, setup, or failure state | Make the contract explicit or simplify the boundary so the constraint disappears. |
