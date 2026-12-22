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
assert_cs     "$en_md" 'build and verify an isolated contract skeleton before parallel per-module implementation and contract testing' "en description states new skeleton + parallel contract testing requirement"
assert_not_cs "$en_md" 'finish writing all module code before running any compile or test' "en description removes old no-compile-or-test rule"

assert_cs     "$zh_md" '仅在用户明确要求开展深度架构重构或批量问题修复时使用' "zh-CN description is explicit-invocation-only for both modes"
assert_cs     "$zh_md" '“深度架构重构”' "zh-CN carries exact trigger phrase 深度架构重构"
assert_cs     "$zh_md" '“批量问题修复”' "zh-CN carries exact trigger phrase 批量问题修复"
assert_not_cs "$zh_md" '“架构重构”|“architecture refactoring”|"architecture refactoring"|“修 bug”' "zh-CN omits broad false triggers"
assert_cs     "$zh_md" 'MUST NOT 在没有明确请求时触发' "zh-CN description forbids unprompted firing"
assert_cs     "$zh_md" '先搭好并验证隔离契约骨架再分模块并行编写与契约测试' "zh-CN description states new skeleton + parallel contract testing requirement"
assert_not_cs "$zh_md" '在全部模块代码编写完成前不执行任何编译或测试' "zh-CN description removes old no-compile-or-test rule"

# 2. Precedence, six-step workflow (skeleton -> parallel module tests -> integration convergence), & closeout order (en & zh-CN)
assert_cs "$en_md" 'Module — a package, or the language'\''s closest equivalent compilation and isolation unit' "en defines module unit once"
assert_cs "$en_md" 'dedicated refactor integration branch in the current workspace.*MUST NOT create per-module worktrees' "en uses dedicated refactor integration branch in current workspace without per-module worktrees"
assert_cs "$en_md" 'supersede `brainstorming` and `writing-plans` planning templates in full' "en supersedes brainstorming and writing-plans templates"
assert_cs "$en_md" 'allow untested commits on the refactor integration branch' "en allows untested commits on refactor integration branch"
assert_cs "$en_md" "exempt convergence batch root-cause fixes from \`fixing-bugs\`'s single-defect-per-run restriction" "en exempts convergence batch fixes from single-defect restriction"
assert_cs "$en_md" 'refuse execution, ask the user to provide the written review report first' "en requires upfront written review report refusal gate"
assert_cs "$en_md" '100% architectural rationality and perfectionism' "en settles backward-compatibility vs 100% architectural perfectionism"
assert_cs "$en_md" 'inline plan in your reply when a single module finishes inline in one round' "en defines too-small inline plan case"
assert_cs "$en_md" 'Module mapping and finding assignment table' "en blueprint maps modules and finding IDs"
assert_cs "$en_md" '`in-place fix`' "en blueprint supports in-place fix without over-refactoring"
assert_cs "$en_md" 'Per-module contract changes' "en blueprint includes per-module contract changes"
assert_cs "$en_md" 'Test plan and ownership map.*independent contract tests.*integration tests' "en blueprint separates module contract tests from integration tests"
assert_cs "$en_md" 'Per-module action checklist' "en blueprint includes per-module checklist"
assert_cs "$en_md" 'defer that item to convergence targeted reproduction under `fixing-bugs`, and MUST NOT schedule a speculative production patch' "en defers unconfirmed-root-cause heisenbugs to convergence reproduction"
assert_cs "$en_md" 'split each module'\''s contract and implementation into separate packages \(except `in-place fix` and `unchanged` modules\) and make modules depend only on contract packages' "en splits contract and implementation into separate packages in skeleton step"
assert_cs "$en_md" 'build and verify the skeleton.*before dispatching parallel module work' "en builds and verifies skeleton before parallel module work"
assert_cs "$en_md" 'test the module independently against its contract using contract doubles for other modules.*reproduce any assigned confirmed-cause bug red first within the module'\''s own tests under `fixing-bugs`' "en tests modules independently with contract doubles and reproduces bugs red first"
assert_cs "$en_md" 'MAY commit the module untested on the refactor integration branch.*dispatch a new subagent on the same refactor integration branch to test and fix it' "en handles dependency-waiting module tests on refactor integration branch"
assert_cs "$en_md" 'edit conflict occurs between modules during parallel work.*return to Step 4' "en routes edit conflict back to skeleton step"
assert_cs "$en_md" 'locked contract must change.*return to Step 3' "en routes contract change back to plan"
assert_cs "$en_md" 'non-compiled languages with no static typechecker' "en skips compilation for non-compiled languages"
assert_cs "$en_md" 'reproduce each deferred finding red, confirm its root cause, and fix it under `fixing-bugs`' "en reproduces deferred unconfirmed findings in convergence"
assert_cs "$en_md" 'batch-fix root causes and sweep sibling defect sites under `fixing-bugs` until every integration test passes' "en converges integration tests and sweeps sibling sites"
assert_cs "$en_md" '`verification-before-completion`, `committing-work`, `code-auditing`.*`finishing-a-development-branch`' "en commits before code-auditing and merges to mainline after integration tests pass"
assert_cs "$en_md" 'read `@module-worker-brief\.md` and apply it' "en links @module-worker-brief.md in canonical backtick form"
assert_not_cs "$en_md" 'MUST NOT run any compiler, typechecker, compile-backed linter, test runner, or `git commit`' "en removes old Phase 4 no-compile/test/commit ban"

