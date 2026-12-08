# 技能地图 — 技能集如何协作

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

技能地图 — 技能范围的索引，以每个技能自己的 `SKILL.md` 为准。

## 主流程 — 构建工作

```
brainstorming → writing-plans → keeping-work-in-flight → finishing-a-development-branch
```

- **brainstorming** — 构建前围绕目标、交付标准和技术方案的闸门，以及按最佳实践、高效地安排怎么做和先后顺序；调用 `overhauling-codebase` 时由 `overhauling-codebase` 接管前置闸门与规划。
- **writing-plans** — 将跨模块目标转为契约级实现计划，并执行书面计划（独立模块按 `keeping-work-in-flight` 并行，耦合步骤在会话内批量连续实现）。
- **finishing-a-development-branch** — 工作完成并验证后的集成和清理：不问用户地合入目标分支（快进合并直接复用同树有效证据），或在宿主 PR 流程下开 PR，然后移除每个已合并的 worktree；合并冲突归 `resolving-merge-conflicts`。
- **using-git-worktrees** — 在多 agent 并行写入、深度重构、检出目录含无关改动或显式请求隔离时确保隔离工作区就绪，跳过多余全量冷编译；不包含集成（`finishing-a-development-branch`）。

## 入口 — 出现问题

- **fixing-bugs** — 复现 bug、崩溃、不稳定测试、回归、构建问题或性能问题，识别根因、修正问题，并排查根因相同的位置；按需加载深入调查的内容。
- **resolving-merge-conflicts** — 在带冲突标记的合并或 rebase 过程中，逐个 hunk 重建意图，不虚构行为。

## 设计时的工具

- **designing-deep-modules** — 模块和接口设计标准：深度、删除测试和双适配器规则；用于设计选择，不构成独立工作流。
- **prototyping** — 用一次性产物回答要运行代码才能解决的设计问题，结论由用户给出；不包含功能初稿。
- **researching** — 使用一手来源与逐条声明引用调查问题（单轮查询直接在回复内附行内引用，多来源或支撑决策的调查交付发现项文件）；不包含设计本身。
- **domain-modeling** — 术语表（默认 `CONTEXT.md`）和经过闸门筛选的 ADR 中的项目语言，范围限于术语漂移和决策记录；仅读取术语表不属于此技能。

## 贯穿全程 — 通用纪律

- **confirming-with-the-user** — 向用户呈现归属用户的决策，包含选项、影响与建议，互不依赖的决策同轮合并分组并支持链接引用已交付产物；负责跨技能界定哪些事由用户决定、哪些问题绝不提问。
- **verification-before-completion** — 每次完成声明前的当前代码树证据与退出码核查，复用同树有效证据并仅读取精简摘要而非整篇全绿日志。
- **honoring-user-requirements** — 长期台账、跨轮次工作台账及宿主入口要求：会话启动和压缩恢复时先读，长期或多约束要求逐字留档，完成声明前统一用证据核验；申诉由 `confirming-with-the-user` 约束。
- **keeping-work-in-flight** — 统计运行中的工作，为每个空闲的职责范围派发一次受追踪的调用，并在每次 agent 返回和轮次结束前读取；负责并行派发的独立性闸门和跨轮次延续。
- **continuous-work-mode** — 用户明确激活的结束前命令闸门，在轮次结束前检查队列，仅在验收项清零准备收尾时运行全仓未引用符号扫描；将 `keeping-work-in-flight` 机制化。
- **managed-mode** — 用户明确启用的限时模式：每项裁定都靠调研自行作出而不询问，记录后在退出时以单张汇总表一次性回放；启用 `continuous-work-mode`。
- **committing-work** — 在里程碑完成或用户请求时组织完整且经验证的提交，采用显式路径与零工具署名，默认将提交保留在本地（除非用户要求或宿主声明推送）；不包含集成（`finishing-a-development-branch`）和代码判断（`code-auditing`）。
- **code-auditing** — 里程碑合并/PR/发布前或用户明确请求时的独立代码评审，限定 `merge-base..HEAD` 范围并只报告可行动发现项，不做多轮清单冷启动生成。

## 跨会话

- **writing-handoffs** — 用户明确请求的交接文档，供没有会话上下文的 agent 恢复工作。

## 独立技能

- **writing-skills** — 先测试，再创建或编辑技能。
- **writing-documentation** — 持久仓库 Markdown 文档，每组文档只有一个入口，按任务信号路由到明确文件（文档框架站点遵循框架自身导航模型），并在同次变更中更新；不包含技能（`writing-skills`）、交接（`writing-handoffs`）、术语表或决策记录（`domain-modeling`）。
- **optimizing-context** — 用户明确请求的仓库常驻上下文、知识库加载量或模型输入体积缩减，完整保留每条适用规则与裁定原文，并以闸门校验字节预算与可达性；不包含当前会话压缩（`writing-handoffs`）、单个技能删减（`writing-skills`）和日常文档编辑（`writing-documentation`）。
- **reviewing-architecture** — 用户明确请求的整仓只读深度架构评审，对照六个正交可证伪维度（第一性原理、奥卡姆剃刀、KISS、反战术八股的 DDD 战略边界与不变量内聚、重复代码与散弹修改、行业最佳实践）建立拓扑图谱并取证，输出可直接供 `overhauling-codebase` 消费的单一去重 `AR-<NN>` `records` 报告；不包含里程碑差异评审或标准清单审计（`code-auditing`）。
- **overhauling-codebase** — 用户明确请求的深度架构重构或批量问题修复，以书面评审报告与明确的向前兼容裁定为前置闸门，在窄上下文并行模块简报下零编译零测试写完全部已确认根因代码与回归测试并冻结既有公共接口测试文件（根因未确认的偶发故障推迟到阶段 5 复现），随后在一次集中的编译与测试阶段统一收敛，再先提交后执行里程碑评审；不包含常规渐进式计划（`writing-plans`）与日常修 bug（`fixing-bugs`）。
