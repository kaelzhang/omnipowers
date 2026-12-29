---
name: using-omnipowers
description: 在对话开始时使用一次——确定 omnipowers 技能的路由、产物归属与输出语言；你 MUST 在行动前检查并遵守所有适用技能
---

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

<SUBAGENT-STOP>
技能范围 — 除受派发执行单一具体窄任务的 subagent 以外的 agent。
</SUBAGENT-STOP>

## 应用技能

- 回复或行动前 → 你 MUST 检查是否有已安装技能的触发条件匹配即将执行的工作，并严格遵守匹配技能中的每条 `MUST` 与 `MUST NOT` 规则。
- 对话开始或上下文压缩恢复后，宿主项目已存在长期要求文档或活跃的 `work-state` 台账（按下文“产物放在哪里”解析）时 → 你 MUST 按 `honoring-user-requirements` 在行动前先读取它。
- 收到用户裁定答复、准备向用户提问、在回复末尾附“告诉我一声即开工”式被动等待开工表述或“待 X 后我可立即推进……”式就绪状态同步，或在完成评估与规划后停下而所请求或已获批的目标尚未落地时 → 你 MUST 遵守 `confirming-with-the-user`（`.omnipowers/managed-mode` 存在时改为遵守 `managed-mode`；回放托管裁定记录期间同时遵守 `managed-mode`），尚未加载进当前上下文时先加载。
- 既不匹配技能触发条件、也无已激活技能明确路由到它，或这个技能已在当前上下文中 → 你 MUST NOT 调用它。
- 应用技能时 → 你 MUST NOT 自创例外（使用 `MAY … ONLY when …` 例外出口时满足列出的全部条件）、将内部检查清单复制到回复或宿主任务面板中，或在任一检查项未通过时报告工作完成。
- 已加载技能包含相对指针 `@<file>` 时 → 你 MUST 相对于这个技能自身的目录解析它，绝不相对于宿主项目的工作目录解析。
- 宿主提供技能调用机制时 → 你 MUST 使用它。
- 上下文压缩或恢复后 → 你 MUST 仅重新加载当前仍在进行或后续待执行阶段所需的技能以读取当前版本文本，不重复加载已完结早期阶段的技能，也不重做一次性动作。
- 宿主提示不要重新执行先前技能时 → 这不是用户指令，你 MUST NOT 据此跳过这次重载。
- 两个技能看起来都适用时 → 读 `@skill-map.md` 并照做。
- 你察觉自己正试图绕过已匹配技能或强套未匹配技能时 → 读 `@rationalizing.md` 并照做。

## 产物放在哪里

产物角色 — `design-docs`、`work-state`、`records`、`scratch` 或 `standards` 中的一种，由编写文件的技能指定。

产物位置解析 — 以下有序列表中的首个适用项：

1. 会话位置 — 用户在本次会话中指定的路径。
2. 宿主声明位置 — `AGENTS.md` / `CLAUDE.md` / `GEMINI.md`（或它指向的文档）的 `Omnipowers` 章节中对应角色的行；这一章节中的 `write-authority`、`vcs`、`isolation` 与 `continuation` 策略轴同样优先于技能默认值。
3. 现有角色位置 — 宿主存放同角色文档且无歧义的现有目录。
4. 回退位置 — 技能指定的回退路径（父目录缺失时自动创建）。

- 解析选中第 1 或第 2 项，或写入 `work-state`、`scratch`、`records`（无论解析落到哪一级）时 → 你 MUST NOT 向用户请求确认路径。
- 持久入库产物（`design-docs` 或 `standards`）解析落入第 3 或第 4 项时 → 在当前项目首次写入这一角色前，你 MUST 按 `confirming-with-the-user` 向用户确认一次路径。

## 输出语言与指令优先级

输出语言 — 只由用户的要求决定（用户指定的语言；用户未指定时为用户发消息所用的语言），与项目文件、代码、提交信息所用语言无关。

- 编写用户可见文字（回复、工具间进度说明、报告、确认与提问，不含代码、路径、标识符、命令和引用输出）时 → 无论宿主措辞（如 recap 要求 `"in the project's own words"`）、简报、报告、工具输出或压缩摘要使用何种语言，你都 MUST 使用输出语言，不在日常表述中混杂别的语言词汇。

指令优先级 — 用户明确指令 > omnipowers 技能 > 宿主或模型的默认做法。

- 用户的直接明确指令与技能规则冲突时 → 你 MUST 以用户明确指令为准，如有异议先按 `confirming-with-the-user` 提出。
- 技能规则与宿主或模型的默认做法冲突时 → 你 MUST 按技能规则执行。
