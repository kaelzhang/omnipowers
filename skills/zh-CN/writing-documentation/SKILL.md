---
name: writing-documentation
description: 创建、重组或修改持久 Markdown 文档（“写 README”、“为模块写文档”、“重组文档”）时使用——你 MUST 保证每组文档都能从唯一入口到达
---

# 编写文档

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 范围与导航模型

仓库 Markdown 文档组 — 仓库内面向 agent 或贡献者、直接按文件访问的持久 Markdown 文档（`README.md`、架构/工程/运维文档、贡献者与 agent 入口）。

文档框架站点 — 由专属导航配置清单驱动的文档站点（VitePress、Docusaurus、MkDocs、Sphinx 或同类站点生成器）。

技能边界 — `writing-skills` 负责技能编写，`writing-handoffs` 负责会话交接，`writing-plans` 负责实现计划，`researching` 负责调研文件的声明引用，`domain-modeling` 负责术语表词义与 ADR 建档闸门。

- 编写临时文字（聊天、提交消息、PR 描述、评审评论）时 → 你 SHOULD 保持表达清晰，并链接所依赖的权威文档。
- 编辑文档框架站点时 → 你 MUST 遵循宿主文档框架自身的导航配置清单与页面约定，不强加 Markdown `Loading Map` / `Required Reading` 解析表，也不排斥配置驱动导航。

## 入口与解析表契约（仓库 Markdown 文档组）

```
每份仓库 Markdown 文档都从所在文档组的唯一入口到达，不靠逐个扫描目录
```

- 编写或重组仓库 Markdown 文档组时 → 文档组 MUST 保留唯一在用入口（不并存两个入口、不要求读者遍历目录逐个打开文件，也不把生成的索引、配置清单、数据文件或脚本作为读者路由机制），并在入口中回答：（1）用一行说明文档组约束的工作；（2）按任务信号选读（`Shape A`）还是整组通读（`Shape B`）；（3）从入口所在目录解析的准确路径；以及（4）默认跳过的相邻文件与无信号匹配时的处理方式：

```markdown
# <领域>
<一行：这组文档约束的工作。>

## Loading Map          <!-- Shape A：按任务选读；整组必读时改用 "## Required Reading" 列表（Shape B） -->
| Task signal | Read | Skip unless the task expands |
| --- | --- | --- |
| <读者即将执行的具体任务条件> | `<exact-file.md>` | `<暂不加载的相邻文件>` |

无匹配信号时 → <阅读最可能相关的最小文档，或向用户询问>。
```

- 生成的索引或配置清单服务于读者路由以外的工具用途时 → 这类产物 MAY 存在，前提是入口不把读者引向它们。
- 编写仓库 Markdown 文档组的 `Loading Map` 行时 → 任务信号 MUST 描述读者即将做什么而非复述文档标题，组内每份文件 MUST 至少出现在 `Read` 或 `Skip unless the task expands` 中一次，且一次拉入组内大部分文件的宽泛信号 MUST 拆分为更窄的信号。
- 编写 `Loading Map` 任务信号时 → 每条信号 SHOULD 只指向最小必要文件集。

## 路径、信息密度与同次变更义务

- 在文档中编写相对路径时 → 路径 MUST 从当前文档所在目录解析（采用仓库根目录等别的基准时紧邻路径写明基准），且真实文件引用 MUST 在磁盘上有效。
- 在文档中描述命名约定时 → 你 MAY 使用占位模式描述约定。
- 编写持久文档正文时 → 你 SHOULD 采用保留规范含义的最简表述，省去不影响规则执行的背景解释及不能消除歧义的示例。
- 在同组文档间去重时 → 每条规则 MUST 只有唯一权威来源；若某份文档设计为单独加载，则 MUST 保留安全执行所需的完整内容，并由入口指明哪份副本具备权威性。
- 新增、删除、拆分、重命名文档或调整文档职责范围时 → 你 MUST 在同次变更中同步更新文档组入口（或文档框架导航清单），并清理同次变更在相邻文件中引入或暴露的重复内容。
- 入口文件超出你在宿主项目中的写入权限时 → 你 MAY 仅在此条件下先交付不含入口修改的文档变更。
- 使用这一写入权限例外时 → 你 MUST 在认定变更完成前于回复中写明入口准确路径与待新增或修改的具体行，并按 `confirming-with-the-user` 向用户取得明确更新指示。
- 即将修改的仓库 Markdown 文档组没有入口、有多个入口，或入口与磁盘文件不一致时 → 读 `@repairing-a-doc-set.md` 并照做。
- 在本次任务范围外发现重复、失效路径或结构缺陷时 → 你 MUST 在回复中指出准确路径与具体缺陷，且 MUST NOT 未经请求擅自重组范围外文件或宿主的 `standards` 标准文档。
- 文档描述具体目录或模块且宿主未集中存放文档时 → 文档 SHOULD 放在对应目录内。
- 创建无现成归属的新持久文档组时 → 你 MUST 采用按 `using-omnipowers` 解析的 `design-docs` 角色（回退路径 `docs/`），且在宿主已有入口文件名约定时你 MUST NOT 引入第二种入口文件名。
