# 大范围重构 — 扩展—收缩

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 范围

分阶段并存重构 — 外部调用方无法原子同步升级、要求新旧接口跨发布版本并存过渡的接口或 schema 迁移。

- 所有调用方均位于当前仓库内且在同一里程碑同步升级时 → 你 MUST NOT 应用本文件。

## 三个阶段

### 1. EXPAND — 并存引入新形式

- 规划 EXPAND 时 → 你 MUST 在旧形式旁引入新形式并由其中一方委托另一方，不改动任何调用方，并用覆盖新旧两种形式的专项测试验证。

### 2. MIGRATE — 分批迁移调用方

- 规划 MIGRATE 时 → 你 MUST 按包或目录将调用方划分为纯机械迁移批次，不混入任何行为改动。
- EXPAND 完成后互不重叠的 MIGRATE 批次 → 你 MAY 并行执行它们，每个批次仅运行受影响包的专项测试，不重复运行全仓库完整测试集。

### 3. CONTRACT — 移除旧形式

- 规划 CONTRACT 时 → 你 MUST 用精确搜索命令确认剩余调用方为零，删除旧形式，并集中运行一次完整测试集。
- 外部消费方仍依赖已发布的旧形式时 → 你 MAY 在按 `confirming-with-the-user` 与用户确认延期后，保留弃用标记并推迟 CONTRACT。
