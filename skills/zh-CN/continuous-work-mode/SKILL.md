---
name: continuous-work-mode
description: 仅在用户明确开启或结束连续工作模式，或 managed-mode 启用与交接它时使用——“进入连续工作模式”、“退出连续工作模式”、带任意动词的“连续工作模式”、“continuous work mode”、“keep going until everything is done, stop asking me”——你 MUST 安装轮次结束闸门，不再为询问是否继续或被动等开工指令而结束轮次，且本技能 MUST NOT 在没有明确请求或 managed-mode 联动时触发
---

# 连续工作模式

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 铁律

```
队列靠命令检查，不靠记忆 — 汇报是最后一步，永远不是交付物
```

## 触发与范围

- 用户在本会话中明确开启连续工作模式，或 `managed-mode` 启用它时 → 你 MUST 在下一项工作前启用模式，不就安装闸门再次请求授权，且 MUST NOT 以启用确认消息结束轮次。
- `managed-mode` 结束交接且不存在用户单独开启的连续工作模式时 → 你 MUST 以托管目标中尚未完成的部分作为 `goal=` 与验收清单保持或启用本模式，MUST 移除从 `managed-mode` 沿用的 `deadline=`，且目标已全部交付并全部检查点无发现时 MUST 立即停用。
- `managed-mode` 结束时已存在用户单独开启的连续工作模式 → 你 MUST 保持用户开启的模式原样延续。
- 用户和 `managed-mode` 均未开启模式时 → 你 MUST NOT 启用模式、安装闸门或询问是否启用。

## 启用与哨兵文件

- 启用、重新启用或停用模式，或轮次结束闸门尚未安装时 → 读 `@installing-the-gate.md` 并照做。

哨兵文件 — `<project-root>/.omnipowers/continuous-mode`，存在时启用模式，不存在时停用模式，字段下方至少包含一条可观察的 `- [ ]` 验收项：

```text
goal=<一行：本模式交付什么>
owner=<当前会话或 conversation ID>            # 可选：立即绑定闸门会话所有权
no_push=1                                    # 可选：仅在用户明确不要推送，或宿主 vcs 约定了别的推送时机或位置时设置
deadline=<YYYY-MM-DDTHH:MMZ>                 # 可选：ISO-8601 UTC 截止时间
defects=<检查清单文件的路径>                 # 可选，可重复
repo=<另一个待监控仓库的路径>               # 可选，可重复
- [ ] <可观察的产品结果 1>
```

- Git 未忽略 `.omnipowers/` 时 → 你 MUST 在写入哨兵文件前将 `.omnipowers/` 加入 `.gitignore`，并将这次改动单独提交。
- 编写验收清单时 → 你 MUST 根据用户已陈述的内容一次性写出端到端可观察的产品结果，且启用时 MUST NOT 开展调研、设计或扩大范围。
- 勾选或更新验收项时 → 生产入口接线、界面对齐、真实输入输出汇或所要求的测试层级尚未完成前，你 MUST NOT 仅凭未接线的底层库、骨架或局部单测将条目勾为 `[x]`；同伴 agent 交付目标内上游产物，或评审与测试暴露出目标内缺口及关联回归时，你 MUST 在 `.omnipowers/continuous-mode` 中补列或重新打开对应的 `- [ ]` 条目。

## 目标纪律与检查点顺序

- 模式已启用时 → 你 MUST NOT 询问是否继续、保留、暂停或结束模式；用户修改目标（或接受你按 `confirming-with-the-user` 提议的新目标）时，你 MUST 改写 `goal=` 与验收清单，且在新目标提议未获答复前 MUST NOT 修改哨兵文件，或在仍有无阻塞验收项时仅为提议新范围而结束轮次。
- 刚启用模式或改写目标与验收清单后 → 你 MUST 立即对未完成验收项运行 `keeping-work-in-flight` 的派发块，不从第 1 项起直接逐项串行硬做。
- 任务返回时或结束轮次前 → 你 MUST 运行 `@checkpoint.sh`（或以报告模式运行已安装的闸门脚本），再针对未完成验收项与检查点发现项运行 `keeping-work-in-flight` 的派发块，并亲自统计仍在运行的工作。

## 合规轮次结束与停用

合规的轮次结束 — 目标已交付、全部验收项均已端到端验证并勾选且全部检查点、受影响测试套件与所需评审均无遗留问题（在同一轮停用模式）；当前所有无阻塞范围均已作为宿主受追踪调用在途运行（或所有无阻塞范围均已执行或在途且剩余未启动项均已按 `confirming-with-the-user` 隔离为等待外部输入）；出现 `confirming-with-the-user` 归属用户的决策；到达 `deadline=` 截止时间；或用户明确要求停止。

- 模式已启用时 → 你 MUST NOT 因合规结束条件以外的原因、进度小结、阶段性任务完成、产出评估或方案后附被动等开工邀约，或 `confirming-with-the-user` 排除的提问与收尾而结束轮次。
- 无法清除某项检查点发现项且闸门放行了本轮时 → 你 MUST 在报告中明确点明这项发现项，而非隐去不提。
- 全部验收项均已端到端验证并勾选且全部检查点、受影响测试套件与所需评审均无遗留问题、`deadline=` 到期（上文 `managed-mode` 结束交接并移除的托管 `deadline=` 除外）、用户结束模式，或会话转向无关任务时 → 你 MUST 在同一轮停用模式（删除哨兵文件、`.omnipowers/continuous-mode.owner`、`.omnipowers/continuous-gate*.last`、hook 注册项及已安装的闸门脚本），未经用户批准 MUST NOT 将既有无关发现项提入验收清单（本次目标内改动引发的测试回归归属当前目标），且 MUST NOT 询问是否保留模式。

## 危险信号 — 停下

| 想法 | 命令 |
| --- | --- |
| “这一步做完了，先汇报进度问问要不要继续。” | 运行 `@checkpoint.sh`，派发无阻塞工作并继续推进。 |
| “所有 `- [x]` 都勾完了，检查点剩下的发现项不管了，直接停用。” | 停用前先清掉所有可清除的检查点发现项；确实无法清除的在报告中点明。 |
| “闸门在停用后没有副作用，hook 先留着。” | 连同哨兵文件一并移除 hook 注册项与已安装脚本。 |
| “要不要先问用户装不装 hook、留不留连续工作模式？” | 绝不询问；启用时直接安装（说明修改的文件），交付后立即停用。 |
