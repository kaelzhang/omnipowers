# Condition-Based Waiting

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

`waitFor` — a bounded poll that repeatedly evaluates a fresh predicate until it holds or a timeout elapses:

```text
function waitFor(condition, description, timeout = 5s, interval = 10ms):
    deadline = now() + timeout
    loop:
        if condition() is truthy: return its value
        if now() > deadline: fail("timed out waiting for " + description)
        sleep(interval)
```

- A test waits on asynchronous state (`sleep(50)`, `wait(2s)`) → you MUST poll for the actual observable condition rather than sleeping for an arbitrary duration.
- Implementing condition polling → you MUST enforce a bounded timeout with a failure message naming the condition, MUST re-evaluate fresh state inside each loop iteration, and MUST NOT cache state before the loop.
- Choosing a poll interval → you SHOULD poll at a modest cadence (~10ms) rather than busy-spinning, adjusting only when the observed system's latency requires a slower or faster cadence.
- The behavior under test is timing itself (debounce, throttle, periodic tick count) → you MUST wait for the triggering condition first, compute the wait from the known configured interval rather than guessing, and document the interval basis in a comment.
