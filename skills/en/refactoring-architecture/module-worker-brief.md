# Module Worker Brief (Phase 4)

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

- Constructing a Phase 4 subagent brief → you MUST include only the target module's mapping row, its locked target contract, the exact signatures of neighbor interfaces it directly consumes, its exclusive writable paths, its frozen public-interface test exclusions, and its module checklist.
- Constructing a Phase 4 subagent brief → you MUST NOT paste unrelated modules' source files, whole-repository history, or host entrypoint files already injected at startup.
- Executing a Phase 4 subagent brief → the worker MUST NOT run any compiler, typechecker, compile-backed linter, test runner, `git add`, or `git commit`.
- Executing a Phase 4 subagent brief → the worker MUST NOT edit any path outside its exclusive writable paths or touch any public-interface test.
- Completing the module checklist requires changing a locked cross-module signature or a neighbor file → the worker MUST stop and return `BLOCKED` naming the exact signature gap.

## Brief Template

```markdown
# Module Refactor Brief: <target-module-name>

## 1. Scope & Mapping
- Legacy modules absorbed / replaced: `<legacy-paths-and-disposition>`
- Compatibility policy: `<backward-compatible | non-backward-compatible-100%-clean>`
- Exclusive writable production paths: `<glob-list>`
- Exclusive writable internal test paths: `<glob-list-or-none>`
- Read-only reference paths: `<legacy-source-or-internal-test-paths>`
- Frozen public-interface tests (MUST NOT touch): `<public-test-paths>`

## 2. Locked Contracts (Use Verbatim)
- Produces (exact exported signatures, types, invariants, and errors):
  `<verbatim-target-signatures>`
- Consumes (exact neighbor signatures only):
  `<verbatim-consumed-signatures>`

## 3. Internal Test Disposition
- Rewrite, replace, or delete internal tests inside `<exclusive-writable-internal-test-paths>` to cover observable module behavior through the new contract without running them.

## 4. Module Checklist
- [ ] `<concrete code-writing or dead-code-removal item 1>`
- [ ] `<concrete code-writing or dead-code-removal item 2>`

## 5. Hard Prohibitions & Static Sign-Off
- You MUST NOT run any compiler, typechecker, compile-backed linter, test runner, `git add`, or `git commit`.
- You MUST NOT modify any file outside your exclusive writable paths or any frozen public-interface test.
- Before returning, read every changed file and verify every exported symbol and consumed call site matches Section 2 character for character.
- Return under 15 lines: `DONE | BLOCKED`, changed file list, checklist completion count, and any signature mismatch.
```
