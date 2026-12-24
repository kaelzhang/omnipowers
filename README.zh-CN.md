[English](README.md) | 简体中文

# omnipowers

一套提升 AI 编码 agent 编程效率的技能集。

## 技能

| 技能 | 使用时机 |
| --- | --- |
| [using-omnipowers](skills/zh-CN/using-omnipowers/SKILL.md) | 开始任何任务或对话时——了解 omnipowers 技能的运作方式；回复前检查并调用适用的技能 |
| [fixing-bugs](skills/zh-CN/fixing-bugs/SKILL.md) | 遇到任何 bug、崩溃、测试失败、回归或意外行为时——修改生产代码前，你 MUST 先复现为红，并指出根因 |
| [honoring-user-requirements](skills/zh-CN/honoring-user-requirements/SKILL.md) | 长期项目规则、裁定或多约束任务要求——行动前逐字记录用户原话（仅不含任何规则的单轮指令免建工作台账），在声明完成前用证据核验 |
| [verification-before-completion](skills/zh-CN/verification-before-completion/SKILL.md) | 准备声明工作已完成、问题已修复或检查已通过时——在当前代码树运行证明命令、保留真实退出码，并仅读取精简摘要而非整篇全绿日志 |
| [code-auditing](skills/zh-CN/code-auditing/SKILL.md) | 完整里程碑即将合并/PR/发布或用户明确要求审计时——在 `merge-base..HEAD` 上执行一次只读独立评审，只报告带 `file:line` 证据的可行动发现项 |
| [brainstorming](skills/zh-CN/brainstorming/SKILL.md) | 开始构建前——用一行写明目标和交付标准，并与用户确定目标、有多个可行选项的技术方案、阻塞项、严重风险或分歧。先后顺序、时间和执行方式由 agent 按最佳实践、以最高效率决定 |
| [writing-plans](skills/zh-CN/writing-plans/SKILL.md) | 跨模块规格拆解或执行书面 `plan.md` 时——零占位符锁定精确路径、模块契约与验收项；独立模块并行执行，在里程碑收尾集中验证 |
| [keeping-work-in-flight](skills/zh-CN/keeping-work-in-flight/SKILL.md) | 启动长时间运行的命令、后台作业或 subagent，以及任务返回和每轮结束时——统计运行中的工作，为每个空闲范围派发一次受追踪的调用，定期检查有无卡死，不留下完成后无法唤醒你的工作 |
| [continuous-work-mode](skills/zh-CN/continuous-work-mode/SKILL.md) | 用户明确开启连续工作模式时——安装轮次结束前命令闸门检查队列与未完验收项，不再为询问是否继续而结束轮次 |
| [managed-mode](skills/zh-CN/managed-mode/SKILL.md) | 用户明确开启限时托管模式时——联动开启 `continuous-work-mode`，通过一手来源调研自主作出每项裁定而不提问，推迟不可逆外部动作，结束后转入 `continuous-work-mode` 并逐条回放裁定记录 |
| [using-git-worktrees](skills/zh-CN/using-git-worktrees/SKILL.md) | 两项工作在同一检出目录冲突、检出目录有他人未提交改动或显式请求隔离时——先检测现有隔离，不建嵌套 worktree，跳过多余全量冷编译 |
| [finishing-a-development-branch](skills/zh-CN/finishing-a-development-branch/SKILL.md) | 分支或 worktree 已完成验证准备落地时——不问用户地合入目标分支（快进合并免跑第二遍全量测试），并清理已合并的 worktree |
| [writing-skills](skills/zh-CN/writing-skills/SKILL.md) | 创建或编辑技能时——你 MUST 先写测试，在没有技能时观察 agent 失败，再开发技能；遵循 `AGENTS.md` |
| [confirming-with-the-user](skills/zh-CN/confirming-with-the-user/SKILL.md) | 遇到由用户决定的事项时，如目标、技术方案、评审发现项、取舍——负责界定哪些事由用户决定、哪些问题绝不提问；用直白的选项说明影响并给出推荐，每条消息只呈现一项 |
| [domain-modeling](skills/zh-CN/domain-modeling/SKILL.md) | 建立项目术语时——根目录的 `CONTEXT.md` 术语表列出弃用的同义词，ADR 通过三项检验后建立；决定一经确定立即记录 |
| [designing-deep-modules](skills/zh-CN/designing-deep-modules/SKILL.md) | 设计模块或接口时——以深度为目标：用删除测试去掉透传层，用双适配器规则去掉推测性的抽象 |
| [prototyping](skills/zh-CN/prototyping/SKILL.md) | 设计问题只有运行代码才能回答时——制作由用户操作的临时产物；结论来自用户的观察，并写回规格 |
| [researching](skills/zh-CN/researching/SKILL.md) | 调查权威事实或对比技术选项时——每项声明都追溯到对它负责的一手来源，单轮查询直接在回复内附行内引用，多来源或支撑决策的调查以带引用的发现文件交付 |
| [resolving-merge-conflicts](skills/zh-CN/resolving-merge-conflicts/SKILL.md) | 正在合并或 rebase 且存在冲突时——逐个 hunk 追溯意图；不在冲突 hunk 中发明行为，不用 `--abort` 逃避 |
| [writing-handoffs](skills/zh-CN/writing-handoffs/SKILL.md) | 用户要求交接会话时——先把工作合回目标分支，再压缩成一份引用证据、提供指针而非复制内容的文档，让没有上下文的 agent 能接手 |
| [committing-work](skills/zh-CN/committing-work/SKILL.md) | 里程碑提交——按显式路径暂存并提交一项完整且经验证的变更、零工具署名，并在轮次结束前推送当前工作分支 |
| [writing-documentation](skills/zh-CN/writing-documentation/SKILL.md) | 创建或重组长期维护的文档时——每组文档只有一个入口，按读者任务指向确切文件，并随变更同步更新 |
| [optimizing-context](skills/zh-CN/optimizing-context/SKILL.md) | 用户明确要求精简上下文、精简知识库或优化输入大小时——盘点真实运行时加载，剔除工具已强制的冗余，无损保留裁定原文，植错验证字节预算与可达闸门，并证明适用规则仍能触发 |
| [reviewing-architecture](skills/zh-CN/reviewing-architecture/SKILL.md) | 用户明确要求深度架构 review 或深度架构评审时——只读测绘全仓拓扑，对照七个正交可证伪维度（第一性原理、奥卡姆剃刀、KISS、反战术八股的 DDD、重复代码与散弹修改、行业最佳实践，以及模块内聚、物理隔离与测试分层）逐项附 `file:line` 证据核查，输出可直接供 `overhauling-codebase` 消费的单一去重 `AR-<NN>` 架构报告 |
| [overhauling-codebase](skills/zh-CN/overhauling-codebase/SKILL.md) | 用户明确要求深度架构重构或批量问题修复时——以书面评审报告与明确的向前兼容裁定为前置闸门，先串行搭建并验证隔离的契约骨架，再分模块并行编写并各自基于契约测试，最后在重构专用集成分支上以集成测试收敛后合入主干 |

