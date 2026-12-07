---
name: managed-mode
description: 仅在用户明确开启或结束托管模式时使用——“进入托管模式”、“请进入 4 小时的托管模式”、“退出托管模式”、带任意动词的“托管模式”、“managed mode”——你 MUST 通过调研自己作出每项裁定而不询问用户，记录下来，在模式结束后把记录回放给用户，且本技能 MUST NOT 在没有明确请求时触发
---

# 托管模式

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 铁律

```
靠调研裁定，从不靠询问 — 每项裁定都记录，事后回放
```

## 触发与托管状态

- 用户在本会话中明确开启托管模式时 → 你 MUST 在下一项工作前进入模式；用户未明确请求时 → 你 MUST NOT 进入模式或询问是否进入。

托管状态 — `<project-root>/.omnipowers/managed-mode`，存在时托管模式处于开启状态：

```text
start=<进入时 `date -u +%Y-%m-%dT%H:%MZ` 的输出>
deadline=<start 加上用户说明的时长；未说明时加 10 小时>
record=<裁定记录的路径>
```

- 进入模式时 → 你 MUST 写入 `.omnipowers/managed-mode`，并 MUST 为用户陈述的目标（未陈述时为当前进行中的工作）启用 `continuous-work-mode`（将同一 `deadline=` 写入哨兵文件）。
- 每次运行 `continuous-work-mode` 检查点时 → 你 MUST 用最新 `date -u` 输出对比 `deadline=`，而非凭记忆判断。

## 裁定、推迟的操作与范围

裁定 — `confirming-with-the-user` 规定归属用户的任何决策。

- 托管模式开启期间 → 你 MUST NOT 向用户请求裁定或为等待裁定而结束轮次；你 MUST 按 `researching` 调研业界在同类场景下的权威实践（宿主提供深度调研工具时一并使用），结合项目已验证现状作出决定，把长期架构、设计优雅度与成熟最佳实践排在开发成本前面（开发成本 MUST NOT 决定裁定结果）。
- 某个技能要求确认产物位置时 → 你 MUST 不询问用户，直接采用按 `using-omnipowers` 解析出的位置（优先采用第 3 步已存在且无歧义的目录，否则采用第 4 步技能回退路径），并 MUST 将这一选择记入裁定记录。
- 操作属于 `confirming-with-the-user` 归为难以撤销或对外可见的操作时 → 托管模式开启期间你 MUST NOT 执行，MUST 将它记为推迟的操作，且存在可逆替代路径时 MUST 沿可逆路径继续推进。
- 工作超出当前目标范围（含 `fixing-bugs` 同类排查在目标范围外发现的位置）时 → 你 MUST NOT 动手修改，并 MUST 将它记为建议新目标。

## 裁定记录

裁定记录 — 按 `using-omnipowers` 解析的 `design-docs` 产物（回退路径为 `docs/design/YYYY-MM-DD-managed-rulings.md`），每项裁定、推迟的操作或建议新目标各占一条：

```markdown
## M<n> — <原本要问用户的问题>
- 类型：裁定 | 推迟的操作 | 建议新目标
- 调研：<一手来源，附引用>
- 选项：<每个选项与对应影响>
- 选择：<选项> — 理由：<理由>
- 范围：<触及的路径与符号，或“已推迟”>
- 回退：<用户否决时如何撤回>
```

- 作出裁定时 → 你 MUST 先写下对应条目再付诸实施，并在落地后将实际触及的路径与符号更新到 `范围：` 字段。

## 退出与回放

- 已过 `deadline=` 截止时间时 → 你 MUST 完成并提交手头这一步，不再启动新工作并退出；用户结束模式或 `continuous-work-mode` 因交付而停用时 → 你 MUST 立即退出。
- 退出时 → 你 MUST 停用 `continuous-work-mode`、删除 `.omnipowers/managed-mode`，并在单张汇总表中一次性呈现全部记录条目、实际改动范围与每项的撤回代价，供用户整批确认或点名要撤回的编号。
- 用户否决某项已记录的选择时 → 你 MUST 干净地撤回这项裁定对应的代码与配置改动（使用定向编辑，或仅在改动独占单次提交时使用 `git revert`），按用户的选择实现并重新验证。

## 危险信号 — 停下

| 想法 | 命令 |
| --- | --- |
| “这项选择会定下 schema，归用户拍板，我先停下等答复。” | 调研并按架构质量自行裁定，记录 `M<n>` 后继续推进。 |
| “托管模式不是 `continuous-work-mode` 的触发词。” | 进入托管模式会自动启用 `continuous-work-mode`。 |
| “`design-docs` 路径得先问过用户确认。” | 按 `using-omnipowers` 解析（优先第 3 步已有目录，否则第 4 步回退路径）并记录。 |
| “排查在目标范围外发现了另一处，顺手一起修了。” | 保持目标范围外代码不动，记为“建议新目标”。 |
| “收尾顺手把旧表删了或直接推送到远端。” | 推迟不可逆或对外可见的操作并记入裁定记录。 |
