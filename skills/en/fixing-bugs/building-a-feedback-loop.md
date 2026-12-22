# Building a Feedback Loop

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

Feedback loop — one unattended command that fails on the bug and passes once it is fixed.

Throwaway loop artifacts — replay captures, harness scripts, and human-in-the-loop scripts; role: `scratch`, resolved per `using-omnipowers` with fallback `.omnipowers/debug/`.

## Routes — Cheapest First

Before forming hypotheses → you MUST establish a working loop that produces its route's red signal:

1. Failing test — test at a public or integration seam run via the host test runner (red: symptom assertion fails).
2. HTTP script — `curl`/`httpie` call against a local server (red: wrong status or body).
3. CLI + snapshot diff — fixture input compared with known-good stdout, stderr, and exit code (red: non-empty diff).
4. Headless browser script — UI automation asserting DOM, console, or network state (red: assertion fails).
5. Trace or log replay — captured payload or event log replayed through the target path (red: wrong output).
6. Throwaway harness — minimal bootstrap invoking the failing path directly (red: wrong result).
7. Property or fuzz loop — generated inputs checked against the violated invariant (red: counterexample).
8. Bisection harness — script returning `0` on good and `1` on bad states across commits or inputs (red: exit `1`).
9. Differential loop — identical input run across two versions or configs (red: non-empty diff).
10. Human-in-the-loop script — scripted checklist capturing observations for hardware, restricted credentials, or user-only environments.

- Throwaway loop artifacts are created → you MUST place them in the resolved `scratch` location and MUST delete them when debugging ends.
- Any automated route (1–9) remains untried → you MUST NOT fall back to Route 10.
- Using Route 10 → the script MUST capture structured `KEY=VALUE` observations rather than only printing instructions:

```bash
#!/usr/bin/env bash
set -euo pipefail
step()    { printf '\n>>> %s\n' "$1"; read -r -p "    [Enter when done] " _; }
capture() { local v="$1"; printf '\n>>> %s\n' "$2"; read -r -p "    > " a; printf -v "$v" '%s' "$a"; }
step    "Start the app and sign in."
capture FAILED   "Trigger <exact action>. Did the failure occur? (y/n)"
capture EVIDENCE "Paste the exact error message or wrong value (or 'none'):"
printf '\nFAILED=%s\nEVIDENCE=%s\n' "$FAILED" "$EVIDENCE"
```

- All 10 routes fail after concrete effort → you MUST stop and escalate via `confirming-with-the-user` listing what you tried and requesting a repro environment, trace capture, or probe permission, and MUST NOT proceed to hypotheses without a loop.

## Tighten & Minimize

- Before testing hypotheses → the loop MUST assert the exact reported symptom (not `"did not crash"`) and MUST give a deterministic verdict on deterministic bugs (pinning clock, seed, filesystem, and network).
- Designing the feedback loop → the loop SHOULD finish within seconds unless the failing path itself takes longer to reach.
- The failure is intermittent → you MUST amplify the reproduction rate before testing hypotheses, and MUST NOT judge fixes against noise.
- The triggering input contains elements unrelated to the failure → you SHOULD shrink it directly or via bisection to the minimal triggering input before tracing the root cause, unless tracing the root cause directly is faster than shrinking.
