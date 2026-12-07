---
name: using-git-worktrees
description: 在多 agent 并行写入同一仓库、深度重构需隔离工作区、当前检出目录含他人未提交改动或用户要求创建 worktree 时使用——你 MUST 先检测现有隔离，不创建嵌套 worktree
---

# 使用 Git Worktree

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 铁律

```
先检测现有隔离 — 仅在需要时新建 — 跳过多余的全量冷编译
```

## 何时需要新建 Worktree

- 单个 agent 在干净检出目录开展常规工作、不存在并发写入，且宿主 `isolation` 策略与用户均未要求使用 worktree 时 → 你 MAY 直接在特性分支上工作，不新建 worktree。
- 多 agent 并行写入同一仓库、运行 `refactoring-architecture`、当前检出目录含有无关未提交改动，或宿主 `isolation` 声明及用户要求 worktree 隔离时 → 你 MUST 按下方步骤确保隔离 worktree 就绪，不向用户询问许可。
- 宿主声明了 `isolation` 隔离单位或仅留主干的路径时 → 你 MUST 按宿主声明的隔离单位执行，并在主检出目录直接读写仅留主干的路径，不将它们复制进 worktree。

## 步骤 0 — 检测现有隔离

创建任何 worktree 前 → 你 MUST 检查当前检出目录状态：

```bash
GIT_DIR=$(cd "$(git rev-parse --git-dir)" 2>/dev/null && pwd -P)
GIT_COMMON=$(cd "$(git rev-parse --git-common-dir)" 2>/dev/null && pwd -P)
BRANCH=$(git branch --show-current)
```

- `GIT_DIR != GIT_COMMON`（已处于关联 worktree 内） → 你 MUST NOT 创建嵌套 worktree；直接跳至步骤 2。

## 步骤 1 — 创建 Worktree（优先原生机制，次选 Git 回退）

- 宿主提供原生 worktree 工具或参数时 → 你 MUST 使用原生机制，不运行 `git worktree add`。
- 宿主无原生工具时 → 你 MUST 按优先级确定 `LOCATION`（宿主或用户指定目录、已存在的 `.worktrees` 或 `worktrees`、默认项目根 `.worktrees`），在项目内 `$LOCATION/` 尚未被 Git 忽略时将 `$LOCATION/` 记入 `$(git rev-parse --git-common-dir)/info/exclude`，再创建 worktree：

```bash
git check-ignore -q "$LOCATION/" 2>/dev/null || printf '%s/\n' "${LOCATION%/}" >> "$(git rev-parse --git-common-dir)/info/exclude"
git worktree add "$LOCATION/$BRANCH_NAME" -b "$BRANCH_NAME"
```

- 确保 `$LOCATION/` 被忽略时 → 你 MUST NOT 在创建 worktree 前向当前检出目录提交 `.gitignore`（仅在宿主 `vcs` 策略要求纳入版本控制时，才在新建特性分支内提交 `.gitignore`）。

- 沙箱权限阻止 `git worktree add` 时 → 你 MUST 告知用户并在当前检出目录继续工作。

## 步骤 2 与步骤 3 — 轻量初始化、基线复用与合流返回

- 进入新 worktree 时 → 你 MUST 仅在目标工具链缺失第三方依赖时补齐依赖，且你 MUST NOT 在写代码前无条件预跑全项目冷编译（如 `cargo build`）。
- 确认基线状态时（`refactoring-architecture` 除外，它将重构前基线测试跳过至阶段 5） → 同一提交在本会话或 CI 已有通过记录时你 MUST 直接复用已有基线，否则仅运行待修改区域的快速专项测试（存在既有失败时如实记录基线，不停下询问用户）。
- 隔离分支工作完成并通过验证时 → 你 MUST 按 `finishing-a-development-branch` 合流并清理 worktree（未完工即需跨会话交接时，按 `writing-handoffs` 直接记录活跃 worktree 路径）。
