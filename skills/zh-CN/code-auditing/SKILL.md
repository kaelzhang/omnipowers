---
name: code-auditing
description: 在完整里程碑即将合并、创建 pull request 或发布，或用户要求开展代码评审或审计（“代码评审”、“审计”）时使用——你 MUST 执行带代码证据的独立评审，且你 MUST NOT 在中间子任务上自动触发全量评审
---

# 代码审计

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 定义

检查点评审 — 完整里程碑合入目标分支或发布前，对照要求在 `BASE_SHA..HEAD_SHA` 范围上开展的只读评审。

标准审计 — 用户明确要求时，对照按 `using-omnipowers` 解析的宿主 `standards` 清单（宿主无清单时采用可移植基线）开展的评估。

审计报告 — 按 `using-omnipowers` 解析位置的 `records` 产物，回退路径为：

```
<project-root>/.omnipowers/reviews/<YYYY-MM-DD>-<HHMMSS>-<review-target>.md
```

## 使用时机

- 未完结计划中的中间子任务、分模块提交或准备进入重构前 → 你 MUST NOT 自动触发审计。
- 里程碑分支已完成并准备合并、创建 pull request 或发布，或用户明确要求评审或审计时 → 你 MUST 在合入目标分支前的完整里程碑状态上执行一次本技能。
- 声称代码已通过评审前 → 未检查真实代码并为每条发现项提供 `file:line` 证据时，你 MUST NOT 作出此声明。

## 1. 分流与范围

- 为检查点评审计算 `BASE_SHA..HEAD_SHA` 前 → 你 MUST 先检查 `git status --porcelain`；里程碑改动仍未提交在工作树中或 `BASE_SHA == HEAD_SHA` 时，你 MUST 先按 `committing-work` 提交已验证的里程碑（或在用户明确要求提交前评审时显式纳入工作树 diff `git diff {BASE_SHA}`），绝不评审空的 `{BASE_SHA}..{HEAD_SHA}` 范围。
- 对已提交的里程碑历史开展检查点评审时 → 你 MUST 将 diff 范围覆盖整个里程碑，而非仅取 `HEAD~1`：

```bash
git status --porcelain
BASE_SHA=$(git merge-base HEAD <target-branch>)
HEAD_SHA=$(git rev-parse HEAD)
```

- 开展检查点评审时 → 读 `@reviewer-brief.md` 并照做。
- 检查点评审有可用 subagent 时 → 你 MUST 填好 `{DESCRIPTION}`、`{PLAN_OR_REQUIREMENTS}`、`{BASE_SHA}` 与 `{HEAD_SHA}`，派发一名只读独立评审 subagent。
- 没有可用 subagent 时 → 你 MUST 先以只读方式冷读完整 `BASE_SHA..HEAD_SHA` diff 记录发现项，再进入修复。
- 宿主已发布 `standards` 检查清单且执行标准审计时 → 你 MUST 原样依据此清单审计，不在中途改写清单。
- 宿主没有 `standards` 检查清单且用户未要求编写持久清单而执行标准审计时 → 读 `@code-smells.md` 并照做。
- 用户未要求编写持久检查清单而执行标准审计时 → 你 MUST NOT 在审计前预先执行多轮清单生成。
- 用户明确要求为项目创建持久审计检查清单时 → 你 MUST 结合代码库单轮起草清单，按 `confirming-with-the-user` 确认后写入解析后的 `standards` 路径。

## 2. 严格度与严重程度

Critical — 破坏正确性、安全性或数据完整性的缺陷。

Important — 具体的架构、错误处理、契约或测试缺口缺陷。

Minor — 局部可读性或非紧急改进项。

- 检查代码时 → 你 MUST 跳过项目确定性工具（formatter、linter、typechecker）已强制检查的项，在真实代码中核实每条发现项（`file:line`），不跨规格符合度与代码质量两个维度升降等级，且省略赞美与客套填充词。
- 完成标准审计、子系统评估、发布前评审或用户要求留档的审计时 → 你 MUST 写入审计报告文件。
- 完成合并前检查点评审时 → 你 MAY 省略审计报告文件。
- 汇报任何评审结果时 → 你 MUST 在会话中输出简短摘要，仅按维度与严重程度列出可行动发现项（`file:line` + 一行修复方案）及“交付 / 先修复 / 返工”结论。
- 发现项（不论来自用户要求的评审还是 agent 自评）涉及 `confirming-with-the-user` 界定的归属用户的决策时 → 你 MUST 按 `confirming-with-the-user` 交用户裁定，不擅自修改。
- 发现项（不论来自用户要求的评审还是 agent 自评）涉及目标内缺失的生产或界面接线、不可达路径、测试回归，或归属用户的决策之外的任何实现细节与工程方法（延后处理的 Minor 除外）时 → 你 MUST 按最佳实践直接修复、不作为裁定项提出，并 MUST 在审计报告（未写报告文件时在会话摘要）中列出改了什么。
- 发现项在实质上属于 Critical 或 Important（不论评审者采用何种标题标签，含 `Delivery blockers`、`Blocker`、`High` 或所请求行为未接线与不可达）时 → 在合并、发布、因交付停用 `continuous-work-mode` 或退出 `managed-mode`，或开始下一里程碑前，你 MUST 完成修复并重跑受影响测试验证通过。
- 发现项为 Minor 时 → 你 MAY 在记入任务笔记或 issue tracker 后延后处理。
- 发现项在技术上不成立时 → 你 MUST 引用具体 `file:line`、测试或要求证据予以驳回，不盲目接受也不静默丢弃。
