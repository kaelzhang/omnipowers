# Module Worker Brief (Phase 4)

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

- Constructing a Phase 4 subagent brief → you MUST include only the target module's mapping row and assigned finding IDs, its locked target contract, the exact signatures of neighbor interfaces it directly consumes, its exclusive writable production and test paths, its frozen public-interface test exclusions, and its module checklist.
- Constructing a Phase 4 subagent brief → you MUST NOT paste unrelated modules' source files, whole-repository history, or host entrypoint files already injected at startup.
- Executing a Phase 4 subagent brief → the worker MUST NOT run any compiler, typechecker, compile-backed linter, test runner, `git add`, or `git commit`.
- Executing a Phase 4 subagent brief → the worker MUST NOT edit any path outside its exclusive writable paths, touch any frozen existing public-interface test file, or write speculative patches for unconfirmed-root-cause findings.
- Completing the module checklist requires changing a locked cross-module signature or a neighbor file → the worker MUST stop and return `BLOCKED` naming the exact signature gap.

## Brief Template

```markdown
# Module Overhaul Brief: <target-module-name>

## 1. Scope, Findings & Mapping
- Assigned finding IDs & disposition: `<finding-IDs | merge | split | rewrite | delete | in-place fix>`
- Legacy modules absorbed / replaced (if any): `<legacy-paths-or-none>`
- Compatibility policy: `<backward-compatible | non-backward-compatible-100%-clean>`
- Exclusive writable production paths: `<glob-list>`
- Exclusive writable internal / new regression test paths: `<glob-list-or-none>`
- Read-only reference paths: `<legacy-source-or-internal-test-paths>`
- Frozen existing public-interface tests (MUST NOT touch): `<public-test-paths>`

## 2. Locked Contracts (Use Verbatim)
- Produces (exact exported signatures, types, invariants, and errors, or `unchanged`):
  `<verbatim-target-signatures>`
- Consumes (exact neighbor signatures only):
  `<verbatim-consumed-signatures>`

## 3. Test Disposition (Write Only — Do Not Execute)
- Write regression tests for every assigned confirmed-cause behavioral fix and rewrite, replace, or delete obsolete internal tests inside `<exclusive-writable-test-paths>` without running them.

## 4. Module Checklist
- [ ] `<concrete code-writing, regression-test, or dead-code-removal item 1>`
- [ ] `<concrete code-writing, regression-test, or dead-code-removal item 2>`

## 5. Hard Prohibitions & Static Sign-Off
- You MUST NOT run any compiler, typechecker, compile-backed linter, test runner, `git add`, or `git commit`.
- You MUST NOT modify any file outside your exclusive writable paths or any frozen existing public-interface test.
- Before returning, read every changed file and verify every exported symbol, consumed call site, and assigned finding ID matches Sections 1–4 character for character.
- Return under 15 lines: `DONE | BLOCKED`, changed file list, checklist completion count, and any signature mismatch.
```
