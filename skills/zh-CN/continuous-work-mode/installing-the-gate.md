# 安装轮次结束闸门

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 轮次结束闸门契约

- 启用连续工作模式时 → 你 MUST 直接安装闸门而不额外请求许可，在确认启用时 MUST 点明所修改的配置文件，且 MUST NOT 安装无条件阻塞的闸门变体。
- 启用或重新启用模式时 → 你 MUST 先清除陈旧的 `.omnipowers/continuous-mode.owner` 与 `.omnipowers/continuous-gate*.last`，且环境变量中存在 `$ANTIGRAVITY_CONVERSATION_ID`（或宿主会话标识）时你 MUST 立即将它写入 `.omnipowers/continuous-mode.owner`，防止同一多根项目中的其他会话抢占所有权。
- 在任何宿主上安装闸门时 → 安装结果 MUST 在轮次结束前运行、在拒绝时阻止结束轮次、将打印的发现项送达 agent，并在相同状态重复触发时自动放行以避免死锁。

## Claude Code（`.claude/settings.local.json`）

- 运行在 Claude Code 中时 → 你 MUST 将本技能目录下的 `checkpoint.sh` 复制到 `.claude/hooks/checkpoint.sh`，并将下方 `PreToolUse` 与 `Stop` hook 条目合并进 `.claude/settings.local.json`（保留原有无关配置）：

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

## Antigravity（`.agents/hooks.json`）

- 运行在 Antigravity 中时 → 你 MUST 将本技能目录下的 `checkpoint.sh` 复制到 `.agents/hooks/checkpoint.sh`，在不修改别的键的前提下将下方 `"continuous-work-mode"` 的 `PreToolUse` 与 `Stop` 条目合并进 `.agents/hooks.json`，且 MUST NOT 为要求用户执行 `/goal` 而结束轮次：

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

## 无轮次结束 Hook 的宿主与移除闸门

- 宿主不提供轮次结束 hook 机制时 → 你 MUST NOT 声称模式已有机制保障，改为每次结束轮次前手动运行 `checkpoint.sh`。
- 停用模式时 → 你 MUST 在同一步直接移除 hook 注册项、已安装的 `checkpoint.sh` 以及 `.omnipowers/continuous-mode`、`.omnipowers/continuous-mode.owner` 和 `.omnipowers/continuous-gate*.last` 而不请求许可，配置文件为空时 MUST 删除配置文件与你创建的空 hooks 目录，且闸门 MUST NOT 在模式结束后继续残留。
