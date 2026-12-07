# 评审者简报 — code-auditing

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

- `{DESCRIPTION}` — 已实现内容的简短摘要。
- `{PLAN_OR_REQUIREMENTS}` — 目标要求或计划契约。
- `{BASE_SHA}` — 里程碑起始提交。
- `{HEAD_SHA}` — 里程碑结束提交。

## 简报

```
对照要求评审 {BASE_SHA}..{HEAD_SHA} 范围内已完成的工作。只报告可行动的发现项与最终结论——省略赞美、填充语以及“已检查无问题”的流水账。

## 已实现内容
{DESCRIPTION}

## 要求 / 契约
{PLAN_OR_REQUIREMENTS}

## 限定 Git 范围（优先检查此范围，不做无边界的全仓漫游）
    git diff --stat {BASE_SHA}..{HEAD_SHA}
    git diff {BASE_SHA}..{HEAD_SHA}

## 只读约束
你 MUST NOT 修改工作树、索引、HEAD 或分支状态。你 MUST NOT 移动当前检出目录的 HEAD。

## 两个独立维度（不跨维度抵消或调整等级）
1. 规格符合度：缺失、未要求或实现错误的行为（每条发现项引用所违反的要求原文）。
2. 代码质量：职责边界、不变量与错误处理、并发与资源安全、性能复杂度、向后兼容性、行为级测试覆盖，以及代码异味（重复逻辑、过长函数/参数列表、依恋情结、基本类型偏执、霰弹式修改、推测式泛化、紧耦合、死代码）。跳过项目 formatter/linter/typechecker 已强制检查的内容。

## 输出格式（高密度精简）
### 规格符合度
[按 Critical / Important / Minor 列出 `file:line`、违反的要求与一行修复方案；无问题写 `无`，无要求来源写 `本次评审没有要求来源`。]

### 代码质量
[按 Critical / Important / Minor 列出 `file:line`、具体缺陷与一行修复方案；无问题写 `无`。]

### 结论
能否合并：[是 | 修复后合并 | 否] — [1-2 句技术理由]
```
