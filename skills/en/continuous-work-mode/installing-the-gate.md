# Installing the Stop-Time Gate

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Stop-Time Gate Contract

- Arming continuous work mode → you MUST install the gate without asking for extra permission, MUST name the config file changed when confirming arming, and MUST NOT install a gate variant that blocks unconditionally.
- Arming or re-arming the mode → you MUST clear any stale `.omnipowers/continuous-mode.owner` and `.omnipowers/continuous-gate*.last`, and when `$ANTIGRAVITY_CONVERSATION_ID` (or the host session identifier) is set in the environment you MUST write it to `.omnipowers/continuous-mode.owner` immediately so no sibling workspace session can claim ownership.
- Installing the gate on any host → the installation MUST run before the turn ends, block the stop on refusal, deliver printed findings back to the agent, and release repeated identical states without deadlocking.

## Claude Code (`.claude/settings.local.json`)

- Running in Claude Code → you MUST copy `checkpoint.sh` from this skill's directory to `.claude/hooks/checkpoint.sh` and merge the `PreToolUse` and `Stop` hook entries below into `.claude/settings.local.json` without overwriting unrelated settings:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          { "type": "command", "command": "bash \"${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/checkpoint.sh\" --pre-tool" }
        ]
      }
    ],
    "Stop": [
      {
        "matcher": "",
        "hooks": [
          { "type": "command", "command": "bash \"${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/checkpoint.sh\" --gate" }
        ]
      }
    ]
  }
}
```

## Antigravity (`.agents/hooks.json`)

- Running in Antigravity → you MUST copy `checkpoint.sh` from this skill's directory to `.agents/hooks/checkpoint.sh`, merge the `"continuous-work-mode"` `PreToolUse` and `Stop` entries below into `.agents/hooks.json` without modifying other keys, and MUST NOT end the round to ask the user to run `/goal`:

```json
{
  "continuous-work-mode": {
    "PreToolUse": [
      {
        "matcher": "run_command",
        "hooks": [
          { "type": "command", "command": "bash \"<project-root>/.agents/hooks/checkpoint.sh\" --pre-tool" }
        ]
      }
    ],
    "Stop": [
      { "type": "command", "command": "bash \"<project-root>/.agents/hooks/checkpoint.sh\" --gate" }
    ]
  }
}
```

## Hosts Without Stop Hooks & Removal

- The host provides no stop-time hook mechanism → you MUST NOT claim the mode is mechanized; run `checkpoint.sh` manually before every round end.
- Disarming the mode → you MUST remove the hook registration, the installed `checkpoint.sh`, and `.omnipowers/continuous-mode`, `.omnipowers/continuous-mode.owner`, and `.omnipowers/continuous-gate*.last` in the same step without asking permission, MUST delete the hook config file and hooks directory if left empty, and MUST NOT let the gate outlive the mode.
