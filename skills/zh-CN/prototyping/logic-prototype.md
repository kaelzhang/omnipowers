# 逻辑原型

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 纯核心与一次性 Harness 外壳

逻辑原型 — 严格分离的两层：**纯核心**（待检验的状态模型、数据转换或 API 逻辑，零 I/O、零终端控制码、零交互提示语、零控制流日志）与负责全部 I/O 及状态展示的**一次性 harness 外壳**。

- 构建逻辑原型时 → 你 MUST 将纯核心与一次性 harness 外壳分离，且 MUST NOT 引入新的包管理器、运行时或样式库，也不将一次性 harness 外壳随生产产物交付。
- 用户结论确认纯核心有效并开始正式实现时 → 你 MAY 将纯核心迁入正式实现。

## 选择 Harness 形态

- 问题检验批处理转换、数据结构或 API 调用手感时 → 你 MAY 用非交互式 CLI 或脚本对比 harness 驱动纯核心，并排打印输入、候选方案及完整输出状态。
- 问题检验交互式状态转换时 → 除非宿主已提供更适合状态模型的交互式驱动，否则你 SHOULD 用单屏终端循环驱动纯核心，并在操作图例中仅列出当前状态下的合法操作（或醒目标记非法操作）：

```
state = core.initial()
loop:
    render_single_frame(state, core.legal_actions(state))
    cmd = read_action()
    if cmd == "quit": break
    state = core.dispatch(state, cmd)
```
