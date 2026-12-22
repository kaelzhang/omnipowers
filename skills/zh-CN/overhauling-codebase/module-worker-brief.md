# 模块执行者简报

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

- 编写模块 subagent 简报时 → 你 MUST 仅包含目标模块的映射行与归属发现项编号、锁定的契约包、所消费的精确契约包、独占可写的实现与模块测试路径、测试依赖说明及本模块检查清单。
- 编写模块 subagent 简报时 → 你 MUST NOT 粘贴无关模块源码、全仓历史说明或宿主启动时已自动注入的入口文件。
- 执行模块 subagent 简报时 → 执行者 MUST 在当前工作区的重构专用集成分支上工作，MUST 基于本模块契约并用契约替身替代别的模块独立运行测试（归属的已确认根因 bug 先按 `fixing-bugs` 复现到红），并 MUST 在重构专用集成分支上按显式路径独立提交归属文件（遇短暂 git 索引锁竞争时重试）。
- 本模块的测试依赖另一尚未完成模块的重构结果时 → 执行者 MAY 在重构专用集成分支上提交未测试的归属文件，并报告所等待的依赖模块以便后续测试。
- 执行模块 subagent 简报时 → 执行者 MUST NOT 编辑独占可写路径以外的任何路径、新建 worktree，或为根因未确认的发现项编写猜测性补丁。
- 完成本模块需要修改别的模块文件时 → 执行者 MUST 停下并返回 `BLOCKED (ISOLATION FAILURE)`，写明冲突路径。
- 完成本模块需要修改已锁定契约时 → 执行者 MUST 停下并返回 `BLOCKED (CONTRACT CHANGE)`，写明具体契约缺口。

## 简报模板

```markdown
# 模块治理简报：<target-module-name>

## 1. 范围、发现项与映射
- 归属发现项编号与处置方式：`<finding-IDs | merge | split | rewrite | delete | in-place fix>`
- 吸收 / 替换的旧模块（如有）：`<legacy-paths-or-none>`
- 兼容策略：`<backward-compatible | non-backward-compatible-100%-clean>`
- 独占可写的实现路径：`<glob-list>`
- 独占可写的模块测试路径：`<glob-list>`
- 测试是否依赖别的模块的重构结果：`<none | module-name>`

## 2. 锁定契约（逐字原样使用）
- 实现的契约包：`<contract-package-path>`
- 消费的契约包：`<consumed-contract-package-paths>`

## 3. 独立契约测试与提交
- 基于本模块契约并用契约替身替代别的模块编写并运行本模块的独立契约测试；归属的已确认根因 bug 先按 `fixing-bugs` 复现到红。
- 在重构专用集成分支上仅按显式路径提交你的独占可写路径（遇短暂 git 索引锁竞争时重试）。若第 1 节标明测试依赖尚未完成的模块，先做未测试提交并返回 `DONE (AWAITING DEPENDENCY TESTS: <module>)`。

## 4. 模块检查清单
- [ ] `<具体实现、契约测试或旧代码清理条目 1>`
- [ ] `<具体实现、契约测试或旧代码清理条目 2>`

## 5. 硬性禁令与返回契约
- 你 MUST NOT 修改独占可写路径以外的任何文件或新建 worktree。
- 若需触碰别的模块文件，停下并返回 `BLOCKED (ISOLATION FAILURE: <paths>)`。
- 若已锁定契约需要变更，停下并返回 `BLOCKED (CONTRACT CHANGE: <gap>)`。
- 返回消息控制在 15 行以内：`DONE | DONE (AWAITING DEPENDENCY TESTS: <module>) | BLOCKED (...)`、提交哈希、改动文件列表与测试摘要。
```