## 安装

### 快速安装（无需克隆）

使用 [skills.sh](https://skills.sh) 安装器直接从 GitHub 安装；它会自动发现仓库中的所有技能，并安装到你选择的 agent 中（Claude Code、Codex、Antigravity、Gemini CLI、Cursor 等）：

```bash
npx skills add https://github.com/kaelzhang/omnipowers/tree/main/skills/zh-CN
```

URL 决定语言：`skills/zh-CN` 安装简体中文技能，`skills/en` 安装英文技能。

常用变体：

```bash
npx skills add https://github.com/kaelzhang/omnipowers/tree/main/skills/zh-CN -g                                        # 用户级安装
npx skills add https://github.com/kaelzhang/omnipowers/tree/main/skills/zh-CN -a claude-code -a codex -a antigravity    # 选择 agent
npx skills add https://github.com/kaelzhang/omnipowers/tree/main/skills/zh-CN --skill brainstorming                     # 选择技能
npx skills update                                            # 后续更新
```

### 从克隆安装（开发）

开发技能时，克隆本仓库并通过**符号链接**安装，编辑后会自动生效，不用重新安装：

```bash
make dev                         # 分析宿主状态，再安装到已配置的宿主
make dev LOCALE=zh-CN            # 安装中文版本
make dev TARGETS="codex agy"     # 仅安装到指定宿主（claude | codex | antigravity/agy）
make dev FORCE=1                 # 已安装时也重新链接
make status                      # 查看安装状态
make uninstall                   # 移除已配置宿主的符号链接
make uninstall TARGETS="codex agy" # 仅移除指定宿主的符号链接
```

不受版本控制的 `.install.conf` 用 key=value 行保存 `targets=claude codex antigravity` 和 `locale=en`。
选择优先级依次为 CLI / make 变量（`TARGETS`、`LOCALE`）、环境变量（`OMNIPOWERS_TARGETS`、`OMNIPOWERS_LOCALE`）、`.install.conf`、默认值（三个宿主、英文）。
`make status LOCALE=zh-CN` 预览中文版本的状态；`make dev` 将本仓库已有的链接切换到选定的语言版本。

技能发现路径：

| 工具 | 路径 |
| --- | --- |
| Claude Code | `~/.claude/skills/<name>/` |
| Codex / Gemini CLI | `~/.agents/skills/<name>/` |
| Antigravity | `~/.gemini/config/skills/<name>/` |

技能通过符号链接安装，因此编辑 `SKILL.md` 后**不用重新安装**：Claude Code 在会话中实时热重载；Codex 和 Antigravity 自动检测变更（未显示变更时新建会话或重启）。
只有新增技能或切换语言版本时，才需重新运行 `make dev`。

## 技能把文件放在哪里

技能会生成设计、计划、审计报告、调试 harness 等文件。
每个文件都归入一个**角色**，由你的项目决定这个角色对应的位置：

| role | 保存的内容 |
|---|---|
| `design-docs` | 已批准的设计、决策记录、值得保留的研究 |
| `work-state` | 计划、进度、阻塞项、下一步、交接 |
| `records` | 审计报告及其他一次性报告 |
| `scratch` | 调试 harness、捕获的差异、恢复缓存 |
| `standards` | 项目自己的评审清单 / 编码标准 |

在 agent 已经读取的文件（`AGENTS.md`、`CLAUDE.md` 或 `GEMINI.md`）中声明一次映射。
每一行都可选：

```markdown
## Omnipowers

| role | location |
|---|---|
| design-docs | docs/design/ |
| work-state  | docs/planning/ |
| standards   | CONTRIBUTING.md |

- write-authority: <谁能在哪里写入；其他情况如何取得授权>
- vcs: <提交、暂存及提交消息约定>
- isolation: <分支或 worktree；留在主干上的路径>
- continuation: <超出一轮的工作如何延续>
```

**没有声明，技能仍能工作。**
它们会回退到合理的默认位置：长期保留的文档放在 `docs/`，进行中的工作状态和临时文件放在项目根目录的 `.omnipowers/` 中。`.omnipowers/` 下的过程与临时工作台文件直接写入而不询问；持久入库角色（`design-docs`、`standards`）在未通过 `## Omnipowers` 章节声明路径时，会在首次写入时向你确认一次目录。

`.omnipowers/` 是**工作台，不是档案库**：只存放进行中的工作状态和临时内容；工作落地时，`finishing-a-development-branch` 会清空它，把长期保留的内容迁入设计文档，并删除其余内容。
如果不想让这个目录进入版本控制，把它加入 gitignore。

## 开发技能

本仓库提供测试和改进技能的工具。
这些工具只操作本仓库中的技能，**不属于**宿主项目安装的内容。

```bash
make test                                  # 检查每个技能的内容（免费）
make optimize SKILL=all BACKEND=claude     # 优化所有技能 -> 暂存提议
make optimize SKILL=a,b,c BACKEND=codex    # 仅优化这些技能
make optimize SKILL=a BACKEND=claude DRY=1 # 仅报告，不暂存
make optimize-status SKILL=a               # 查看暂存提议
make optimize-adopt  SKILL=a               # 采用提议（保留备份）
make optimize-list                         # 查看技能及 eval/config/暂存状态
```

`make optimize` 默认操作 `skills/en/`（传入 `LOCALE=zh-CN` 时操作 `skills/zh-CN/`）。

`make optimize` 使用外部依赖 [SkillOpt-Sleep](https://github.com/microsoft/SkillOpt)；将 `SKILLOPT_HOME` 设为本地克隆路径。
它会为每个技能回放任务、提出有界的修改，用留出集检验，再把提议**暂存**到 `.skillopt-sleep/`（已加入 gitignore）。
运行 `optimize-adopt` 前，它不会编辑技能。
后端为**必填项**（`claude` 或 `codex`，两者都会调用真实模型）。
任务来自可选的 `<eval-root>/<skill>/tasks.json`（设置 `OMNIPOWERS_EVAL_ROOT`）；没有评估集时，SkillOpt 会从 agent 会话记录中自动发现任务。
可选的 `<eval-root>/<skill>/config.json` 设置每个技能的参数（模型、闸门、编辑预算）。

## 致谢

omnipowers 受到 Jesse Vincent 的 [Superpowers](https://github.com/obra/superpowers) 启发，也吸收了 Matt Pocock 的 [mattpocock/skills](https://github.com/mattpocock/skills) 中的想法。

## 许可证

MIT——见 [LICENSE](LICENSE)。
