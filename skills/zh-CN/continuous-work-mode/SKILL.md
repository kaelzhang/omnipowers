---
name: continuous-work-mode
description: 仅在用户明确开启或结束连续工作模式时使用——“进入连续工作模式”、“退出连续工作模式”、带任意动词的“连续工作模式”、“continuous work mode”、“keep going until everything is done, stop asking me”——你 MUST 安装轮次结束闸门，不再为询问是否继续而结束轮次，且本技能 MUST NOT 在没有明确请求时触发
---

# 连续工作模式

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 铁律

```
队列靠命令检查，不靠记忆 — 汇报是最后一步，永远不是交付物
```

## 触发与范围

- 用户在本会话中明确开启连续工作模式，或 `managed-mode` 启用它时 → 你 MUST 在下一项工作前启用模式，不就安装闸门再次请求授权，且 MUST NOT 以启用确认消息结束轮次。
- 用户和 `managed-mode` 均未开启模式时 → 你 MUST NOT 启用模式、安装闸门或询问是否启用。

## 启用与哨兵文件

- 轮次结束闸门尚未安装时 → 读 `@installing-the-gate.md` 并照做。

哨兵文件 — `<project-root>/.omnipowers/continuous-mode`，存在时启用模式，不存在时停用模式，字段下方至少包含一条可观察的 `- [ ]` 验收项：

```text
goal=<一行：本模式交付什么>
base=<模式开始时的提交 SHA>
require_push=1                               # 可选：仅在用户要求推送，或非 managed-mode 下宿主 vcs 要求推送时设置
deadline=<YYYY-MM-DDTHH:MMZ>                 # 可选：ISO-8601 UTC 截止时间
defects=<检查清单文件的路径>                 # 可选，可重复
repo=<另一个待监控仓库的路径>               # 可选，可重复
- [ ] <可观察的产品结果 1>
```

- Git 未忽略 `.omnipowers/` 时 → 你 MUST 在写入哨兵文件前将 `.omnipowers/` 写入 `<git-common-dir>/info/exclude`（通过 `git rev-parse --git-common-dir` 解析），且 MUST NOT 修改受追踪的 `.gitignore`。
- 编写验收清单时 → 你 MUST 根据用户已陈述的内容一次性写出可观察的产品结果，启用时 MUST NOT 开展调研、设计或扩大范围，并在每项落地时 MUST 将它勾选。

## 目标纪律与检查点顺序

- 模式已启用时 → 你 MUST NOT 询问是否继续、保留、暂停或结束模式；用户修改目标（或接受你按 `confirming-with-the-user` 提议的新目标）时，你 MUST 改写 `goal=` 与验收清单，且在提议未获答复前 MUST NOT 修改哨兵文件，或在仍有无阻塞验收项时仅为提议新范围而结束轮次。
- 任务返回时或结束轮次前，在深入阅读返回报告或撰写回复前 → 你 MUST 先运行 `@checkpoint.sh`（或以报告模式运行已安装的闸门脚本），再针对未完成验收项与检查点发现项运行 `keeping-work-in-flight` 的派发块，并亲自统计仍在运行的工作。

## 合规轮次结束与停用

合规的轮次结束 — 目标已交付且全部验收项均已勾选（在同一轮停用模式，并将剩余非目标检查点事项作为后续事项报告）；出现 `confirming-with-the-user` 归属用户的决策；`managed-mode` 退出；到达 `deadline=` 截止时间；或用户明确要求停止。

- 模式已启用时 → 你 MUST NOT 因合规结束条件以外的原因、进度小结、阶段性任务完成，或为询问 `confirming-with-the-user` 排除提问的事项而结束轮次。
- 无法清除某项检查点发现项且闸门放行了本轮时 → 你 MUST 在报告中明确点明这项发现项，而非隐去不提。
- 全部验收项均已勾选、`deadline=` 到期、用户结束模式、`managed-mode` 退出，或会话转向无关任务时 → 你 MUST 在同一轮停用模式（删除哨兵文件、`.omnipowers/continuous-mode.owner`、`.omnipowers/continuous-gate*.last`、hook 注册项及已安装的闸门脚本），未经用户批准 MUST NOT 将非目标检查点发现项提入验收清单，且 MUST NOT 询问是否保留模式。

## 危险信号 — 停下

| 想法 | 命令 |
| --- | --- |
| “这一步做完了，先汇报进度问问要不要继续。” | 运行 `@checkpoint.sh`，派发无阻塞工作并继续推进。 |
| “`.omnipowers/` 没被忽略，我把它加进 `.gitignore`。” | 写入 `<git-common-dir>/info/exclude`，不动受追踪的 `.gitignore`。 |
| “所有 `- [x]` 都勾完了，但检查点还列着非目标后续提示。” | 在本轮直接停用模式，把非目标事项作为后续事项报告。 |
| “闸门在停用后没有副作用，hook 先留着。” | 连同哨兵文件一并移除 hook 注册项与已安装脚本。 |
| “要不要先问用户装不装 hook、留不留连续工作模式？” | 绝不询问；启用时直接安装（说明修改的文件），交付后立即停用。 |
