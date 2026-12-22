---
name: committing-work
description: 在暂存或提交更改（“commit”、“git commit”、“提交”）时使用——你 MUST 以显式路径和零工具署名组织完整且经验证的提交、在轮次结束前推送当前工作分支（除非另有指示），且你 MUST NOT 在每次中间编辑后提交
---

# 提交工作

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 铁律

```
每次提交只包含一项完整且经验证的逻辑改动，并按显式路径暂存与提交
```

## 何时提交与推送

- 多步实现或调试仍在进行中时 → 你 MUST NOT 在每次小幅编辑后创建中间碎片提交。
- 一个完整自洽的里程碑已完成并验证，或用户要求提交时 → 你 MUST 按本技能组织提交。
- 宿主声明了 `vcs` 约定时 → 约定管形式（说明格式、命令写法以及提交与推送的时机和位置）并覆盖本技能默认值，但你 MUST NOT 将它解读为放宽铁律，或在未提及工具署名尾注时视为授权添加。

未达质量标准 — 覆盖率低于目标、基准未达标、后续用例尚未处理或已知阻塞项，有别于完整性检查失败。

缺口记录 — 在提交正文写明尚未达标的内容、有对应代码位置时在代码旁写注释，并在宿主 `work-state` 文档（按 `using-omnipowers` 解析，回退 `.omnipowers/`）中记入一条。

- 质量标准尚未达标时 → 你 MUST NOT 以此为由搁置本轮提交，且你 MUST 写缺口记录，不把受阻工作说成已完成。
- 一轮结束时工作目录仍有本轮未提交的改动 → 你 MUST 在最终回复中列出这些文件及未提交原因。
- 本轮产生了提交且用户与宿主声明的 `vcs` 策略均未另有规定时 → 你 MUST 在最终回复前推送当前工作分支而不询问用户（无上游时用 `git push -u origin <branch>` 建同名上游），MUST NOT 推送其他分支，且你 MUST 报告分支、远端与提交（无远端时说明本轮在本地结束提交）。
- 推送因远端已领先而被拒时 → 你 MUST 先合流再重试，且 MUST NOT 强制推送。
- 向远端推送 tag（含 `--tags` 或 `--follow-tags`）时 → 你 MUST 交由用户执行或先获用户明确首肯。

## 1. 完整提交单元与显式暂存

- 组织提交时 → 提交 MUST 表示一项完整一致的逻辑改动，将完成改动所需的测试、文档和配置与实现放在一起；本轮包含多个能独立评审、独立验证的单元时，每个单元 MUST 各自成一次提交。
- 纯机械批量变更（重命名、格式化、锁文件刷新）能独立验证时 → 这些变更 MUST 与行为改动分开提交。
- 组织提交时 → 你 MUST NOT 混入无关改动或工作树中原有的未提交文件。
- 暂存文件时 → 你 MUST 按显式路径暂存。
- 整个目录完全归属本次逻辑改动时 → 你 MAY 仅在此条件下使用 `git add <directory>`。
- 暂存文件时 → 你 MUST NOT 按 hunk 暂存（`git add -p` / `--patch`）；同一文件内的两项改动逐项完成并逐项提交。
- 暂存或提交时 → 你 MUST NOT 运行 `git add -A`、`git add --all`、`git add .`、`git add :/`、`git add -u`、`git add --update` 或 `git commit -a` / `-am`。

## 2. 提交前检查与一致性验证

临时排查产物 — 为排查问题临时加入、不打算交付的输出（不含正式日志），注释掉的实验代码，以及只在本机有效的绝对路径（不含文档示例路径）。

首次加入日期 — 本次提交新增的文件取当天日期；已有文件取 `git log --diff-filter=A -- <file>` 的首次提交日期。

- 提交前 → 你 MUST 检查 `git status --short` 与 `git diff --cached -- <paths>`。
- 暂存的 diff 含有秘密、凭据、临时排查产物、构建输出、生成缓存、日志、覆盖率产物或系统/编辑器元数据时 → 你 MUST NOT 提交它们，且任何新生成器的忽略规则 MUST 在同一次或更早提交中落地。
- 本次提交中首次加入日期在 2026-01-01 或之后的代码文件超过 1000 行时 → 你 MUST 在提交前按职责拆分。
- 本次提交中的文档文件（Markdown、文档）超过 2000 行时 → 你 MUST 在提交前按主题拆分。
- 宿主声明了更低的文件行数上限时 → 你 MUST 采用宿主限制；高于上述上限的宿主限制 MUST NOT 采用。
- 文件属于数据文件（JSON、YAML、CSV、TOML 数据）、配置文件、锁文件、生成的代码或产物、引入的第三方源码、测试 fixture、快照或基准文件、数据库迁移脚本或静态查表时 → 它 MAY 超过两项上限。
- 文件属于上述豁免类型时 → 你 SHOULD NOT 仅为缩短长度而拆分，仅在结构边界或宿主规则要求时拆分。
- 宿主强制执行 pre-commit 检查时 → 你 MUST 在提交前满足这些检查。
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

## 危险信号 — 立即停手

| 想法 | 指令 |
|---|---|
| 想用 `git add -p` 分离同一文件里的两项改动 | 逐项完成并逐项提交。 |
