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
assert_contains "$mm_en" 'or while \.omnipowers/managed-mode is active.*MUST NOT fire without an explicit request or active \.omnipowers/managed-mode' "en managed-mode description permits active .omnipowers/managed-mode"
assert_contains "$mm_zh" '或 \.omnipowers/managed-mode 处于激活状态时使用.*MUST NOT 在没有明确请求或激活的 \.omnipowers/managed-mode 时触发' "zh-CN managed-mode description permits active .omnipowers/managed-mode"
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

# 3. English managed-mode and continuous-work-mode SKILL.md contain zero CJK/fullwidth characters
if python3 - "$OMNIPOWERS_ROOT/skills/en/managed-mode/SKILL.md" "$OMNIPOWERS_ROOT/skills/en/continuous-work-mode/SKILL.md" <<'PY'
import pathlib, re, sys
pat = re.compile(r"[\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff\uff00-\uffef\u3000-\u303f\U00020000-\U000323af]")
for p in sys.argv[1:]:
    if pat.search(pathlib.Path(p).read_text(encoding="utf-8")):
        sys.exit(1)
sys.exit(0)
PY
then
  ok "en managed-mode and continuous-work-mode contain zero CJK/fullwidth characters"
else
  bad "en managed-mode or continuous-work-mode contains CJK/fullwidth characters"
fi

summary
