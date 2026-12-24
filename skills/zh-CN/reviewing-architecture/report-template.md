# 深度架构评审报告模板

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

- 产出深度架构评审报告时 → 你 MUST 按顺序完整包含下方四个章节，每项缺陷仅在第 3 节记录一次，不在不同章节之间重复罗列缺陷清单。
- 在第 3 节记录 `Copy & Paste` 或散弹式重复发现项时 → 你 MUST 列全同一重复簇或同步修改链路中的每一处 `file:line-line` 位置，绝不只列单个示例文件。
- 编写第 4 节时 → 你 MUST 将第 3 节中的每个 `AR-<NN>` 发现项映射到带独占物理路径边界的目标模块、处置方式（`merge`、`split`、`rewrite`、`delete` 或 `in-place fix`）以及模块自身测试与集成测试分离布局，供 `overhauling-codebase` 直接消费。

## 报告模板

```markdown
# 深度架构评审报告：<project-or-scope-name>

- **日期**：`<YYYY-MM-DD>`
- **评审范围**：`<whole-repository | explicit-single-module-scope>`
- **总体结论**：`<架构健康 | 需定向收敛 | 需深度架构重构>`

## 1. 基线与拓扑诊断

- **领域与物理约束**：`<真实流量与数据规模、核心业务不变量、延迟与一致性要求>`
- **现状依赖、物理与测试拓扑**：`<对外入口、各模块物理目录边界与混放共享文件、模块或服务依赖有向图、循环依赖、高耦合中心节点、中间件跳数、模块自身测试与集成测试布局>`
- **总体评估**：`<用 2-4 句话对比当前偶然复杂度与本质业务复杂度>`

## 2. 七大维度结论矩阵

| 评审维度 | 结论（`Pass` / `Concern` / `Fail`） | 核心证据与判定依据（引用 `AR-<NN>` 或健康模块的 `file:line`） |
| --- | --- | --- |
| 1. 第一性原理（`First Principles Thinking`） | `<verdict>` | `<简明依据与引用>` |
| 2. 奥卡姆剃刀（`Occam's Razor`） | `<verdict>` | `<简明依据与引用>` |
| 3. 简单性原则（`KISS`） | `<verdict>` | `<简明依据与引用>` |
| 4. 领域驱动设计（`DDD`） | `<verdict>` | `<简明依据与引用>` |
| 5. 重复代码与散弹修改（`Copy & Paste`） | `<verdict>` | `<简明依据与引用>` |
| 6. 行业最佳实践 | `<verdict>` | `<简明依据与引用>` |
| 7. 模块内聚、物理隔离与测试分层 | `<verdict>` | `<简明依据与引用>` |

## 3. 统一架构发现项台账

| 编号 | 严重程度（`Critical` / `Important` / `Minor`） | 违反维度 | 精确代码证据（列全所有 `file:line` 位置） | 根因与架构影响 | 处置方式与目标模块（`merge` / `split` / `rewrite` / `delete` / `in-place fix`） | 根因确认状态（`confirmed` / `needs-runtime-repro`） |
| --- | --- | --- | --- | --- | --- | --- |
| `AR-01` | `<severity>` | `<lenses>` | `<file:line-line, ...>` | `<根因与影响>` | `<disposition -> target module>` | `<status>` |

### 保持现状的健康模块与驳回的不当提议
- `<module-or-proposal-path:line>` — `<说明扁平模块保持现状的依据，或驳回某项跨域公共抽象/加层提议的依据>`

## 4. 目标收敛架构蓝图（对接 `overhauling-codebase`）

- **目标物理模块边界与单向依赖拓扑**：`<每个模块的独占物理目录/包路径、契约与实现边界以及单向依赖有向无环图>`
- **目标测试分层布局**：`<各模块物理隔离的自身契约测试路径与运行入口，以及分离的跨模块集成测试路径与运行入口>`

### 模块处置汇总表
| 目标模块与独占物理路径 | 认领的旧模块 / 路径 | 处置方式（`merge` / `split` / `rewrite` / `delete` / `in-place fix`） | 认领发现项（`AR-<NN>`） | 物理隔离模块测试路径与一句话深模块职责 |
| --- | --- | --- | --- | --- |
| `<target-module-path>` | `<legacy-paths>` | `<disposition>` | `<AR-01, ...>` | `<module-test-path — 在什么窄契约背后隐藏了哪些实质复杂行为>` |

### 裁撤的偶然复杂度清单
- `<删除的服务进程 / 消息队列 / 缓存 / 浅包装层 / 镜像 DTO / 重复代码簇>`
```
