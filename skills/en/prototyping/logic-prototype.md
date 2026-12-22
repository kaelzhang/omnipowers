# Logic Prototype

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Pure Core & Throwaway Harness

Logic prototype — two separated layers: a **pure core** (the state model, data transform, or API logic under question, with zero I/O, terminal codes, prompts, or control-flow logging) and a **throwaway harness** owning all I/O and state rendering.

- Building a logic prototype → you MUST keep the pure core separate from the throwaway harness, and MUST NOT introduce a new package manager, runtime, or styling library or ship the throwaway harness in production.
- The user's verdict validates the pure core and production implementation starts → you MAY lift the pure core into the production implementation.

## Choosing the Harness Form

- The question tests batch transforms, data shapes, or API call ergonomics → you MAY drive the pure core with a non-interactive CLI or script comparison harness printing inputs, variants, and resulting state side by side.
- The question tests interactive state transitions → you SHOULD drive the pure core with a single-screen terminal loop whose action legend lists only actions legal in the current state (or visibly marks illegal ones), unless the host already provides an interactive driver better suited to the state model:

```
state = core.initial()
loop:
    render_single_frame(state, core.legal_actions(state))
    cmd = read_action()
    if cmd == "quit": break
    state = core.dispatch(state, cmd)
```
