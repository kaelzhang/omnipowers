---
name: finishing-a-development-branch
description: 在特性分支或 worktree 已完成验证并准备落地（“回主干”、“合并到主干”、“合入集成分支”）时使用——你 MUST 不询问用户地合入目标分支（宿主声明 PR 流程时开 PR）并清理已合并的 worktree
---

# 完成开发分支

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 铁律

```
每个已完工分支都经验证、合入目标分支并清理完毕，不向用户反问集成细节
```

- 结束分支或 worktree 时 → 你 MUST NOT 询问用户是否合并或清理、不将已完工分支搁置不合，且在宿主未声明 PR 流程时不开 PR。

## 定义

目标分支 — 宿主或用户指定的合并目标；未指定时取本分支切出时的来源分支（`git reflog show --format=%gs refs/heads/<branch> | tail -1`）；仍无记录时取主干（`origin/HEAD`、`main` 或 `master`）。

目标检出目录 — 当前检出了目标分支的工作树（`git worktree list --porcelain`），不存在时为主检出目录。

## 流程

结束分支或 worktree 时 → 你 MUST 按顺序完成以下步骤：

1. **验证分支代码树：** 除合入重构专用集成分支或交接前合流外（这两种情形下未完工或存在失败的改动照常合流并写明缺口），按 `verification-before-completion` 确认项目的完整性闸门（测试、类型、静态检查、构建）在 `<feature-branch>` 上具备有效证据，失败时先修复再合流。
2. **清空工作台：** 将 `.omnipowers/`（或宿主工作台）中在分支结束后仍需长期保留的结论迁入持久 `design-docs`（按 `committing-work` 将迁入文件提交到 `<feature-branch>`），随后删除本分支的进行中临时产物，保留当前仍处于启用状态的会话模式哨兵文件及进行中的交接文档。
3. **合流（本地合并或按宿主 PR 流程）：**
   - 宿主声明了 PR 流程时 → `managed-mode` 处于开启状态时，你 MUST 推送分支，按 `managed-mode` 将开 PR 记为推迟的操作，并保留已验证的 worktree 与分支；其余情况下，你 MUST 直接推送分支并开 PR（不询问用户），在 PR 尚未合并期间保留对应的 worktree 与分支。
   - 宿主未声明 PR 流程时 → 代码处于游离 `HEAD` 时，你 MUST 在离开当前检出目录前先在 `HEAD` 处创建 `<feature-branch>`；随后你 MUST 按宿主历史惯例将 `<feature-branch>` 合入 `<target-branch>`（冲突按 `resolving-merge-conflicts` 解决，绝不 `--abort`）：
     - 目标检出目录已处于 `<target-branch>` 时 → 你 MUST `cd` 到这个目录并合流，不动目录内他人的未提交修改。
     - 目标检出目录干净且处于本会话切过去的特性分支时 → 你 MAY 将它切回 `<target-branch>` 并在当前目录合流。
     - 目标检出目录处于并非本会话切过去的其他分支，或在别的分支上含未提交改动时 → 你 MUST NOT 切换它的分支；你 MUST 另开检出 `<target-branch>` 的临时 worktree 在其中合流，并在合完后立即删除这个临时 worktree。
4. **相同代码树免除重复全量测试：**
   - 合并后目标分支的 `git rev-parse HEAD^{tree}` 与已验证的 `<feature-branch>^{tree}` 完全一致（快进合并）时 → 有效证据继续成立，你 MUST NOT 重复运行第二遍完整性闸门。
   - 合并产生了新的三方合并代码树且不属于合入重构专用集成分支或交接前合流时 → 在移除任何 worktree 或分支前，你 MUST 在合并后的代码树上运行通过完整性闸门。
5. **发布推送：** 目标分支跟踪远端时按 `committing-work` 的推送规则推送；遇到未声明的分支保护拒绝时按 `confirming-with-the-user` 报告阻塞项。
6. **立即安全移除已合并的 worktree 与分支：** 在目标检出目录中，合流完成后立即（合入重构专用集成分支或交接前合流时不等待后续测试）对位于 worktree 目录（`.worktrees/`、`worktrees/` 或宿主指定目录）内、拥有自身提交、已是 `<target-branch>` 祖先、`git status --porcelain` 为空且无活跃进程的每个 worktree 执行：

```bash
git worktree remove <path>
git branch -d <branch>
git worktree prune
```

- 本分支合入 `<target-branch>` 后没有对应的 worktree 时 → 你 MUST 在目标检出目录中用 `git branch -d <branch>` 删除它。
- 判断已合并的 worktree 能否移除时 → 你 MUST 仅按上述客观条件判断，且 MUST NOT 以创建它的会话或之后是否压缩过上下文作为依据。
- 移除 worktree 或分支时 → 你 MUST NOT 给 `git worktree remove` 加 `--force`、不运行 `git branch -D`，也不触碰位于 worktree 目录外或不满足上述任一条件的 worktree。
- 收尾步骤完成后 → 你 MUST 按以下格式报告：

```
结果：<已将 <feature-branch> 合入 <target-branch>，提交 <commit>（<推送状态>） | 已为 <feature-branch> -> <target-branch> 创建 PR <url-or-id> | 已推送 <feature-branch>，按 managed-mode 推迟向 <target-branch> 开 PR，提交 <commit>>。
验证：<检查命令>（<复用快进同树证据 | 在合并新树上运行 | 已在特性分支验证>）。
工作台：已提升 <内容>；已删除 <内容>。
清理：已移除 <worktree/分支列表>；保留 <未移除的 worktree 及原因>。
```

## 危险信号 — 立即停手

| 想法 | 指令 |
|---|---|
| “`git branch -d` 提示未完全合并，但分支已是目标分支的祖先，我改用 `-D`。” | 切到目标检出目录运行 `git branch -d`。 |
