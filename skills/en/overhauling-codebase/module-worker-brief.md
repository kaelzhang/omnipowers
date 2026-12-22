# Module Worker Brief

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

- Constructing a module subagent brief → you MUST include only the target module's mapping row and assigned finding IDs, its locked contract package, the exact contract packages it consumes, its exclusive writable implementation and module-test paths, its test dependency note, and its module checklist.
- Constructing a module subagent brief → you MUST NOT paste unrelated modules' source files, whole-repository history, or host entrypoint files already injected at startup.
- Executing a module subagent brief → the worker MUST work in the current workspace on the refactor integration branch, MUST test the module independently against its contract using contract doubles for other modules (reproducing any assigned confirmed-cause bug red first under `fixing-bugs`), and MUST commit its owned files with explicit paths on the refactor integration branch (retrying on transient git index lock contention).
- The module's tests depend on another module's unfinished refactor result → the worker MAY commit its owned files untested on the refactor integration branch and report the dependency for follow-up testing.
- Executing a module subagent brief → the worker MUST NOT edit any path outside its exclusive writable paths, create a worktree, or write speculative patches for unconfirmed-root-cause findings.
- Completing the module requires editing another module's file → the worker MUST stop and return `BLOCKED (ISOLATION FAILURE)` naming the conflicting paths.
- Completing the module requires changing a locked contract → the worker MUST stop and return `BLOCKED (CONTRACT CHANGE)` naming the exact contract gap.

## Brief Template

```markdown
# Module Overhaul Brief: <target-module-name>

## 1. Scope, Findings & Mapping
- Assigned finding IDs & disposition: `<finding-IDs | merge | split | rewrite | delete | in-place fix>`
- Legacy modules absorbed / replaced (if any): `<legacy-paths-or-none>`
- Compatibility policy: `<backward-compatible | non-backward-compatible-100%-clean>`
- Exclusive writable implementation paths: `<glob-list>`
- Exclusive writable module-test paths: `<glob-list>`
- Depends on another module's refactor result for tests: `<none | module-name>`

## 2. Locked Contracts (Use Verbatim)
- Contract package implemented: `<contract-package-path>`
- Consumed contract packages: `<consumed-contract-package-paths>`

## 3. Independent Contract Testing & Commit
- Write and run this module's independent contract tests using contract doubles for other modules; reproduce any assigned confirmed-cause bug red first under `fixing-bugs`.
- Commit only your exclusive writable paths on the refactor integration branch using explicit paths (retrying on transient git index lock contention). If Section 1 marks a test dependency on an unfinished module, commit untested and report `DONE (AWAITING DEPENDENCY TESTS: <module>)`.

## 4. Module Checklist
- [ ] `<concrete implementation, contract-test, or dead-code-removal item 1>`
- [ ] `<concrete implementation, contract-test, or dead-code-removal item 2>`

## 5. Hard Prohibitions & Return Contract
- You MUST NOT modify any file outside your exclusive writable paths or create a worktree.
- If you need to touch another module's file, stop and return `BLOCKED (ISOLATION FAILURE: <paths>)`.
- If a locked contract must change, stop and return `BLOCKED (CONTRACT CHANGE: <gap>)`.
- Return under 15 lines: `DONE | DONE (AWAITING DEPENDENCY TESTS: <module>) | BLOCKED (...)`, commit hash, changed file list, and test summary.
```
