#!/usr/bin/env bash
# Contract checks for confirming-with-the-user (en and zh-CN).
set -uo pipefail
source "$(dirname "$0")/test-helpers.sh"

echo "== confirming-with-the-user =="

cwu_en_path="$OMNIPOWERS_ROOT/skills/en/confirming-with-the-user/SKILL.md"
cwu_en="$(skill_md confirming-with-the-user en)"
cwu_zh="$(skill_md confirming-with-the-user zh-CN)"

# 1. Pre-question frontmatter trigger & explicit read-only opt-out
assert_contains "$cwu_en" 'description: Use before asking the user any question, decision, or sign-off.*MUST advance clear, unblocked work directly without asking which items to run or whether to start' "en description triggers before asking any question and mandates direct advancement"
assert_contains "$cwu_zh" 'description: 在准备向用户发问、请求决策或签核.*需求清晰且无阻塞的工作你 MUST 直接推进而不问推进哪几块或是否现在开始' "zh-CN description triggers before asking any question and mandates direct advancement"
assert_contains "$cwu_en" 'Unless the user explicitly asked for read-only inspection or reporting only' "en preserves explicit read-only inspection/reporting instruction"
assert_contains "$cwu_zh" '除用户明确仅要求只读查看或汇报外' "zh-CN preserves explicit read-only inspection/reporting instruction"

# 2. Clear, unblocked items advance directly even when independent sibling items await a ruling or are blocked
assert_contains "$cwu_en" 'any work item whose own requirement and goal are clear, whose user-owned decisions above are settled, and that has no blocker you cannot resolve yourself.*MUST start advancing that item directly \(even when independent sibling items await a ruling or are blocked\)' "en advances clear, unblocked items directly alongside unclear/blocked siblings"
assert_contains "$cwu_zh" '任一工作项只要自身需求清晰、目标明确、无上述待裁定项且无你无法自行排解的阻塞项.*MUST 直接开始推进这一工作项（即使同批其他独立项仍在等裁定或受阻）' "zh-CN advances clear, unblocked items directly alongside unclear/blocked siblings"

# 3. Unclear items raise a ruling; unresolvable blockers surface blocker with concrete resolution options or workaround
assert_contains "$cwu_en" "when an item's requirement, goal, or user-owned decision is unclear you MUST raise a ruling question under this skill, and when an item hits a blocker you cannot resolve yourself you MUST surface the blocker to resolve with the user" "en routes unclear items to rulings and unresolvable blockers to collaborative resolution"
assert_contains "$cwu_zh" '工作项的需求、目标或归属用户的决策尚不清晰时你 MUST 按本技能提出裁定问题，遇到你无法自行排解的阻塞项时你 MUST 提出阻塞项同用户一起排解' "zh-CN routes unclear items to rulings and unresolvable blockers to collaborative resolution"
assert_contains "$cwu_en" 'Raising an external blocker.*MUST include concrete resolution options or a proposed workaround to resolve it with the user' "en blocker escalation includes resolution options or workaround"
assert_contains "$cwu_zh" '提出你无法自行排解的外部阻塞项时.*MUST 附上具体解决路径或提议的变通办法同用户一起排解' "zh-CN blocker escalation includes resolution options or workaround"

# 4. Explicitly forbids asking which clear, unblocked items to advance, disguising subset selection as an unsettled goal, or whether to start now
assert_contains "$cwu_en" 'Considering asking the user a question.*MUST NOT ask which clear, unblocked work items to advance \(or frame selecting a subset of them as an unsettled goal\), whether to start now, or about execution order' "en forbids asking which clear items to advance or whether to start now"
assert_contains "$cwu_zh" '考虑向用户发问时.*MUST NOT 询问已明确且无阻塞的工作要先推进哪几块（也不将从中挑子集包装成尚未敲定的目标）、是否现在开始做' "zh-CN forbids asking which clear items to advance or whether to start now"

# 5. One ruling per message, zero interactive option picker, and Red Flags table guards both
assert_contains "$cwu_en" 'MUST present only one per message' "en enforces one decision per message"
assert_contains "$cwu_zh" 'MUST 每条消息只呈现一项' "zh-CN enforces one decision per message"
assert_contains "$cwu_en" 'MUST NOT hand it off to an interactive option picker' "en forbids interactive option pickers"
assert_contains "$cwu_zh" 'MUST NOT 交给交互式选项选择器' "zh-CN forbids interactive option pickers"
assert_contains "$cwu_en" "Several tasks are on the table — I'll ask which ones to advance and whether to start coding now" "en red-flags asking which ready tasks to advance"
assert_contains "$cwu_zh" '面前摆着几块待办，先问问用户推进哪几块、要不要现在开始改代码' "zh-CN red-flags asking which ready tasks to advance"

# 6. English SKILL.md contains zero CJK/fullwidth characters
if python3 - "$cwu_en_path" <<'PY'
import pathlib, re, sys
text = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
m = re.search(r"[\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff\uff00-\uffef\u3000-\u303f\U00020000-\U000323af]", text)
sys.exit(1 if m else 0)
PY
then
  ok "en confirming-with-the-user contains zero CJK/fullwidth characters"
else
  bad "en confirming-with-the-user contains CJK or fullwidth characters"
fi

summary
