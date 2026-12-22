# 测试反模式

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 核心禁令

- 编写或评审测试时 → 断言 MUST 验证真实生产行为，且 MUST NOT 只验证 mock、stub 或测试替身存在或被调用。
- 设计生产类型与模块时 → 你 MUST NOT 向生产代码添加测试专用方法、开关或生命周期钩子；测试准备与清理逻辑 MUST 放在调用公共接缝的测试工具中。
- 对任何依赖做 mock 前 → 你 MUST 查明被测路径依赖的真实副作用，且 MUST NOT 把断言所需的状态写入或变更一并 mock 掉。
- 构造 mock 或 fixture 数据时 → 你 MUST 提供完整的真实数据结构（含下游代码读取的元数据与外层字段），且 MUST NOT 只填当前行读取的局部字段子集。
- 给定预期结果时 → 预期输出 MUST 来自独立事实依据（手算常量、报告写明的要求或已知正确 fixture），且 MUST NOT 照抄生产公式重算一遍。

## 边界规则

- 同一代码库内部自有的协作对象（内部函数、结构体、类、模块）→ 你 MUST NOT 对它们使用 mock。
- 位于单元外部或非确定性的系统边界（网络服务、第三方 API、系统时钟、随机源、OS/文件系统故障注入、外部队列）→ 你 MAY 在边界接缝处使用 mock、stub 或 fake。
- mock 准备工作超过测试断言本身时 → 除非真实组件属于无法在本地运行的外部或非确定性边界，否则你 SHOULD 改用基于真实组件的集成测试替代重度 mock 的单元测试。
