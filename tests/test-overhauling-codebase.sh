#!/usr/bin/env bash
# Content & contract checks for overhauling-codebase (en & zh-CN, case-sensitive).
set -uo pipefail
source "$(dirname "$0")/test-helpers.sh"

assert_cs() { # <text> <regex> <name> — case-sensitive grep -qE
  if printf '%s' "$1" | grep -qE -- "$2"; then ok "$3"; else bad "$3 — missing /$2/"; fi
}
assert_not_cs() { # <text> <regex> <name> — case-sensitive grep -qE
  if printf '%s' "$1" | grep -qE -- "$2"; then bad "$3 — present /$2/"; else ok "$3"; fi
}

echo "== overhauling-codebase =="

# 0. Old narrow skill directory is completely retired in both locales
if [ ! -e "$OMNIPOWERS_ROOT/skills/en/refactoring-architecture" ] && \
   [ ! -e "$OMNIPOWERS_ROOT/skills/zh-CN/refactoring-architecture" ]; then
  ok "retired narrow skill 'refactoring-architecture' removed from en and zh-CN"
else
  bad "old 'refactoring-architecture' directory still exists"
fi

en_md="$(skill_md overhauling-codebase en)"
zh_md="$(skill_md overhauling-codebase zh-CN)"
en_wb="$(cat "$OMNIPOWERS_ROOT/skills/en/overhauling-codebase/module-worker-brief.md")"
zh_wb="$(cat "$OMNIPOWERS_ROOT/skills/zh-CN/overhauling-codebase/module-worker-brief.md")"

# 1. Explicit-invocation-only triggers covering BOTH deep architecture refactoring & batch issue fixing
assert_cs     "$en_md" 'Use only when the user explicitly requests deep architecture refactoring or batch issue fixing' "en description is explicit-invocation-only for both modes"
assert_cs     "$en_md" '"deep architecture refactoring"' "en carries deep architecture refactoring trigger"
assert_cs     "$en_md" '"batch issue fixing"' "en carries batch issue fixing trigger"
assert_not_cs "$en_md" '"architecture refactoring"|"[Ff]ix bugs"' "en omits bare architecture refactoring / fix bugs false triggers"
assert_cs     "$en_md" 'MUST NOT fire without an explicit request' "en description forbids unprompted firing"

assert_cs     "$zh_md" '仅在用户明确要求开展深度架构重构或批量问题修复时使用' "zh-CN description is explicit-invocation-only for both modes"
assert_cs     "$zh_md" '“深度架构重构”' "zh-CN carries exact trigger phrase 深度架构重构"
assert_cs     "$zh_md" '“批量问题修复”' "zh-CN carries exact trigger phrase 批量问题修复"
assert_not_cs "$zh_md" '“架构重构”|“architecture refactoring”|"architecture refactoring"|“修 bug”' "zh-CN omits broad false triggers"
assert_cs     "$zh_md" 'MUST NOT 在没有明确请求时触发' "zh-CN description forbids unprompted firing"

# 2. Precedence, five-phase workflow, batch issue fixing adaptations & closeout order (en & zh-CN)
assert_cs "$en_md" 'supersede `brainstorming` and `writing-plans` planning templates in full' "en supersedes brainstorming and writing-plans templates"
assert_cs "$en_md" 'Phase 4 per-defect red runs' "en supersedes Phase 4 per-defect red runs"
assert_cs "$en_md" 'exempt Phase 4 from `designing-deep-modules` \(`deepening\.md`\) public-test edit steps until Phase 5' "en exempts Phase 4 from designing-deep-modules public-test edits"
assert_cs "$en_md" "exempt Phase 5 batch root-cause convergence from \`fixing-bugs\`'s single-defect-per-run restriction" "en exempts Phase 5 batch convergence from single-defect restriction"
assert_cs "$en_md" 'refuse execution, ask the user to provide the written review report first' "en requires upfront written review report refusal gate"
assert_cs "$en_md" '100% architectural rationality and perfectionism' "en settles backward-compatibility vs 100% architectural perfectionism"
assert_cs "$en_md" 'inline plan in your reply when a single module finishes inline in one round' "en defines too-small inline plan case"
assert_cs "$en_md" 'Module mapping and finding assignment table' "en blueprint maps modules and finding IDs"
assert_cs "$en_md" '`in-place fix`' "en blueprint supports in-place fix without over-refactoring"
assert_cs "$en_md" 'Per-module contract changes' "en blueprint includes per-module contract changes"
assert_cs "$en_md" 'Per-module action checklist' "en blueprint includes per-module checklist"
assert_cs "$en_md" 'defer that item to Phase 5 targeted reproduction under `fixing-bugs`, and MUST NOT schedule a speculative production patch' "en defers unconfirmed-root-cause heisenbugs to Phase 5 reproduction"
assert_cs "$en_md" 'even within the same crate or package' "en permits single-workspace parallel disjoint module writes inside one crate"
assert_cs "$en_md" 'MUST NOT run any compiler, typechecker, compile-backed linter, test runner, or `git commit`' "en forbids any compile, test, or commit during Phase 4"
assert_cs "$en_md" 'non-compiled language with no static typechecker' "en skips compilation for non-compiled languages"
assert_cs "$en_md" 'existing public-interface test files MUST NOT be edited' "en freezes existing public-interface test files during Phase 4"
assert_cs "$en_md" 'MUST write regression tests for its assigned confirmed-cause behavioral fixes' "en requires writing regression tests for confirmed behavioral fixes in Phase 4"
assert_cs "$en_md" 'MAY rewrite, migrate, replace, or delete internal tests' "en exempts internal component/interface tests from freeze"
assert_cs "$en_md" 'git status --porcelain -- <frozen-public-interface-test-paths>' "en verifies public-interface test freeze mechanically entering Phase 5"
assert_cs "$en_md" 'reproduce each deferred finding red, confirm its root cause, and fix it under `fixing-bugs`' "en reproduces deferred unconfirmed findings in Phase 5"
assert_cs "$en_md" 'batch-fix root causes and sweep sibling defect sites under `fixing-bugs` until every test passes' "en converges centralized tests and sweeps sibling sites"
assert_cs "$en_md" '`verification-before-completion`, `committing-work`, `code-auditing`.*`finishing-a-development-branch`' "en commits before code-auditing so BASE_SHA..HEAD_SHA diff is non-empty"
assert_cs "$en_md" 'read `@module-worker-brief\.md` and apply it' "en links @module-worker-brief.md in canonical backtick form"

