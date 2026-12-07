---
name: writing-plans
description: 在用户要求制定实现计划（“写计划”、“规划一下”）、拆解跨模块构建或执行书面计划文件时使用——你 MUST 以零占位符锁定精确路径、模块契约与验收检查
---

# 编写计划

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 何时创建计划文件

计划 — 按 `using-omnipowers` 解析位置的 `work-state` 产物，回退路径为 `.omnipowers/plans/YYYY-MM-DD-<feature-name>.md`。

- `refactoring-architecture` 处于激活状态时 → 你 MUST 按 `refactoring-architecture` 而非本技能执行重构蓝图与各阶段流程。
- 工作在当前轮次内归属单一内聚模块，且用户未要求产出计划文件时 → 你 MUST NOT 创建计划文件；在回复中内联说明目标路径与验证命令后直接构建。
- 工作跨越多个模块、要并行派发，或用户要求制定计划时 → 你 MUST 在编辑生产代码前写出计划；宿主已有计划文档时直接写入现有文档。
- 规格涵盖多个互不相关的独立子系统时 → 你 MUST 按每个子系统拆分为一份自包含计划，并向用户说明拆分方式。

## 铁律 — 契约级零占位符

```
锁定精确路径、模块契约与验收检查 — 绝不把实现源码预写两遍
```

- 定义每个任务时 → 任务 MUST 代表一个能放进单个上下文窗口、并以可测试交付物收尾的内聚模块或纵向切片。
- 编写每个任务时 → 任务 MUST 声明 `Blocked by:`（依赖任务编号或 `none`）、精确的 `Create` / `Modify` / `Test` 路径、精确的 `Consumes` 与 `Produces` 签名及不变量、具体验收行为，以及宿主的专项验证命令。
- 编写计划时 → 你 MUST NOT 留下任何占位符（“TBD”、“TODO”、“添加校验”、含糊路径或未定义的跨任务类型），且你 MUST NOT 在计划中预写完整函数实现体或跨任务复制样板代码。
- 无法写出精确签名、路径或验证命令时 → 你 MUST 在保存计划前查阅代码库消除未知项。
- 外部调用方无法原子升级，新旧公开接口要在分阶段发布期间并存过渡时 → 读 `@wide-refactors.md` 并照做。
- 所有调用点均位于本仓库内且能在同一里程碑同步修改时 → 你 MUST NOT 加载分阶段并存重构指南。

## 计划模板

编写计划文件时 → 文件 MUST 采用以下结构：

```markdown
# [功能名称] 实现计划

**目标：** [一句话写明要构建的内容及可观察的交付标准]
**架构：** [2-3 句话说明模块边界与数据/控制流]
**全局约束：** [从规格逐字复制的版本下限、依赖限制、命名规则或不变量]

---

### 任务 N：[模块或纵向切片名称]

**Blocked by:** [依赖的任务编号，或 `none`]

**文件：**
- Create: `exact/path/to/module.ext`
- Modify: `exact/path/to/existing.ext`
- Test: `tests/exact/path/to/module_test.ext`

**契约：**
- Consumes: [所使用的上游精确类型与函数签名]
- Produces: [对外导出的精确类型、函数签名、错误模式与不变量]

**验收与验证：**
- [ ] 实现上述契约并在测试中覆盖以下行为：[具体用例与断言]
- [ ] 运行专项验证：`<当前模块对应的宿主精确测试/类型检查命令>`
```

## 执行前自检

- 完成计划初稿时 → 你 MUST 原地核验每项规格要求均已映射到具体任务、不存在任何占位符表述，且每处 `Consumes` 签名与前序任务的 `Produces` 签名完全一致。

## 执行书面计划

- 开始执行非本次会话编写的计划时 → 你 MUST 先通读一次检查自相矛盾或失效的代码库假设，并在编辑代码前按 `confirming-with-the-user` 确认任何实质性冲突。
- 独立任务（`Blocked by: none`）满足 `keeping-work-in-flight` 的拆分派发前置条件且宿主提供 subagent 时 → 你 MUST 按 `keeping-work-in-flight` 并行派发它们。
- 任务相互耦合、不满足 `keeping-work-in-flight` 的任一拆分派发前置条件，或没有可用 subagent 时 → 你 MUST 在当前会话内连续成批实现，中途不为未经请求的进度汇报停顿。
- 在既定契约范围内实现任务时 → 你 MAY 先合并完成相邻的机械修改，再运行验证。
- 执行各任务期间 → 你 MUST 在迭代时只运行模块专项检查，将全量回归测试、代码评审和提交推迟到完整里程碑收尾时集中执行。
- 执行期间检查失败时 → 你 MUST 按 `fixing-bugs` 诊断并修复缺陷，仅在计划契约本身有误或外部阻塞项阻碍推进时才按 `confirming-with-the-user` 上报用户。
- 计划中的全部任务均实现完毕时 → 你 MUST 按 `verification-before-completion` 运行里程碑完成验证闸门。
