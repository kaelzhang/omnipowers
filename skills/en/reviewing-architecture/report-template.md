# Architecture Review Report Template

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

- Producing the architecture review report → you MUST include all four sections below in order, recording each defect once in Section 3 rather than repeating defect lists across sections.
- Recording a `Copy & Paste` or shotgun-duplication finding in Section 3 → you MUST cite every cloned or lockstep-edited `file:line-line` location in that cluster, never a single sample file.
- Writing Section 4 → you MUST map every `AR-<NN>` finding from Section 3 to a target module and disposition (`merge`, `split`, `rewrite`, `delete`, or `in-place fix`) directly consumable by `overhauling-codebase`.

## Report Template

```markdown
# Deep Architecture Review Report: <project-or-scope-name>

- **Date**: `<YYYY-MM-DD>`
- **Reviewed Scope**: `<whole-repository | explicit-single-module-scope>`
- **Overall Verdict**: `<Sound | Targeted Refactor Needed | Architectural Overhaul Required>`

## 1. Baseline & Topology Diagnosis

- **Domain & Physical Constraints**: `<actual traffic/data scale, core domain invariants, latency/consistency requirements>`
- **Current Dependency Topology**: `<entrypoints, module/service dependency graph, cyclic dependencies, high-coupling hubs, middleware hops>`
- **Executive Assessment**: `<2-4 sentences contrasting accidental complexity against essential domain complexity>`

## 2. Six-Lens Verdict Matrix

| Lens | Verdict (`Pass` / `Concern` / `Fail`) | Core Evidence & Rationale (`AR-<NN>` or clean `file:line`) |
| --- | --- | --- |
| 1. First Principles (`First Principles Thinking`) | `<verdict>` | `<concise rationale + refs>` |
| 2. Occam's Razor (`Occam's Razor`) | `<verdict>` | `<concise rationale + refs>` |
| 3. Simplicity (`KISS`) | `<verdict>` | `<concise rationale + refs>` |
| 4. Domain-Driven Design (`DDD`) | `<verdict>` | `<concise rationale + refs>` |
| 5. Copy-Paste & Shotgun Duplication (`Copy & Paste`) | `<verdict>` | `<concise rationale + refs>` |
| 6. Industry Best Practices | `<verdict>` | `<concise rationale + refs>` |

## 3. Unified Architecture Findings Ledger

| ID | Severity (`Critical` / `Important` / `Minor`) | Violated Lenses | Exact Code Evidence (all `file:line` sites) | Root Cause & Architectural Impact | Disposition & Target Module (`merge` / `split` / `rewrite` / `delete` / `in-place fix`) | Root-Cause Status (`confirmed` / `needs-runtime-repro`) |
| --- | --- | --- | --- | --- | --- | --- |
| `AR-01` | `<severity>` | `<lenses>` | `<file:line-line, ...>` | `<root cause & impact>` | `<disposition -> target module>` | `<status>` |

### Sound Modules Preserved & Misguided Proposals Rejected
- `<module-or-proposal-path:line>` — `<why flat structure stays as-is or why a proposed shared abstraction/layer is rejected>`

## 4. Target Architecture Convergence Blueprint (Handoff to `overhauling-codebase`)

- **Target Module & Dependency DAG**: `<target deep-module / bounded-context layout and one-way dependency graph>`

### Module Disposition Summary
| Target Module | Legacy Modules / Paths Claimed | Disposition (`merge` / `split` / `rewrite` / `delete` / `in-place fix`) | Claimed Findings (`AR-<NN>`) | One-Line Deep Responsibility |
| --- | --- | --- | --- | --- |
| `<target-module>` | `<legacy-paths>` | `<disposition>` | `<AR-01, ...>` | `<what complexity it hides behind what narrow contract>` |

### Eliminated Accidental Complexity
- `<deleted services / queues / caches / wrapper layers / mirror DTOs / clone clusters>`
```
