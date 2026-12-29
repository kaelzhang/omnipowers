#!/usr/bin/env bash
# Contract checks for keeping-work-in-flight & continuous-work-mode parallel subagent dispatch (en and zh-CN).
set -uo pipefail
source "$(dirname "$0")/test-helpers.sh"

echo "== keeping-work-in-flight =="

cwm_en="$(skill_md continuous-work-mode en)"
cwm_zh="$(skill_md continuous-work-mode zh-CN)"
kwif_en="$(skill_md keeping-work-in-flight en)"
kwif_zh="$(skill_md keeping-work-in-flight zh-CN)"
wp_en="$(skill_md writing-plans en)"
wp_zh="$(skill_md writing-plans zh-CN)"
fan_en="$(cat "$OMNIPOWERS_ROOT/skills/en/keeping-work-in-flight/fanning-out.md")"
fan_zh="$(cat "$OMNIPOWERS_ROOT/skills/zh-CN/keeping-work-in-flight/fanning-out.md")"

# 1. Multi-scope / multi-item startup triggers in keeping-work-in-flight and continuous-work-mode
assert_contains "$kwif_en" 'description: Use when starting multi-scope work' "en keeping-work-in-flight description triggers on multi-scope work startup"
assert_contains "$kwif_zh" 'description: 在启动多范围工作' "zh-CN keeping-work-in-flight description triggers on multi-scope work startup"
assert_contains "$kwif_en" 'Starting multi-item work \(including right after arming `continuous-work-mode` or rewriting its goal\), when a user reply or peer-agent message unlocks queued work.*you MUST:' "en Dispatch Block fires on multi-item startup and user/peer unlocking replies"
assert_contains "$kwif_zh" '开始多项待办工作（含刚启用 `continuous-work-mode` 或改写目标后）、用户答复或同伴 agent 消息解锁待办工作.*你 MUST：' "zh-CN Dispatch Block fires on multi-item startup and user/peer unlocking replies"
assert_contains "$kwif_en" 'splitting out every non-dependent layer or scope as unlocked when an external dependency blocks only part of the work' "en Dispatch Block splits out non-dependent layers under partial external blockers"
assert_contains "$kwif_zh" '外部依赖仅阻塞局部时，将不依赖这项外部输入的子层与范围拆出列为已解锁' "zh-CN Dispatch Block splits out non-dependent layers under partial external blockers"
assert_contains "$cwm_en" 'Right after arming the mode or rewriting the goal and acceptance list.*MUST immediately run the Dispatch Block of `keeping-work-in-flight`' "en continuous-work-mode runs Dispatch Block immediately on arming/goal rewrite"
assert_contains "$cwm_zh" '刚启用模式或改写目标与验收清单后.*MUST 立即对未完成验收项运行 `keeping-work-in-flight` 的派发块' "zh-CN continuous-work-mode runs Dispatch Block immediately on arming/goal rewrite"

# 2. Thin shared prerequisite extraction before fan-out (SKILL.md + fanning-out.md) and writing-plans delegation
assert_contains "$kwif_en" 'coupled only by a small shared prerequisite.*MUST complete that minimal shared prerequisite first to unlock independent scopes' "en keeping-work-in-flight extracts minimal shared prerequisite before fan-out"
assert_contains "$kwif_zh" '仅因少量共享前置内容.*MUST 先以最小步骤落定共享前置内容以解锁独立范围' "zh-CN keeping-work-in-flight extracts minimal shared prerequisite before fan-out"
assert_contains "$fan_en" 'MUST extract and land any minimal shared prerequisite first' "en fanning-out extracts minimal shared prerequisite first"
assert_contains "$fan_zh" 'MUST 先剥离并落定最小共享前置内容' "zh-CN fanning-out extracts minimal shared prerequisite first"
assert_contains "$wp_en" 'Advancing tasks in the plan.*MUST run the Dispatch Block of `keeping-work-in-flight`' "en writing-plans delegates plan task dispatch to keeping-work-in-flight"
assert_contains "$wp_zh" '推进计划中的各任务时.*MUST 运行 `keeping-work-in-flight` 的派发块' "zh-CN writing-plans delegates plan task dispatch to keeping-work-in-flight"

# 3. Two or more non-colliding unlocked scopes MUST dispatch parallel subagents
assert_contains "$kwif_en" 'Two or more non-colliding scopes are unlocked and the host provides subagents.*MUST dispatch them concurrently as separate tracked subagents' "en keeping-work-in-flight mandates parallel subagents for >=2 unlocked scopes"
assert_contains "$kwif_zh" '有两个及以上互不冲突的范围已解锁且宿主提供 subagent 时.*MUST 将它们作为独立的受追踪 subagent 并发派发' "zh-CN keeping-work-in-flight mandates parallel subagents for >=2 unlocked scopes"

