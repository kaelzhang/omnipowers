---
name: committing-work
description: 在暂存或提交更改（“commit”、“git commit”、“提交”）时使用——你 MUST 以显式路径和零工具署名组织完整且经验证的提交，且你 MUST NOT 在每次中间编辑后未经请求自动提交或推送
---

# 提交工作

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 铁律

```
每次提交只包含一项完整且经验证的逻辑改动，并按显式路径暂存与提交
```

## 何时提交与推送

- 多步实现或调试仍在进行中时 → 你 MUST NOT 在每次小幅编辑后创建中间碎片提交。
- 一个完整自洽的里程碑已完成并验证，或用户要求提交时 → 你 MUST 按本技能组织提交；宿主声明了 `vcs` 策略时服从宿主策略。
- 除非用户明确要求推送，或在 `managed-mode` 未开启的前提下宿主声明的 `vcs` 策略要求推送、或 `finishing-a-development-branch` 按宿主已声明的 PR 流程推送特性分支以创建 PR → 否则你 MUST NOT 运行 `git push`，且你 MUST 将提交保留在本地并报告本地提交。

## 1. 完整提交单元与显式暂存

- 组织提交时 → 提交 MUST 表示一项完整一致的逻辑改动，将完成改动所需的测试、文档和配置与实现放在一起。
- 纯机械批量变更（重命名、格式化、锁文件刷新）能独立验证时 → 这些变更 MUST 与行为改动分开提交。
- 组织提交时 → 你 MUST NOT 混入无关改动或工作树中原有的未提交文件。
- 暂存文件时 → 你 MUST 按显式路径暂存。
- 分离同一文件内的不同改动，或暂存整体归属本次提交的目录时 → 你 MAY 使用 `git add -p` 或 `git add <directory>`。
- 暂存或提交时 → 你 MUST NOT 运行 `git add -A`、`git add --all`、`git add .`、`git add :/`、`git add -u`、`git add --update` 或 `git commit -a` / `-am`。

## 2. 提交前检查与一致性验证

- 提交前 → 你 MUST 检查 `git status --short` 与 `git diff --cached -- <paths>`。
- 暂存的 diff 含有秘密、凭据、构建输出、生成缓存、日志、覆盖率产物或系统/编辑器元数据时 → 你 MUST NOT 提交它们，且任何新生成器的忽略规则 MUST 在同一次或更早提交中落地。
- 宿主强制执行文件行数上限或 pre-commit 检查时 → 你 MUST 在提交前满足这些检查。
- 提交前 → 你 MUST 按 `verification-before-completion` 在当前暂存树上具备来自最小充分检查的有效证据（仅改文字或文档时运行 `git diff --check`；代码改动运行专项测试及宿主要求的类型或静态检查）。

## 3. 显式 Pathspec 与独立提交说明

- 结束正在进行的 merge、rebase、cherry-pick 或 revert 且 Git 拒绝接受 pathspec 时 → 读 `@mid-operation-commit.md` 并照做。
- 不属于上述操作中途情形时 → `git commit`（含改动文件内容的 `--amend`）MUST 在 `--` 后列出显式路径，且从读完暂存 diff 到完成提交不编辑这些路径：

```bash
git commit -m "<subject>" -- path/to/file path/to/other
```

- 用户指令、`vcs` 策略、贡献指南与近期 `git log` 均未提供提交说明格式时 → 读 `@message-convention.md` 并照做。
- 编写任何提交说明时 → 标题与正文 MUST 独立成文而不依赖聊天历史，且破坏性变更 MUST 带有宿主的破坏性变更标记（或 `!` / `BREAKING CHANGE:`）。
- 编写任何提交说明时 → 你 MUST NOT 为任何模型、agent、助手、CLI 或 harness 署名（包括 `Co-Authored-By:` 或 `Generated-by:` 的任何变体），并在发布前移除或用 amend 删掉运行时默认追加的此类尾注。

## 4. 历史完整性

- 提交已发布到共享分支时 → 除非用户明确指示执行强制推送，否则你 MUST NOT 通过 amend、rebase、squash 或 `--force` 推送重写已发布历史。
