---
name: resolving-merge-conflicts
description: 在处理进行中的 git merge、rebase 或 cherry-pick 冲突（文件含冲突标记、"both modified"）时使用——你 MUST 按来源意图解决每个 hunk，绝不凭空添加行为
---

# 解决合并冲突

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

## 铁律

```
按意图解决，绝不只看文本——绝不在冲突 hunk 中凭空添加行为
```

两边方向 — 在 `merge` 中，`"ours"`（`:2:`）是当前分支，`"theirs"`（`:3:`）是合入的分支；在 `rebase` 或 `cherry-pick` 中，`"ours"`（`:2:`）是目标基底分支，`"theirs"`（`:3:`）是正在重放的提交。

## 1. 摸清操作与逐个 Hunk 追溯意图

- 动任何 hunk 前 → 你 MUST 先明确当前正在执行的操作、既定合并目标以及两边方向。
- hunk 属于仅凭 `:1:`、`:2:`、`:3:` 即可看清意图的纯机械冲突（锁文件、不重叠的导入列表、单纯版本号递增）时 → 你 MAY 直接依据三方内容解决而不查阅提交历史。
- 解决锁文件冲突时 → 你 MUST 先解决清单文件再用包管理器重新生成锁文件。
- 解决任何语义冲突 hunk 时 → 你 MUST 在动手改写前查阅双方引入变更的提交说明与 diff，并各用一句话写明双方各自的意图：

```bash
git log --merge --oneline -- <file>
git show :1:<file>                    # base (:2: ours, :3: theirs)
git blame <side> -- <file>
git show <commit>
```

## 2. 解决契约与不可采用的捷径

- 双方意图在同一 hunk 中能共存时 → 解决方案 MUST 同时保留双方意图。
- 双方意图在同一 hunk 中无法共存时 → 你 MUST 选择服务于既定操作目标的一方，并在结束提交说明中记录舍弃的意图、来源提交与原因。
- 解决任何 hunk 时 → 你 MUST NOT 凭空添加双方都没有的行为，且你 MUST 将合流中发现的额外改进留到操作结束后的独立提交中完成。
- 解决任何冲突时 → 你 MUST NOT 盲选单边（`git checkout --ours` / `--theirs`、`-X ours` / `-X theirs` 或编辑器“全部接受”）、把两边直接拼接以“保留全部”，或凭时间戳、diff 大小与分支偏见作决定。

## 3. 操作本身疑似有误时

- 冲突数量多、过程繁琐或难解时 → 你 MUST NOT 以这些理由运行 `--abort`。
- 意图追溯表明操作本身可能有误（合并基点或目标分支错误、某一边重构只落地一半或分支早已合入）时 → 你 MAY 仅在按 `confirming-with-the-user` 呈现证据、选项（含继续完成）、影响与建议并获用户明确批准后中止操作。

## 4. 按比例验证与收尾提交

- 在多提交 `rebase` 或 `cherry-pick` 中逐一处理中间冲突提交时 → 你 MUST 在每步校验零残留冲突标记（`git diff --check`）并通过冲突模块的快速专项检查，将全项目完整闸门留到全部提交重放完毕后运行。
- 暂存并结束任何 merge、rebase 或 cherry-pick 步骤时 → 你 MUST 遵循 `committing-work`（含保护工作树无关改动的中间操作提交规则）。
- 完成整个 `merge`、`rebase` 或 `cherry-pick` 时 → 你 MUST 校验零残留冲突标记（`git diff --check` 且 `git grep -n "^<<<<<<<"` 为空）、确认不存在 `MERGE_HEAD`、`CHERRY_PICK_HEAD`、`rebase-merge` 或 `rebase-apply` 残留状态，并（`finishing-a-development-branch` 免验证的重构集成分支合流与交接前合流除外）按 `verification-before-completion` 通过宿主项目的完整构建/类型检查、测试与静态检查闸门，修复合流暴露的破坏而非归咎为既有问题。