# 4. Single unlocked scope SHOULD delegate heavy loops to isolated subagent with explicit localized-edit deviation principle (no MUST conflict with step 3)
assert_contains "$kwif_en" 'Advance every unblocked idle scope under the dispatch rules below' "en step 3 defers to dispatch rules without unconditionally mandating subagent dispatch on micro-edits"
assert_contains "$kwif_zh" '按下方派发规则推进每个已解锁的空闲范围' "zh-CN step 3 defers to dispatch rules without unconditionally mandating subagent dispatch on micro-edits"
assert_contains "$kwif_en" 'Only one scope is unlocked and the host provides subagents → you SHOULD delegate multi-file investigation, cross-file edits, or iterative test-fix loops to an isolated subagent, executing directly in the current session only when no other scope can advance in parallel and the change is a localized edit whose delegation handoff cost exceeds direct execution' "en keeping-work-in-flight recommends subagent isolation with micro-edit deviation principle"
assert_contains "$kwif_zh" '仅有一个范围已解锁且宿主提供 subagent 时 → 你 SHOULD 将多文件排查、跨文件修改或反复测试修复闭环委派给上下文隔离的 subagent 执行，仅在无其他范围能并行推进且改动属于委派交接开销大于直接动手的局部小改时才在当前会话直接执行' "zh-CN keeping-work-in-flight recommends subagent isolation with micro-edit deviation principle"

# 5. Anti-serial-sloth Red Flag present and overly broad package-overlap wording removed
assert_contains "$kwif_en" 'Doing the items one by one in this session is faster than writing subagent briefs' "en keeping-work-in-flight guards against in-session serial rationalization"
assert_contains "$kwif_zh" '在当前会话里顺手逐项做完比写 subagent 简报更快' "zh-CN keeping-work-in-flight guards against in-session serial rationalization"
assert_not_contains "$kwif_en" 'overlapping file or package scopes' "en keeping-work-in-flight drops overly broad package-overlap red flag"
assert_not_contains "$kwif_zh" '文件或包范围存在重叠就不并行派发' "zh-CN keeping-work-in-flight drops overly broad package-overlap red flag"

# 5b. Continuation work-state round end is gated on having already executed or dispatched all unblocked scopes
assert_contains "$kwif_en" 'after every currently unblocked scope has been executed or launched as a tracked dispatch.*MUST record the in-flight tasks and next action in the host'\''s `work-state`' "en Continuation gates work-state round end on all unblocked scopes already running"
assert_contains "$kwif_zh" '当前所有已解锁无阻塞范围均已执行或作为受追踪调用派发在途.*MUST 将在途工作与下一步动作记入宿主的 `work-state`' "zh-CN Continuation gates work-state round end on all unblocked scopes already running"
assert_contains "$kwif_en" 'MUST NOT invoke `work-state` continuation or a next-step status summary to end the round before launching or executing every unblocked scope' "en Continuation forbids work-state stop while any unblocked scope remains unlaunched"
assert_contains "$kwif_zh" 'MUST NOT 在启动或执行完全部无阻塞范围前借写入 `work-state` 或在回复中同步下一步状态结束本轮' "zh-CN Continuation forbids work-state stop while any unblocked scope remains unlaunched"
if python3 - "$OMNIPOWERS_ROOT/skills/en/continuous-work-mode/SKILL.md" "$OMNIPOWERS_ROOT/skills/en/keeping-work-in-flight/SKILL.md" "$OMNIPOWERS_ROOT/skills/en/keeping-work-in-flight/fanning-out.md" "$OMNIPOWERS_ROOT/skills/en/writing-plans/SKILL.md" <<'PY'
import pathlib, re, sys
pat = re.compile(r"[\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff\uff00-\uffef\u3000-\u303f\U00020000-\U000323af]")
for arg in sys.argv[1:]:
    if pat.search(pathlib.Path(arg).read_text(encoding="utf-8")):
        sys.exit(1)
sys.exit(0)
PY
then
  ok "en continuous-work-mode, keeping-work-in-flight, and writing-plans contain zero CJK/fullwidth characters"
else
  bad "en continuous-work-mode, keeping-work-in-flight, or writing-plans contains CJK/fullwidth characters"
fi

summary
