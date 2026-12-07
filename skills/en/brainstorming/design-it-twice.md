# Design It Twice — Constraint-Differentiated Alternatives

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## 1. Shared Problem Statement

- Before producing alternative designs → you MUST write one shared problem statement (what the module accomplishes, its callers, and hard external constraints) and assign each attempt an orthogonal design constraint.
- Writing the shared problem statement → it MUST NOT contain a candidate design, sketch, or preferred direction.

## 2. Independent Alternatives

- Producing alternatives → you MUST produce two independent designs, one per constraint.
- A third orthogonal constraint applies → you MAY add a third design.
- Delivering each design → it MUST specify: (1) interface entry points, signatures, invariants, and error modes; (2) one caller-side usage example; and (3) what the implementation hides behind the interface.
- Subagents produce the alternatives → each subagent MUST receive only the shared problem statement and its own constraint, with no shared draft, sibling output, or leaning hint.
- Producing alternatives sequentially without subagents → you MUST NOT edit the first design while writing the second or carry over the first design's shape by default.

## 3. Compare Interfaces & Synthesize

Locality of change — whether the interface confines anticipated changes behind the boundary or spills them into callers.

- Comparing alternatives → you MUST compare at the interface only, evaluating `designing-deep-modules` depth and deletion-test criteria together with locality of change.
- A design pairs an elegant implementation with a shallow interface → the implementation MUST NOT rescue the interface.
- Selecting the result → you MUST pick a winner with per-criterion reasons, and MUST NOT average designs into a compromise satisfying neither constraint.
- The runner-up's single best idea strengthens the winning shape → you MAY graft that idea onto the winner.
