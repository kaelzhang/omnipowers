#!/usr/bin/env bash
# Contract checks for managed-mode & continuous-work-mode linkage and anti-opt-in discipline (en and zh-CN).
set -uo pipefail
source "$(dirname "$0")/test-helpers.sh"

echo "== managed-mode =="

mm_en="$(skill_md managed-mode en)"
mm_zh="$(skill_md managed-mode zh-CN)"
cwm_en="$(skill_md continuous-work-mode en)"
cwm_zh="$(skill_md continuous-work-mode zh-CN)"

# 1. managed-mode loads continuous-work-mode (when not in context), installs stop-time gate, passes deadline=, and permits active .omnipowers/managed-mode & linkage
assert_contains "$mm_en" 'or while \.omnipowers/managed-mode is active or recorded managed rulings are being replayed.*MUST NOT fire without an explicit request, active \.omnipowers/managed-mode, or active ruling replay' "en managed-mode description permits active .omnipowers/managed-mode and active ruling replay"
assert_contains "$mm_zh" '或 \.omnipowers/managed-mode 处于激活状态或正在回放托管裁定记录时使用.*MUST NOT 在没有明确请求、激活的 \.omnipowers/managed-mode 或进行中的裁定回放时触发' "zh-CN managed-mode description permits active .omnipowers/managed-mode and active ruling replay"
assert_contains "$mm_en" 'MUST load `continuous-work-mode` \(when not already in context\) and arm it \(installing its stop-time gate per `continuous-work-mode` and passing the same `deadline=` into `\.omnipowers/continuous-mode`\).*MUST NOT end the round on the entry confirmation while unblocked work exists' "en managed-mode loads continuous-work-mode, installs stop-time gate, passes deadline=, and forbids stopping on entry confirmation"
assert_contains "$mm_zh" 'MUST 为用户陈述的目标.*加载（尚未在当前上下文中时）并启用 `continuous-work-mode`（按 `continuous-work-mode` 安装轮次结束闸门并将同一 `deadline=` 写入 `\.omnipowers/continuous-mode`），且存在无阻塞工作时 MUST NOT 以进入确认消息结束轮次' "zh-CN managed-mode loads continuous-work-mode, installs stop-time gate, passes deadline=, and forbids stopping on entry confirmation"
assert_contains "$cwm_en" 'or when managed-mode arms or hands over to it.*MUST NOT fire without an explicit request or managed-mode linkage' "en continuous-work-mode description permits managed-mode linkage"
assert_contains "$cwm_zh" '或 managed-mode 启用与交接它时使用.*MUST NOT 在没有明确请求或 managed-mode 联动时触发' "zh-CN continuous-work-mode description permits managed-mode linkage"
assert_contains "$cwm_en" 'other than a `managed-mode` `deadline=` cleared on handover above' "en continuous-work-mode exempts managed-mode handover deadline= from immediate disarm"
assert_contains "$cwm_zh" '上文 `managed-mode` 结束交接并移除的托管 `deadline=` 除外' "zh-CN continuous-work-mode exempts managed-mode handover deadline= from immediate disarm"

# 2. managed-mode forbids declarative go-ahead offers and executes composite assessment+capability requests end-to-end
assert_contains "$mm_en" 'without asking the user or stopping with a go-ahead offer' "en managed-mode description forbids stopping with a go-ahead offer"
assert_contains "$mm_zh" '绝不询问用户或附“告诉我一声即开工”式陈述停轮' "zh-CN managed-mode description forbids stopping with a go-ahead offer"
assert_contains "$mm_en" 'MUST NOT ask the user for a ruling, append a conditional go-ahead offer waiting for the user'\''s signal to start, or end a round waiting for either' "en managed-mode forbids conditional go-ahead offers"
assert_contains "$mm_zh" 'MUST NOT 向用户请求裁定、在回复末尾附被动等开工的条件式邀约，或为等待二者而结束轮次' "zh-CN managed-mode forbids conditional go-ahead offers"
assert_contains "$mm_en" 'pairs an assessment or technical review with a capability or change they want supported.*MUST include delivering that capability in the active managed goal \(updating `goal=` and adding its observable outcomes in `\.omnipowers/continuous-mode`\), and MUST immediately \(or right after any requested assessment or plan\) decide any needed rulings by research \(recording each as `M<n>`\) and execute the unblocked implementation phases directly' "en managed-mode updates goal= and executes composite assessment+capability requests end-to-end"
assert_contains "$mm_zh" '将评估、技术评审请求与希望支持的能力或改动一并提出.*MUST 将落地这一能力纳入当前托管目标范围（在 `\.omnipowers/continuous-mode` 中更新 `goal=` 并写入对应可观察结果），且你 MUST 立即（或在完成所请求的评估与方案后立即）靠调研自决所需裁定（逐项记为 `M<n>`）并直接推进无阻塞的编码实现阶段' "zh-CN managed-mode updates goal= and executes composite assessment+capability requests end-to-end"
assert_contains "$cwm_en" 'an assessment or plan handoff offering to start on the user'\''s go-ahead' "en continuous-work-mode forbids stopping on post-assessment go-ahead handoffs"
assert_contains "$cwm_zh" '产出评估或方案后附被动等开工邀约' "zh-CN continuous-work-mode forbids stopping on post-assessment go-ahead handoffs"

