---
name: brainstorming
description: 构建功能、行为变更、脚手架或重构前使用——你 MUST 在写代码前用一行陈述目标与交付标准（「终极目标」「交付标准」），并敲定多选项技术方案、重大风险或阻塞项
---

# 头脑风暴

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 范围与构建前闸门

```
用一行陈述目标和交付标准，否则先确定两者
```

- `refactoring-architecture` 已调用时 → 重构前置闸门与规划 MUST 由 `refactoring-architecture` 接管，替代本技能。
- 写代码前 → 你 MUST 能用一行陈述工作要达成什么以及完成时的可观察条件，并 MUST 按 `confirming-with-the-user` 敲定任何尚不明确的目标、交付标准或归属用户的技术方案决策。
- 目标、交付标准与 `confirming-with-the-user` 中归属用户的决策均已敲定时 → 你 MUST NOT 请求开工许可、设计评审、计划签核，或询问 `confirming-with-the-user` 排除提问的任何问题。

## 技术方案与高效执行

- 选择或推荐技术方案时 → 你 MUST 选择符合项目所在行业成熟实践及现有范式与约定的方案，且 MUST NOT 仅因实现更快、测试更容易或能避开沟通而选择次优方案。
- 难以逆转的选择缺少成熟模式、且无法从已加载来源确认现行实践时 → 你 MUST 按 `researching` 向权威一手来源查证，不以记忆作为依据。
- 成熟领域的日常工作涉及你已能回答的问题时 → 你 MUST NOT 花时间额外调研。
- 动手构建前 → 你 MUST 按领域概念（不仅按关键词）搜索现有能力，指出与已记录项目决策的任何矛盾而不默默覆盖，并在请求跨越多个独立子系统时先拆分范围。
- 安排执行顺序与交付工作时 → 你 MUST 按 `keeping-work-in-flight` 并行推进独立范围、按 `verification-before-completion` 复用同输入有效证据，且 MUST NOT 降低目标、交付标准或技术方案（若明知采取捷径则在交付消息中明确告知用户）。
- 设计涉及跨子系统或对外公开模块接口、且存在并不明显的结构取舍时 → 读 `@design-it-twice.md` 并照做。
- 推理和调研无法解决设计问题时 → 你 MAY 按 `prototyping` 构建一次性原型来回答。

## 目标记录

目标记录 — 已敲定的目标、交付标准与技术方案决策，作为按 `using-omnipowers` 解析位置的 `design-docs` 产物存放，回退路径为 `docs/design/YYYY-MM-DD-<topic>.md`。

- 目标不借助文档也能清晰陈述且工作在本轮完成时 → 你 MUST NOT 创建目标记录文件。
- 编写目标记录或据此构建时 → 你 MUST NOT 等待目标记录获批，也不重复评审已写好的目标记录。
