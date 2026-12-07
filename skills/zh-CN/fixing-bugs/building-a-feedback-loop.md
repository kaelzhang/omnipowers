# 构建反馈回路

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

反馈回路 — 一条不用人工值守、在当前 bug 上变红、修复后变绿的命令。

临时反馈回路产物 — 回放捕获数据、harness 脚本与人参与的脚本；角色为 `scratch`，位置按 `using-omnipowers` 解析，回退路径为 `.omnipowers/debug/`。

## 路径列表 — 从最低成本开始尝试

形成假设前 → 你 MUST 建立能产出所选路径对应红信号的可运行反馈回路：

1. 失败测试 — 在公共或集成接缝处编写测试并由宿主测试运行器执行（红信号：症状断言失败）。
2. HTTP 脚本 — 用 `curl`/`httpie` 请求本地运行的服务（红信号：状态码或响应体错误）。
3. CLI + 快照 diff — 用 fixture 输入运行程序并与已知正确快照对比 stdout、stderr 和退出码（红信号：diff 非空）。
4. 无头浏览器脚本 — 用 UI 自动化断言 DOM、控制台或网络状态（红信号：断言失败）。
5. 追踪或日志回放 — 将捕获的载荷或事件日志隔离回放到目标路径（红信号：输出错误）。
6. 临时 harness — 最小化启动系统并直接调用失败路径（红信号：结果错误）。
7. 性质测试或 fuzz 回路 — 用生成输入检验被破坏的不变量（红信号：找到反例）。
8. 二分 harness — 在提交或输入间返回 `0`（正常）与 `1`（故障）的判定脚本（红信号：退出码 `1`）。
9. 差分回路 — 将同一输入送入两个版本或配置并对比输出（红信号：diff 非空）。
10. 人参与的脚本 — 针对物理硬件、受限凭据或仅用户可达环境的交互式观察采集脚本。

- 创建了临时反馈回路产物时 → 你 MUST 将产物放入解析出的 `scratch` 位置，且 MUST 在调试结束时删除。
- 自动化路径（1–9）仍有未尝试项时 → 你 MUST NOT 退回路径 10。
- 采用路径 10 时 → 脚本 MUST 捕获结构化 `KEY=VALUE` 观察结果，而非只打印操作指令：

```bash
#!/usr/bin/env bash
set -euo pipefail
step()    { printf '\n>>> %s\n' "$1"; read -r -p "    [完成后按回车] " _; }
capture() { local v="$1"; printf '\n>>> %s\n' "$2"; read -r -p "    > " a; printf -v "$v" '%s' "$a"; }
step    "启动应用并登录。"
capture FAILED   "触发<精确操作>。故障是否出现？(y/n)"
capture EVIDENCE "粘贴精确错误消息或错误值（无则填 'none'）："
printf '\nFAILED=%s\nEVIDENCE=%s\n' "$FAILED" "$EVIDENCE"
```

- 具体尝试后全部 10 条路径仍无法复现时 → 你 MUST 停下并按 `confirming-with-the-user` 升级求助，列出已尝试路径并请求复现环境、捕获产物或探针许可，且在缺少反馈回路时 MUST NOT 进入假设阶段。

## 收紧与最小化

- 测试假设前 → 反馈回路 MUST 断言报告指明的精确症状（而非“没有崩溃”），且对确定性 bug MUST 每次给出一致结论（固定时钟、随机种子、文件系统与网络）。
- 设计反馈回路时 → 反馈回路 SHOULD 在数秒内跑完。
- 故障间歇出现时 → 你 MUST 先提高复现率再测试假设，且 MUST NOT 在噪声水平下评判修复是否生效。
- 触发输入包含与故障无关的内容时 → 你 SHOULD 在追踪根因前直接删减或通过二分法缩减为最小触发输入。
