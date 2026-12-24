# Fanning Work Out

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

Before dispatching concurrent work across idle ownership scopes → you MUST confirm all five preconditions:

1. No two tasks edit the same file, resource, database row, or configuration.
2. No task depends on another in-flight task's output, side effect, or completion.
3. Each task is understandable from its own narrow scope alone.
4. Concurrent tasks cannot contend for ports, overwrite each other's generated files, or corrupt a shared build directory (only queueing on a build lock or git index lock is not a collision).
5. Every task lies within your write authority (routing externally owned directories to their owner via the host's mechanism).

- Any precondition above fails, or a task shares a writable file with an already-running agent → you MUST NOT dispatch the colliding tasks concurrently, and MUST extract and land any minimal shared prerequisite first (or otherwise sequence or investigate them together).
- Neither subagents nor an owner-handoff mechanism exists on the host → you MUST NOT skip or drop the work; execute the scopes sequentially yourself.
- Dispatching an agent → the brief MUST specify the single problem it owns, its exact writable paths, off-limits paths, required verification, and return report format.
