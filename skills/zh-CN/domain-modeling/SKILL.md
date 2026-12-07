---
name: domain-modeling
description: 在项目维护有 CONTEXT.md 或 docs/adr/ 且领域术语与代码冲突，或用户要求开展领域术语建模或记录 ADR 时使用——你 MUST 将含糊术语收敛为单一规范定义
---

# 领域建模

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 四个动作

设计或讨论领域时 → 你 MUST 在每个触发条件出现时执行对应动作。

1. 术语的用法与术语表定义冲突 → 你 MUST 立即指出。
2. 词语含糊或承载多个含义 → 你 MUST 提出一个精确的规范术语，并列明它替代的词语。
3. 有人提出定义或关系 → 你 MUST 构造具体场景来探查边界。
4. 有人就领域如何运作作出声明时 → 你 MUST 检查代码是否一致，并指出所有矛盾。

## 记录已确定的术语

- 在使用术语表的项目中确定术语（或用户要求建立术语表）时 → 你 MUST 在本轮结束前更新 `CONTEXT.md`，将同一轮确定的多个术语合并为一次写入。
- 编写或更新术语表时 → 读 `@context-format.md` 并照做。
- 决策通过下方 ADR 闸门 → 读 `@adr-format.md` 并照做。

## ADR — 三道闸门

- **难以逆转** — 日后更改决策有实际成本。
- **缺少背景就难以理解** — 未来读者会问为何这样做。
- **作过实际权衡** — 存在真实替代方案，并因明确理由选定一个。

决策未满足全部三道闸门 → 你 MUST NOT 创建 ADR。

## 产物位置

- 术语表和 ADR 的产物角色 — `design-docs`，位置按 `using-omnipowers` 解析；回退位置 — 术语表放在**宿主项目根目录**，命名为 `CONTEXT.md`，ADR 放在 `docs/adr/`。
- 放置术语表或 ADR 时 → 它 MUST NOT 位于 `.omnipowers/` 或任何仅供 agent 使用的目录下。

## 按需创建

- 创建产物时 → 你 MUST NOT 提前搭建尚未用到的产物，不创建空的 `CONTEXT.md` 或空的 `docs/adr/`。
- 产物不存在 → 你 MUST NOT 反复提醒。
