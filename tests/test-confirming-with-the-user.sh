#!/usr/bin/env bash
# Contract checks for confirming-with-the-user (en and zh-CN).
set -uo pipefail
source "$(dirname "$0")/test-helpers.sh"

echo "== confirming-with-the-user =="

cwu_en_path="$OMNIPOWERS_ROOT/skills/en/confirming-with-the-user/SKILL.md"
cwu_en="$(skill_md confirming-with-the-user en)"
cwu_zh="$(skill_md confirming-with-the-user zh-CN)"
uo_en="$(skill_md using-omnipowers en)"
uo_zh="$(skill_md using-omnipowers zh-CN)"
wp_en="$(skill_md writing-plans en)"
wp_zh="$(skill_md writing-plans zh-CN)"

# 1. Pre-question AND declarative go-ahead offer frontmatter triggers + top-level using-omnipowers routing
assert_contains "$cwu_en" 'description: Use before asking the user any question, decision, or sign-off, ending a reply with a go-ahead offer.*without asking which items to run, whether to start, or waiting to be told to begin' "en description triggers on both questions and declarative go-ahead offers"
assert_contains "$cwu_zh" 'description: 在准备向用户发问、请求决策或签核、以“告诉我一声即开工/要不要开始”收尾.*不询问推进哪几块、是否现在开始，也不被动等待开工指令' "zh-CN description triggers on both questions and declarative go-ahead offers"
assert_contains "$uo_en" 'close a reply with a passive go-ahead offer.*MUST follow `confirming-with-the-user` \(or `managed-mode` when `\.omnipowers/managed-mode` exists\), loading it first when not already in context' "en using-omnipowers routes passive go-ahead impulses to confirming-with-the-user / managed-mode"
assert_contains "$uo_zh" '附“告诉我一声即开工”式被动等待开工表述.*MUST 遵守 `confirming-with-the-user`（`\.omnipowers/managed-mode` 存在时遵守 `managed-mode`），尚未加载进当前上下文时先加载它' "zh-CN using-omnipowers routes passive go-ahead impulses to confirming-with-the-user / managed-mode"

# 2. Composite assessment + desired-capability requests advance directly into implementation unless explicitly read-only
assert_contains "$cwu_en" 'Unless the user explicitly asked for read-only inspection or reporting only' "en preserves explicit read-only inspection/reporting instruction"
assert_contains "$cwu_zh" '除用户明确仅要求只读查看或汇报外' "zh-CN preserves explicit read-only inspection/reporting instruction"
assert_contains "$cwu_en" 'pairing an assessment, review, or plan with a capability or change the user wants supported.*MUST start advancing that item directly into implementation.*without stopping after an assessment or plan to wait for a go-ahead' "en advances composite assessment+capability requests directly into implementation"
assert_contains "$cwu_zh" '含将评估、技术评审或方案规划与希望支持的能力或改动一并提出的请求.*MUST 直接推进至编码实现.*不在产出评估或方案后停下等待开工指令' "zh-CN advances composite assessment+capability requests directly into implementation"
assert_contains "$wp_en" 'Finishing a plan in the current session when the user did not restrict the turn to planning only.*MUST immediately advance every unblocked task whose user-owned decisions under `confirming-with-the-user` are settled.*rather than ending the round for plan approval or appending a passive go-ahead offer' "en writing-plans advances settled unblocked current-session plan tasks immediately without go-ahead pause"
assert_contains "$wp_zh" '在本次会话完成计划且用户未明确限制仅输出计划时.*MUST 按下方规则立即推进计划中归属用户的决策已按 `confirming-with-the-user` 敲定且无阻塞的各任务.*不以等待计划签核或附被动等开工邀约结束轮次' "zh-CN writing-plans advances settled unblocked current-session plan tasks immediately without go-ahead pause"

# 3. Unclear items raise a ruling; unresolvable blockers surface blocker with concrete resolution options or workaround
assert_contains "$cwu_en" "when an item's requirement, goal, or user-owned decision is unclear you MUST raise a ruling question under this skill, and when an item hits a blocker you cannot resolve yourself you MUST surface the blocker to resolve with the user" "en routes unclear items to rulings and unresolvable blockers to collaborative resolution"
assert_contains "$cwu_zh" '工作项的需求、目标或归属用户的决策尚不清晰时你 MUST 按本技能提出裁定问题，遇到你无法自行排解的阻塞项时你 MUST 提出阻塞项同用户一起排解' "zh-CN routes unclear items to rulings and unresolvable blockers to collaborative resolution"
assert_contains "$cwu_en" 'Raising an external blocker.*MUST include concrete resolution options or a proposed workaround to resolve it with the user' "en blocker escalation includes resolution options or workaround"
assert_contains "$cwu_zh" '提出你无法自行排解的外部阻塞项时.*MUST 附上具体解决路径或提议的变通办法同用户一起排解' "zh-CN blocker escalation includes resolution options or workaround"

# 4. Explicitly forbids BOTH interrogative questions AND conditional/declarative go-ahead offers
assert_contains "$cwu_en" 'Considering asking the user a question or writing a reply closing.*MUST NOT ask or append a conditional go-ahead offer' "en forbids declarative conditional go-ahead offers in reply closings"
assert_contains "$cwu_zh" '考虑向用户发问或撰写回复收尾时.*MUST NOT 询问或附带被动等开工的条件式邀约' "zh-CN forbids declarative conditional go-ahead offers in reply closings"

# 5. One ruling per message, zero interactive option picker, and Red Flags table guards all three traps
assert_contains "$cwu_en" 'MUST present only one per message' "en enforces one decision per message"
assert_contains "$cwu_zh" 'MUST 每条消息只呈现一项' "zh-CN enforces one decision per message"
assert_contains "$cwu_en" 'MUST NOT hand it off to an interactive option picker' "en forbids interactive option pickers"
assert_contains "$cwu_zh" 'MUST NOT 交给交互式选项选择器' "zh-CN forbids interactive option pickers"
assert_contains "$cwu_en" "if you want me to start Phase 1 \+ Phase 2, just say the word" "en red-flags declarative post-review go-ahead closers"
assert_contains "$cwu_zh" '如果你希望直接启动阶段 1 \+ 阶段 2，告诉我一声即可立刻开工' "zh-CN red-flags declarative post-review go-ahead closers"

# 6. English SKILL.md files contain zero CJK/fullwidth characters
if python3 - "$cwu_en_path" "$OMNIPOWERS_ROOT/skills/en/using-omnipowers/SKILL.md" "$OMNIPOWERS_ROOT/skills/en/using-omnipowers/skill-map.md" "$OMNIPOWERS_ROOT/skills/en/writing-plans/SKILL.md" <<'PY'
import pathlib, re, sys
pat = re.compile(r"[\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff\uff00-\uffef\u3000-\u303f\U00020000-\U000323af]")
for p in sys.argv[1:]:
    if pat.search(pathlib.Path(p).read_text(encoding="utf-8")):
        sys.exit(1)
sys.exit(0)
PY
then
  ok "en confirming-with-the-user, using-omnipowers, skill-map, and writing-plans contain zero CJK/fullwidth characters"
else
  bad "en confirming-with-the-user, using-omnipowers, skill-map, or writing-plans contains CJK/fullwidth characters"
fi

summary
