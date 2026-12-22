# 提交说明回退约定

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

可用类型 — `feat`、`fix`、`docs`、`test`、`refactor`、`perf`、`style`、`build`、`ci`、`chore`、`revert`。

范围 — 发生改动的模块、包、服务、子系统或文档区域。

## 模板

```text
<type>(<范围>): <祈使句摘要>

<当前行为缺口、本次改动方案及已运行的验证>

BREAKING CHANGE: <破坏兼容性时调用方的迁移步骤>
```

## 规则

- 编写标题行时 → 你 MUST 采用 `<type>(<范围>): <祈使句摘要>`（全仓范围改动用 `<type>: <祈使句摘要>`），从可用类型中取值，使用祈使动宾短语，且不以句号结尾。
- 编写标题行时 → 你 SHOULD 将长度控制在 72 个字符以内，仅在不可拆分的标识符或必填前缀放不下时超出。
- 填写 `<范围>` 时 → 你 MUST NOT 使用 agent、模型、助手、工具或运行环境的名称。
- 仅凭 diff 无法看清改动动机时 → 你 MUST 附上独立成文的正文，写明问题缺口、改动方案与已运行的验证，且不引用聊天记录或私人笔记。
- 否决过重要备选设计方案时 → 正文 SHOULD 写明放弃的方案与技术取舍，仅在已链接的设计文档中已有记录时省略。
- 提交破坏向后兼容性时 → 你 MUST 在标题 `:` 前标记 `!` 或在文末添加 `BREAKING CHANGE:` 尾注。
