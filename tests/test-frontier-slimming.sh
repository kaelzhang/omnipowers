#!/usr/bin/env bash
# Contract checks for frontier-agent skill slimming & retired skill removal.
set -uo pipefail
source "$(dirname "$0")/test-helpers.sh"

echo "== frontier-slimming =="

# 1. Retired skills are completely absent in both locales
for retired in subagent-driven-development executing-plans stress-testing-a-plan; do
  [ ! -e "$OMNIPOWERS_ROOT/skills/en/$retired" ] && [ ! -e "$OMNIPOWERS_ROOT/skills/zh-CN/$retired" ] \
    && ok "retired skill '$retired' removed from en and zh-CN" \
    || bad "retired skill '$retired' still exists"
done

# 2. writing-plans forbids pre-writing full function bodies twice & absorbs plan execution
wp_en="$(skill_md writing-plans en)"
wp_zh="$(skill_md writing-plans zh-CN)"
assert_contains "$wp_en" 'MUST NOT pre-write full implementation function bodies' "en writing-plans forbids pre-writing full function bodies"
assert_contains "$wp_en" 'defer full-suite regression, code review, and commits to coherent milestone completion' "en writing-plans defers full suite to milestone completion"
assert_contains "$wp_zh" 'MUST NOT 在计划中预写完整函数实现体' "zh-CN writing-plans forbids pre-writing full function bodies"
assert_contains "$wp_zh" '将全量回归测试、代码评审和提交推迟到完整里程碑收尾时集中执行' "zh-CN writing-plans defers full suite to milestone completion"

# 3. committing-work forbids intermediate micro-commits and git add -p, pushes the working branch at round end
cw_en="$(skill_md committing-work en)"
cw_zh="$(skill_md committing-work zh-CN)"
assert_contains "$cw_en" 'MUST NOT create intermediate micro-commits' "en committing-work forbids micro-commits"
assert_contains "$cw_en" 'MUST push the current working branch before your final response without asking' "en committing-work pushes the working branch at round end"
assert_contains "$cw_en" 'MUST NOT use hunk-level staging' "en committing-work forbids git add -p"
assert_contains "$cw_zh" 'MUST NOT 在每次小幅编辑后创建中间碎片提交' "zh-CN committing-work forbids micro-commits"
assert_contains "$cw_zh" 'MUST 在最终回复前推送当前工作分支而不询问用户' "zh-CN committing-work pushes the working branch at round end"
assert_contains "$cw_zh" 'MUST NOT 按 hunk 暂存' "zh-CN committing-work forbids git add -p"

# 4. verification-before-completion forbids dumping multi-thousand-line passing logs into context
vbc_en="$(skill_md verification-before-completion en)"
vbc_zh="$(skill_md verification-before-completion zh-CN)"
assert_contains "$vbc_en" 'MUST NOT dump multi-thousand-line passing logs into context' "en verification-before-completion bounds green log reads"
assert_contains "$vbc_zh" 'MUST NOT 将数千行全绿原始日志整篇读入上下文' "zh-CN verification-before-completion bounds green log reads"

# 5. confirming-with-the-user presents one decision per message; finishing-a-development-branch skips duplicate fast-forward runs
cwu_en="$(skill_md confirming-with-the-user en)"
cwu_zh="$(skill_md confirming-with-the-user zh-CN)"
assert_contains "$cwu_en" 'MUST present only one per message' "en confirming-with-the-user presents one decision per message"
assert_contains "$cwu_zh" 'MUST 每条消息只呈现一项' "zh-CN confirming-with-the-user presents one decision per message"

fdb_en="$(skill_md finishing-a-development-branch en)"
fdb_zh="$(skill_md finishing-a-development-branch zh-CN)"
assert_contains "$fdb_en" 'fast-forward merge.*MUST NOT re-run the completeness gate' "en finishing-a-development-branch skips duplicate check on fast-forward"
assert_contains "$fdb_zh" '快进合并.*MUST NOT 重复运行第二遍完整性闸门' "zh-CN finishing-a-development-branch skips duplicate check on fast-forward"

summary
