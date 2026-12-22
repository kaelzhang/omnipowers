---
name: domain-modeling
description: 在项目维护有 CONTEXT.md 或 docs/adr/ 且领域术语与代码冲突，或用户要求开展领域术语建模或记录 ADR 时使用——你 MUST 将含糊术语收敛为单一规范定义
---

# 领域建模

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 四个动作

- 设计或讨论领域时，术语用法与术语表定义冲突 → 你 MUST 立即指出冲突。
- 领域用词含糊或承载多重含义时 → 你 MUST 提出一个规范术语，并列明被替代的同义词。
- 有人提出领域定义或关系时 → 除非既有代码或领域标准已使边界清晰无歧义，否则你 SHOULD 用具体边界场景探查定义边界。
- 有人就领域运作方式作出声明时 → 你 MUST 核对代码是否一致，并指出任何矛盾。

## 记录结论与 ADR 三道闸门

- 在使用术语表的项目中确定术语（或用户要求建立术语表）时 → 你 MUST 在本轮结束前按下方解析出的术语表路径写入更新，并将同轮确定的多个术语合并为一次写入。
- 编写或更新术语表时 → 读 `@context-format.md` 并照做。
- **ADR 三道闸门** — 决策同时满足：（1）日后逆转代价高；（2）缺少背景会令未来读者费解；以及（3）在真实替代方案间作过具体取舍。
- 决策未同时满足全部三道 ADR 闸门时 → 你 MUST NOT 创建 ADR。
- 决策同时满足全部三道 ADR 闸门时 → 读 `@adr-format.md` 并照做。

## 产物位置与按需创建

- 术语表与 ADR 产物角色 — `design-docs`，位置按 `using-omnipowers` 解析；回退路径为宿主项目根目录下的 `CONTEXT.md`（术语表）与 `docs/adr/`（ADR）。
- 放置或初始化产物时 → 你 MUST NOT 将术语表或 ADR 放入 `.omnipowers/` 或任何仅供 agent 使用的目录，不提前创建空的 `CONTEXT.md` 或 `docs/adr/`，也不在产物缺失时反复提醒。
