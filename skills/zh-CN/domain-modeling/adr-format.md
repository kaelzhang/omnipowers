# ADR 格式

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 模板

```md
# {概括决策的短标题}

{YYYY-MM-DD}

{一段话：背景、决策和理由，包含选择的代价或排除的选项。}
```

- 模板外的章节、标题或字段没有实质内容时 → 你 MUST NOT 添加。
- 未选方案日后很可能被重新提出时 → 你 MAY 添加**替代方案**章节。
- 不明显的后续影响需持久留档时 → 你 MAY 添加**后果**章节。
- 既有决策重新进入讨论时 → 你 MAY 添加**状态**字段（`accepted | superseded by ADR-NNNN`）。
