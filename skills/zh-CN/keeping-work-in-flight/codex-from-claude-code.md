# 从 Claude Code 派发 Codex

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

<!-- 覆盖记录（Kael，2026-10-24）：本文件和 dispatch-mechanics.md 中关于脱离形式的规则按用户的明确指令加入，覆盖了 writing-skills 要求先有一次失败的无技能基线的规定；Codex 基线对照组没有复现脱离式启动。 -->

范围 — Claude Code agent 将 `codex exec` 作为 subagent 启动（`Codex 轮次`）。

## 启动与工作区

- 启动 N 个 Codex 轮次时 → 你 MUST 发出 N 个独立的 `run_in_background: true` 的 `Bash` 调用且命令本身直接为 `codex exec`，且 MUST NOT 将命令包进循环、子 shell、包装脚本、监控进程、`nohup`、`disown` 或 `setsid`；用户或宿主指定且不脱离受追踪调用的资源控制前缀 MAY 置于 `codex exec` 之前：

```bash
codex exec -m <model> -c model_reasoning_effort=<effort> -s <sandbox> -C <workdir> -o <last-message-file> - < <brief-file>
```

- 构造命令时 → stdin MUST 来自 `- < <brief-file>` 或 `</dev/null`，`-m` 与 `model_reasoning_effort` MUST 遵循用户或宿主指令，`<workdir>` 位于受信任 git 仓库以外时 MUST 加上 `--skip-git-repo-check`，且并发轮次 MUST 使用互不相同的 `-o` 文件与报告路径。
- 并发轮次互不冲突时 → `-C` MUST 指向当前工作区；两项轮次的工作互相冲突时，`-C` MUST 指向各自独立的 worktree，并在派发前将目标分支更新或尚未合并的依赖分支合入对应 worktree（且 MUST NOT 为此把尚未合并的依赖分支提前合入目标分支）。

## 沙箱

- 轮次仅读取文件时 → 你 SHOULD 使用 `-s read-only`，仅在需要写入或受限系统调用时升级；轮次写文件、构建或运行测试时 → 你 SHOULD 使用 `-s workspace-write`，仅在需要受限系统调用或访问网络时升级。
- 轮次在 `-s workspace-write` 下运行时 → 轮次简报 MUST 指示 Codex 在 `ps` 或 `sysctl` 被拒时报告 `"cannot prove"`（绝不报告 `0`）。
- 轮次绑定 Unix socket、启动待观察守护进程、统计进程、读取 `sysctl` 或访问网络时 → 你 MUST 使用 `-s danger-full-access` 并在简报中写明原因；`-s workspace-write` 下出现 `Operation not permitted` 时，在用 `-s danger-full-access` 重跑前你 MUST NOT 将失败归因于环境。

## 简报契约

- 编写轮次简报时 → 简报 MUST 写明：(1) 调用方计划分配的精确可写路径（同一模块一并分配生产代码与测试路径时均可编辑），别的路径一律禁改，声明轮次 MUST NOT 弱化断言、缩小输入、跳过或删除已有测试，发现职责外文件或已有测试有误时停下报告；(2) 不创建或切换分支，不提交（`overhauling-codebase` 的模块执行者除外），不推送，不添加任何署名行；(3) 获准执行构建或测试时仅限单次工具调用内完成的前台步骤（不用 `&`、`nohup` 或轮询循环），被工具转入后台的命令须在报告中记录完整命令行、日志路径与工作目录；(4) 位于可提交目录以外的报告路径，要求未完成事项如实写入报告，并声明轮次 MUST NOT 悄悄缩小范围。

## 结果、存活检查与并发

- 轮次最终退出通知到达前 → 你 MUST NOT 读取结果或触碰对应 worktree；退出后 → 你 MUST 读取 `-o` 文件与报告文件（MUST NOT 依赖 harness 捕获的 stdout），并 MUST 按 `verification-before-completion` 核验结果声明（沙箱缺权限时在宿主环境补跑关键检查，不盲目重跑已在同一环境记录退出码的检查）。
- 在卡死检查中核查 Codex 进程存活时 → 你 MUST 运行 `ps ax -o command=` 并按第一列匹配 `$1 ~ /codex$/`（不在前面加列，也不按参数字符串匹配）。
- 停止轮次时 → 你 MUST 使用 `TaskStop`（MUST NOT 使用 `kill` 或 `pkill`），若仍有残留 Codex 进程则按可执行文件列与 worktree 路径确认并告知用户，先检查半成品改动再决定保留或丢弃，且 MUST NOT 对别的轮次可能正在写入的路径运行 `git restore` 或 `git reset`。
- 独立 worktree 中的并发轮次实际执行 `cargo` 命令时 → 每个 worktree MUST 设置各自独立的 `CARGO_TARGET_DIR`。
- 两个并发轮次在同一工作区内触及重叠路径，或在同一包内执行构建时 → 你 MUST NOT 让它们同时运行。
