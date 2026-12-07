# 模块执行者简报（阶段 4）

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

- 编写阶段 4 的 subagent 简报时 → 你 MUST 仅包含目标模块的映射行、锁定的目标契约、直接调用的相邻接口精确签名、独占可写路径、冻结的公共接口测试禁区及本模块检查清单。
- 编写阶段 4 的 subagent 简报时 → 你 MUST NOT 粘贴无关模块源码、全仓历史说明或宿主启动时已自动注入的入口文件。
- 执行阶段 4 的 subagent 简报时 → 执行者 MUST NOT 运行任何编译器、类型检查器、触发编译的静态检查工具、测试运行器、`git add` 或 `git commit`。
- 执行阶段 4 的 subagent 简报时 → 执行者 MUST NOT 编辑独占可写路径以外的任何路径或触碰任何公共接口测试。
- 完成本模块检查清单需要改动已锁定的跨模块签名或相邻模块文件时 → 执行者 MUST 停下并返回 `BLOCKED`，写明具体的签名缺口。

## 简报模板

```markdown
# 模块重构简报：<target-module-name>

## 1. 范围与映射
- 吸收 / 替换的旧模块：`<legacy-paths-and-disposition>`
- 兼容策略：`<backward-compatible | non-backward-compatible-100%-clean>`
- 独占可写的生产代码路径：`<glob-list>`
- 独占可写的内部测试路径：`<glob-list-or-none>`
- 只读参考路径：`<legacy-source-or-internal-test-paths>`
- 冻结的公共接口测试（MUST NOT 触碰）：`<public-test-paths>`

## 2. 锁定契约（逐字原样使用）
- 对外产出（精确导出签名、类型、不变量与错误模式）：
  `<verbatim-target-signatures>`
- 对外依赖（仅限直接消费的相邻接口精确签名）：
  `<verbatim-consumed-signatures>`

## 3. 内部测试处置
- 在 `<exclusive-writable-internal-test-paths>` 内重写、替换或删除内部测试，通过新契约覆盖模块可观察行为，且不运行测试。

## 4. 模块检查清单
- [ ] `<具体代码编写或旧代码清理条目 1>`
- [ ] `<具体代码编写或旧代码清理条目 2>`

## 5. 硬性禁令与静态签收
- 你 MUST NOT 运行任何编译器、类型检查器、触发编译的静态检查工具、测试运行器、`git add` 或 `git commit`。
- 你 MUST NOT 修改独占可写路径以外的任何文件或任何冻结的公共接口测试。
- 返回前通读每个改动文件，逐字符核对每个导出符号与外部调用点同第 2 节完全一致。
- 返回消息控制在 15 行以内：`DONE | BLOCKED`、改动文件列表、检查清单完成数，以及任何签名不匹配项。
```
