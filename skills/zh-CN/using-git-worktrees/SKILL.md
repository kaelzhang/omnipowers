---
name: using-git-worktrees
description: 在两项工作在同一检出目录互相冲突、当前检出目录含他人未提交改动或用户要求创建 worktree 时使用——你 MUST 先检测现有隔离，不创建嵌套 worktree
---

# 使用 Git Worktree

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 铁律

```
先检测现有隔离 — 仅在需要时新建 — 跳过多余的全量冷编译
```

## 何时需要新建 Worktree

- 当前检出目录不存在两项互相冲突的工作，且宿主 `isolation` 策略与用户均未要求使用 worktree（包括已完成模块架构隔离、拆成独立包后并行开展的多模块工作）时 → 你 MUST 直接在当前工作区进行，不新建 worktree。
- 两项工作在同一检出目录互相冲突（包括另有工作与进行中的重构冲突）、当前检出目录含有无关未提交改动，或宿主 `isolation` 声明及用户要求 worktree 隔离时 → 你 MUST 按下方步骤确保隔离 worktree 就绪，不向用户询问许可。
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
- 宿主无原生工具时 → 你 MUST 按优先级确定 `LOCATION`（宿主或用户指定目录、已存在的 `.worktrees` 或 `worktrees`、默认项目根 `.worktrees`），确认项目内 `$LOCATION/` 已被 Git 忽略，未忽略时将 `$LOCATION/` 写入 `.gitignore` 并单独提交后再创建 worktree：

```bash
git check-ignore -q "$LOCATION/" 2>/dev/null || { printf '%s/\n' "${LOCATION%/}" >> .gitignore && git add .gitignore && git commit -m "chore: ignore ${LOCATION%/}" -- .gitignore; }
git worktree add "$LOCATION/$BRANCH_NAME" -b "$BRANCH_NAME"
```

- 项目内 `$LOCATION/` 尚未被 Git 忽略时 → 你 MUST NOT 在其中创建 worktree。

- 沙箱权限阻止 `git worktree add` 时 → 你 MUST 告知用户并在当前检出目录继续工作。

## 步骤 2 与步骤 3 — 轻量初始化、基线复用与合流返回

- 进入新 worktree 时 → 你 MUST 仅在目标工具链缺失第三方依赖时补齐依赖，且你 MUST NOT 在写代码前无条件预跑全项目冷编译（如 `cargo build`）。
- 确认基线状态时 → 同一提交在本会话或 CI 已有通过记录时你 MUST 直接复用已有基线，否则仅运行待修改区域的快速专项测试（存在既有失败时如实记录基线，不停下询问用户）。
- 隔离分支工作准备合流或进入任何交接前 → 你 MUST 按 `finishing-a-development-branch` 合入目标分支并立即删除 worktree，且你 MUST NOT 任由已合并的 worktree 积累或把合回责任留给接手方。