# 2b. Anti-premature-exit, quoted hook commands, & end-to-end wiring / peer-deliverable / Delivery-blockers guards
ca_en="$(skill_md code-auditing en)"
ca_zh="$(skill_md code-auditing zh-CN)"
ig_en="$(cat "$OMNIPOWERS_ROOT/skills/en/continuous-work-mode/installing-the-gate.md")"
ig_zh="$(cat "$OMNIPOWERS_ROOT/skills/zh-CN/continuous-work-mode/installing-the-gate.md")"

assert_contains "$cwm_en" 'Arming, re-arming, or disarming the mode, or the stop-time gate is absent → read `@installing-the-gate\.md`' "en continuous-work-mode loads installing-the-gate on re-arming even when gate is already present"
assert_contains "$cwm_zh" '启用、重新启用或停用模式，或轮次结束闸门尚未安装时 → 读 `@installing-the-gate\.md`' "zh-CN continuous-work-mode loads installing-the-gate on re-arming even when gate is already present"
assert_contains "$ig_en" 'Arming or re-arming the mode.*MUST clear any stale `\.omnipowers/continuous-mode\.owner`.*write it to `\.omnipowers/continuous-mode\.owner` immediately' "en installing-the-gate binds continuous-mode.owner immediately on arming"
assert_contains "$ig_zh" '启用或重新启用模式时.*MUST 先清除陈旧的 `\.omnipowers/continuous-mode\.owner`.*立即将它写入 `\.omnipowers/continuous-mode\.owner`' "zh-CN installing-the-gate binds continuous-mode.owner immediately on arming"
assert_contains "$ig_en" 'CLAUDE_PROJECT_DIR.*\.claude/hooks/checkpoint\.sh.*--pre-tool' "en installing-the-gate quotes CLAUDE_PROJECT_DIR in Claude Code --pre-tool hook"
assert_contains "$ig_zh" 'CLAUDE_PROJECT_DIR.*\.claude/hooks/checkpoint\.sh.*--pre-tool' "zh-CN installing-the-gate quotes CLAUDE_PROJECT_DIR in Claude Code --pre-tool hook"
assert_contains "$ig_en" '\\"<project-root>/\.agents/hooks/checkpoint\.sh\\" --pre-tool' "en installing-the-gate quotes <project-root> in Antigravity --pre-tool hook"
assert_contains "$ig_zh" '\\"<project-root>/\.agents/hooks/checkpoint\.sh\\" --pre-tool' "zh-CN installing-the-gate quotes <project-root> in Antigravity --pre-tool hook"
assert_contains "$mm_en" 'owner=<current session or conversation ID>' "en managed-mode state template includes owner= field"
assert_contains "$mm_zh" 'owner=<当前会话或 conversation ID>' "zh-CN managed-mode state template includes owner= field"
assert_contains "$cwm_en" 'owner=<current session or conversation ID>' "en continuous-work-mode sentinel template includes owner= field"
assert_contains "$cwm_zh" 'owner=<当前会话或 conversation ID>' "zh-CN continuous-work-mode sentinel template includes owner= field"
assert_contains "$cwm_en" 'MUST NOT mark an item `\[x\]` on an unwired library, skeleton, or unit-only pass.*MUST add or reopen the corresponding `- \[ \]` items in `\.omnipowers/continuous-mode`' "en continuous-work-mode forbids checking off unwired skeletons and mandates adding peer/review gap items"
assert_contains "$cwm_zh" 'MUST NOT 仅凭未接线的底层库、骨架或局部单测将条目勾为 `\[x\]`.*MUST 在 `\.omnipowers/continuous-mode` 中补列或重新打开对应的 `- \[ \]` 条目' "zh-CN continuous-work-mode forbids checking off unwired skeletons and mandates adding peer/review gap items"
assert_contains "$mm_en" 'Before `deadline=` has passed and without the user'\''s explicit instruction to exit.*MUST NOT delete `\.omnipowers/managed-mode`, exit the mode, or start replaying rulings' "en managed-mode blocks premature pre-deadline exit and ruling replay while wiring/review/tests are incomplete"
assert_contains "$mm_zh" '未过 `deadline=` 截止时间且用户未明确指示退出时.*MUST NOT 删除 `\.omnipowers/managed-mode`、提前退出托管模式或开始向用户回放裁定提问' "zh-CN managed-mode blocks premature pre-deadline exit and ruling replay while wiring/review/tests are incomplete"
assert_contains "$mm_en" 'During replay, the user'\''s reply approves or unlocks a deferred action, proposed goal, or next-phase scope \(or settles the last replayed entry while approved unblocked work remains\).*MUST execute or dispatch every unblocked scope in that same round.*MUST keep or re-arm `continuous-work-mode`.*MUST NOT end the round on the replay-recording confirmation or a next-step status summary while any unblocked scope remains unexecuted and undispatched' "en managed-mode mandates same-round dispatch and re-arming continuous-work-mode when replay reply unlocks work"
assert_contains "$mm_zh" '回放期间用户的答复批准或解锁了推迟的操作、建议新目标或下一阶段范围（或敲定了最后一条回放记录且仍有已获批的无阻塞工作）时.*MUST 按 `confirming-with-the-user` 与 `keeping-work-in-flight` 在同一轮立即执行或派发其中所有无阻塞范围.*MUST 保持或重新启用 `continuous-work-mode`.*MUST NOT 仅凭回放落档确认或下一步状态同步结束轮次' "zh-CN managed-mode mandates same-round dispatch and re-arming continuous-work-mode when replay reply unlocks work"
assert_contains "$cwm_en" 'Permitted round end.*every currently unblocked scope running in flight as a host-tracked dispatch \(or every unblocked scope already executed or in flight while remaining unlaunched items are isolated on an unavailable external input under `confirming-with-the-user`\)' "en continuous-work-mode aligns Permitted round end with in-flight tracked dispatches and isolated partial external inputs"
assert_contains "$cwm_zh" '合规的轮次结束.*当前所有无阻塞范围均已作为宿主受追踪调用在途运行（或所有无阻塞范围均已执行或在途且剩余未启动项均已按 `confirming-with-the-user` 隔离为等待外部输入）' "zh-CN continuous-work-mode aligns Permitted round end with in-flight tracked dispatches and isolated partial external inputs"
assert_contains "$ca_en" 'Critical or Important by substance \(regardless of heading label, including `Delivery blockers`.*disarming `continuous-work-mode` or exiting `managed-mode` on delivery' "en code-auditing gates Delivery blockers by substance before disarming continuous/managed mode"
assert_contains "$ca_zh" '实质上属于 Critical 或 Important（不论评审者采用何种标题标签，含 `Delivery blockers`.*因交付停用 `continuous-work-mode` 或退出 `managed-mode`' "zh-CN code-auditing gates Delivery blockers by substance before disarming continuous/managed mode"

# 3. English managed-mode, continuous-work-mode, installing-the-gate, and code-auditing contain zero CJK/fullwidth characters
if python3 - "$OMNIPOWERS_ROOT/skills/en/managed-mode/SKILL.md" "$OMNIPOWERS_ROOT/skills/en/continuous-work-mode/SKILL.md" "$OMNIPOWERS_ROOT/skills/en/continuous-work-mode/installing-the-gate.md" "$OMNIPOWERS_ROOT/skills/en/code-auditing/SKILL.md" <<'PY'
import pathlib, re, sys
pat = re.compile(r"[\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff\uff00-\uffef\u3000-\u303f\U00020000-\U000323af]")
for p in sys.argv[1:]:
    if pat.search(pathlib.Path(p).read_text(encoding="utf-8")):
        sys.exit(1)
sys.exit(0)
PY
then
  ok "en managed-mode, continuous-work-mode, installing-the-gate, and code-auditing contain zero CJK/fullwidth characters"
else
  bad "en managed-mode, continuous-work-mode, installing-the-gate, or code-auditing contains CJK/fullwidth characters"
fi

summary