assert_cs "$zh_md" '模块 — 包，或目标语言中最接近的编译与隔离单元' "zh-CN defines module unit once"
assert_cs "$zh_md" '当前工作区切到重构专用的集成分支.*MUST NOT 为每个模块单独创建 worktree' "zh-CN uses dedicated refactor integration branch in current workspace without per-module worktrees"
assert_cs "$zh_md" '完整取代 `brainstorming` 与 `writing-plans` 的规划模板' "zh-CN supersedes brainstorming and writing-plans templates"
assert_cs "$zh_md" '豁免等待依赖模块重构结果的模块在重构集成分支上受提交前测试约束' "zh-CN exempts dependency-waiting modules from pre-commit test gate on refactor integration branch"
assert_cs "$zh_md" '豁免收敛阶段对相互独立失败的成批根因修复受 `fixing-bugs` 单次单缺陷限制' "zh-CN exempts convergence batch fixes from single-defect restriction"
assert_cs "$zh_md" '拒绝执行，要求用户先提供书面评审报告' "zh-CN requires upfront written review report refusal gate"
assert_cs "$zh_md" '100% 追求架构合理性和完美主义' "zh-CN settles backward-compatibility vs 100% architectural perfectionism"
assert_cs "$zh_md" '单模块在单轮内联完成时直接作为内联计划写入回复' "zh-CN defines too-small inline plan case"
assert_cs "$zh_md" '模块映射与发现项归属表' "zh-CN blueprint maps modules and finding IDs"
assert_cs "$zh_md" '`in-place fix` 原地修复' "zh-CN blueprint supports in-place fix without over-refactoring"
assert_cs "$zh_md" '每模块的契约变化' "zh-CN blueprint includes per-module contract changes"
assert_cs "$zh_md" '测试计划与归属表.*独立的契约测试.*集成测试' "zh-CN blueprint separates module contract tests from integration tests"
assert_cs "$zh_md" '每模块的执行检查清单' "zh-CN blueprint includes per-module checklist"
assert_cs "$zh_md" '推迟到收敛阶段按 `fixing-bugs` 定向复现，且 MUST NOT 为它安排猜测性的生产代码补丁' "zh-CN defers unconfirmed-root-cause heisenbugs to convergence reproduction"
assert_cs "$zh_md" '将每个模块（`in-place fix` 与 `unchanged` 除外）的契约与实现拆分为不同的包，使各模块只依赖契约包' "zh-CN splits contract and implementation into separate packages in skeleton step"
assert_cs "$zh_md" '先构建并验证骨架' "zh-CN builds and verifies skeleton before parallel module work"
assert_cs "$zh_md" '基于本模块契约并用契约替身替代别的模块独立运行测试.*按 `fixing-bugs` 将归属的已确认根因 bug 先复现到红' "zh-CN tests modules independently with contract doubles and reproduces bugs red first"
assert_cs "$zh_md" 'MAY 先在重构专用集成分支上提交未测试的改动.*在同一重构专用集成分支上新启 subagent 完成这一模块的测试与修复' "zh-CN handles dependency-waiting module tests on refactor integration branch"
assert_cs "$zh_md" '模块间出现编辑冲突.*退回步骤 4' "zh-CN routes edit conflict back to skeleton step"
assert_cs "$zh_md" '已锁定契约需要变更.*退回步骤 3' "zh-CN routes contract change back to plan"
assert_cs "$zh_md" '无静态类型检查器的非编译型语言' "zh-CN skips compilation for non-compiled languages"
assert_cs "$zh_md" '按 `fixing-bugs` 将每项推迟问题复现到红、确认根因并完成修复' "zh-CN reproduces deferred unconfirmed findings in convergence"
assert_cs "$zh_md" '按 `fixing-bugs` 成批修复根因并排查同类缺陷位置直至全部集成测试通过' "zh-CN converges integration tests and sweeps sibling sites"
assert_cs "$zh_md" '`verification-before-completion`、`committing-work`、`code-auditing`.*`finishing-a-development-branch`' "zh-CN commits before code-auditing and merges to mainline after integration tests pass"
assert_cs "$zh_md" '读 `@module-worker-brief\.md` 并照做' "zh-CN links @module-worker-brief.md in canonical backtick form"
assert_not_cs "$zh_md" 'MUST NOT 运行任何编译器、类型检查器、触发编译的静态检查工具、测试运行器或 `git commit`' "zh-CN removes old Phase 4 no-compile/test/commit ban"

# 3. Supporting file checks
assert_cs "$en_wb" 'Assigned finding IDs & disposition' "en worker brief tracks assigned finding IDs and disposition"
assert_cs "$en_wb" 'test the module independently against its contract using contract doubles' "en worker brief requires independent contract testing"
assert_cs "$en_wb" 'BLOCKED \(ISOLATION FAILURE\)' "en worker brief reports isolation failures"
assert_cs "$en_wb" 'BLOCKED \(CONTRACT CHANGE\)' "en worker brief reports contract changes"
assert_not_cs "$en_wb" 'MUST NOT run any compiler, typechecker, compile-backed linter, test runner, `git add`, or `git commit`' "en worker brief removes old no-compile/test/commit ban"

assert_cs "$zh_wb" '归属发现项编号与处置方式' "zh-CN worker brief tracks assigned finding IDs and disposition"
assert_cs "$zh_wb" '基于本模块契约并用契约替身替代别的模块独立运行测试' "zh-CN worker brief requires independent contract testing"
assert_cs "$zh_wb" 'BLOCKED \(ISOLATION FAILURE\)' "zh-CN worker brief reports isolation failures"
assert_cs "$zh_wb" 'BLOCKED \(CONTRACT CHANGE\)' "zh-CN worker brief reports contract changes"
assert_not_cs "$zh_wb" 'MUST NOT 运行任何编译器、类型检查器、触发编译的静态检查工具、测试运行器、`git add` 或 `git commit`' "zh-CN worker brief removes old no-compile/test/commit ban"

summary