assert_cs "$zh_md" '完整取代 `brainstorming` 与 `writing-plans` 的规划模板' "zh-CN supersedes brainstorming and writing-plans templates"
assert_cs "$zh_md" '阶段 4 逐缺陷跑红复现' "zh-CN supersedes Phase 4 per-defect red runs"
assert_cs "$zh_md" '豁免阶段 4 执行 `designing-deep-modules`（`deepening\.md`）中的公共测试修改步骤直至阶段 5' "zh-CN exempts Phase 4 from designing-deep-modules public-test edits"
assert_cs "$zh_md" '豁免阶段 5 对相互独立失败的成批根因收敛受 `fixing-bugs` 单次单缺陷限制' "zh-CN exempts Phase 5 batch convergence from single-defect restriction"
assert_cs "$zh_md" '拒绝执行，要求用户先提供书面评审报告' "zh-CN requires upfront written review report refusal gate"
assert_cs "$zh_md" '100% 追求架构合理性和完美主义' "zh-CN settles backward-compatibility vs 100% architectural perfectionism"
assert_cs "$zh_md" '单模块在单轮内联完成时直接作为内联计划写入回复' "zh-CN defines too-small inline plan case"
assert_cs "$zh_md" '模块映射与发现项归属表' "zh-CN blueprint maps modules and finding IDs"
assert_cs "$zh_md" '`in-place fix` 原地修复' "zh-CN blueprint supports in-place fix without over-refactoring"
assert_cs "$zh_md" '每模块的契约变化' "zh-CN blueprint includes per-module contract changes"
assert_cs "$zh_md" '每模块的执行检查清单' "zh-CN blueprint includes per-module checklist"
assert_cs "$zh_md" '推迟到阶段 5 按 `fixing-bugs` 定向复现，且 MUST NOT 在阶段 4 为它安排猜测性的生产代码补丁' "zh-CN defers unconfirmed-root-cause heisenbugs to Phase 5 reproduction"
assert_cs "$zh_md" '即使同属单一 crate 或包' "zh-CN permits single-workspace parallel disjoint module writes inside one crate"
assert_cs "$zh_md" 'MUST NOT 运行任何编译器、类型检查器、触发编译的静态检查工具、测试运行器或 `git commit`' "zh-CN forbids any compile, test, or commit during Phase 4"
assert_cs "$zh_md" '无静态类型检查器的非编译型语言' "zh-CN skips compilation for non-compiled languages"
assert_cs "$zh_md" '既有公共接口测试文件 MUST NOT 发生编辑' "zh-CN freezes existing public-interface test files during Phase 4"
assert_cs "$zh_md" 'MUST 在独占的内部测试或新建独立回归测试路径内为已确认根因的行为缺陷编写回归测试' "zh-CN requires writing regression tests for confirmed behavioral fixes in Phase 4"
assert_cs "$zh_md" 'MAY 在独占路径内重写、迁移、替换或删除内部测试' "zh-CN exempts internal component/interface tests from freeze"
assert_cs "$zh_md" 'git status --porcelain -- <frozen-public-interface-test-paths>' "zh-CN verifies public-interface test freeze mechanically entering Phase 5"
assert_cs "$zh_md" '按 `fixing-bugs` 将每项推迟问题复现到红、确认根因并完成修复' "zh-CN reproduces deferred unconfirmed findings in Phase 5"
assert_cs "$zh_md" '按 `fixing-bugs` 成批修复根因并排查同类缺陷位置直至全部测试通过' "zh-CN converges centralized tests and sweeps sibling sites"
assert_cs "$zh_md" '`verification-before-completion`、`committing-work`、`code-auditing`.*`finishing-a-development-branch`' "zh-CN commits before code-auditing so BASE_SHA..HEAD_SHA diff is non-empty"
assert_cs "$zh_md" '读 `@module-worker-brief\.md` 并照做' "zh-CN links @module-worker-brief.md in canonical backtick form"

# 3. Supporting file checks
assert_cs "$en_wb" 'Assigned finding IDs & disposition' "en worker brief tracks assigned finding IDs and disposition"
assert_cs "$en_wb" 'Frozen existing public-interface tests \(MUST NOT touch\)' "en worker brief marks frozen existing public-interface tests"
assert_cs "$en_wb" 'You MUST NOT run any compiler, typechecker, compile-backed linter, test runner, `git add`, or `git commit`' "en worker brief enforces zero compile/test/commit"
assert_cs "$zh_wb" '归属发现项编号与处置方式' "zh-CN worker brief tracks assigned finding IDs and disposition"
assert_cs "$zh_wb" '冻结的既有公共接口测试（MUST NOT 触碰）' "zh-CN worker brief marks frozen existing public-interface tests"
assert_cs "$zh_wb" '你 MUST NOT 运行任何编译器、类型检查器、触发编译的静态检查工具、测试运行器、`git add` 或 `git commit`' "zh-CN worker brief enforces zero compile/test/commit"

summary
