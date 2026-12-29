# 技能地图 — 技能集如何协作

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

技能地图 — 技能范围的索引，以每个技能自己的 `SKILL.md` 为准。

## 主流程 — 构建工作

```
brainstorming → writing-plans → keeping-work-in-flight → finishing-a-development-branch
```

- **brainstorming** — 构建前围绕目标、交付标准和技术方案的闸门，以及按最佳实践、高效地安排怎么做和先后顺序；调用 `overhauling-codebase` 时由 `overhauling-codebase` 接管前置闸门与规划。
- **writing-plans** — 将跨模块目标转为契约级实现计划，并执行书面计划（按 `keeping-work-in-flight` 派发任务，会话内步骤连续成批推进而不中途停顿汇报）。
- **finishing-a-development-branch** — 工作完成并验证后的集成和清理：不问用户地合入目标分支（快进合并直接复用同树有效证据），或在宿主 PR 流程下开 PR，然后移除每个已合并的 worktree；合并冲突归 `resolving-merge-conflicts`。
- **using-git-worktrees** — 两项工作在同一检出目录冲突、检出目录含无关改动或显式请求隔离时确保隔离工作区就绪，跳过多余全量冷编译；不包含集成（`finishing-a-development-branch`）。

## 入口 — 出现问题

- **fixing-bugs** — 复现 bug、崩溃、不稳定测试、回归、构建问题或性能问题，识别根因、修正问题，并排查根因相同的位置；按需加载深入调查的内容。
- **resolving-merge-conflicts** — 在带冲突标记的合并或 rebase 过程中，逐个 hunk 重建意图，不虚构行为。

## 设计时的工具

- **designing-deep-modules** — 模块和接口设计标准：深度、删除测试和双适配器规则；用于设计选择，不构成独立工作流。
- **prototyping** — 用一次性产物回答要运行代码才能解决的设计问题，结论由用户给出；不包含功能初稿。
- **researching** — 使用一手来源与逐条声明引用调查问题（单轮查询直接在回复内附行内引用，多来源或支撑决策的调查交付发现项文件）；不包含设计本身。
- **domain-modeling** — 术语表（默认 `CONTEXT.md`）和经过闸门筛选的 ADR 中的项目语言，范围限于术语漂移和决策记录；仅读取术语表不属于此技能。

## 贯穿全程 — 通用纪律

- **confirming-with-the-user** — 对需求清晰且无阻塞的工作项与无依赖子层（含裁定落档同轮解锁的范围）直接推进而不问做哪几块、是否现在开始或以就绪状态同步收尾，并用通俗语言逐条向用户呈现归属用户的决策（每条消息仅一项，内联完整呈现待决策产物、选项、影响与建议，禁用交互式选择组件）；负责跨技能界定哪些事由用户决定、哪些问题与收尾绝不使用。
- **verification-before-completion** — 每次完成声明前的当前代码树证据与退出码核查，复用同树有效证据并仅读取精简摘要而非整篇全绿日志。
- **honoring-user-requirements** — 长期台账、工作台账及宿主入口要求：会话启动先读、压缩恢复或用户纠正时重读，每项裁定、含规则指令或多轮多约束要求均在行动前逐字记账，在任务返回和完成声明前用证据核验；申诉由 `confirming-with-the-user` 约束。
- **keeping-work-in-flight** — 在启动多项工作、收到用户或同伴解锁答复、每次 agent 返回和轮次结束前统计运行中的工作，为空闲职责范围派发受追踪调用并通过 subagent 委派已解锁范围，同时定期检查在跑任务有无卡死；负责并行派发的独立性闸门以及在全部无阻塞范围已在途后的跨轮次延续。
- **continuous-work-mode** — 由用户明确请求或 `managed-mode` 联动激活的结束前命令闸门，在轮次结束前检查队列，全部检查无发现才算交付；将 `keeping-work-in-flight` 机制化。
- **managed-mode** — 用户明确启用的限时模式：每项裁定都靠调研自行作出而不询问，暂记在临时 `work-state` 中，退出后自动进入 `continuous-work-mode` 并在轮末逐条回放；进入时启用 `continuous-work-mode`。
- **committing-work** — 在里程碑完成或用户请求时组织完整且经验证的提交，采用显式路径与零工具署名，并在轮次结束前推送当前工作分支；不包含集成（`finishing-a-development-branch`）和代码判断（`code-auditing`）。
- **code-auditing** — 里程碑合并/PR/发布前或用户明确请求时的独立代码评审，限定 `merge-base..HEAD` 范围并只报告可行动发现项，不做多轮清单冷启动生成。

## 跨会话

- **writing-handoffs** — 用户明确请求的交接文档，供没有会话上下文的 agent 恢复工作。

## 独立技能

- **writing-skills** — 先测试，再创建或编辑技能。
- **writing-documentation** — 持久仓库 Markdown 文档，每组文档只有一个入口，按任务信号路由到明确文件（文档框架站点遵循框架自身导航模型），并在同次变更中更新；不包含技能（`writing-skills`）、交接（`writing-handoffs`）、术语表或决策记录（`domain-modeling`）。
- **optimizing-context** — 用户明确请求的仓库常驻上下文、知识库加载量或模型输入体积缩减，完整保留每条适用规则与裁定原文，并以闸门校验字节预算与可达性；不包含当前会话压缩（`writing-handoffs`）、单个技能删减（`writing-skills`）和日常文档编辑（`writing-documentation`）。
- **reviewing-architecture** — 用户明确请求的整仓只读深度架构评审，对照七个正交可证伪维度（第一性原理、奥卡姆剃刀、KISS、反战术八股的 DDD 战略边界与不变量内聚、重复代码与散弹修改、行业最佳实践，以及模块内聚、物理隔离与测试分层）建立拓扑图谱并取证，输出可直接供 `overhauling-codebase` 消费的单一去重 `AR-<NN>` `records` 报告；不包含里程碑差异评审或标准清单审计（`code-auditing`）。
- **overhauling-codebase** — 用户明确请求的深度架构重构或批量问题修复，以书面评审报告与明确的向前兼容裁定为前置闸门，先串行搭建并验证隔离的契约骨架，再分模块并行编写并各自基于契约测试，最后在重构专用集成分支上以集成测试收敛后合入主干；不包含常规渐进式计划（`writing-plans`）与日常修 bug（`fixing-bugs`）。
