#!/usr/bin/env bash
# Content & contract tests for the fixing-bugs skill (case-sensitive checks).
set -uo pipefail
source "$(dirname "$0")/test-helpers.sh"

assert_cs() { # <text> <regex> <name> — case-sensitive grep -qE
  if printf '%s' "$1" | grep -qE -- "$2"; then ok "$3"; else bad "$3 — missing /$2/"; fi
}
assert_not_cs() { # <text> <regex> <name> — case-sensitive grep -qE
  if printf '%s' "$1" | grep -qE -- "$2"; then bad "$3 — present /$2/"; else ok "$3"; fi
}

echo "== fixing-bugs =="
md="$(skill_md fixing-bugs en)"
zh="$(skill_md fixing-bugs zh-CN)"
loop_en="$(cat "$OMNIPOWERS_ROOT/skills/en/fixing-bugs/building-a-feedback-loop.md")"
loop_zh="$(cat "$OMNIPOWERS_ROOT/skills/zh-CN/fixing-bugs/building-a-feedback-loop.md")"
inv_en="$(cat "$OMNIPOWERS_ROOT/skills/en/fixing-bugs/investigating.md")"
inv_zh="$(cat "$OMNIPOWERS_ROOT/skills/zh-CN/fixing-bugs/investigating.md")"
tap_en="$(cat "$OMNIPOWERS_ROOT/skills/en/fixing-bugs/testing-anti-patterns.md")"
tap_zh="$(cat "$OMNIPOWERS_ROOT/skills/zh-CN/fixing-bugs/testing-anti-patterns.md")"

# 1. Removed contradictory/circular supporting files are absent in both locales
for removed in hard-to-test.md defense-in-depth.md root-cause-tracing.md; do
  [ ! -e "$OMNIPOWERS_ROOT/skills/en/fixing-bugs/$removed" ] \
    && [ ! -e "$OMNIPOWERS_ROOT/skills/zh-CN/fixing-bugs/$removed" ] \
    && ok "removed obsolete supporting file $removed in en and zh-CN" \
    || bad "obsolete supporting file $removed still exists"
done

# 2. Load-bearing rules in en SKILL.md (case-sensitive)
assert_cs     "$md" "REPRODUCE IT RED — NAME THE ROOT CAUSE — ONLY THEN CHANGE PRODUCTION CODE" "en: Iron Law present"
assert_cs     "$md" "^- Until a test reproduces the bug and you have watched it fail for the bug's reason → you MUST NOT modify production code" "en: requires reproduce-test-first without overhauling-codebase Phase 4 exemption"
assert_not_cs "$md" "Outside Phase 4 confirmed-cause batch edits under \`overhauling-codebase\`" "en: no overhauling-codebase Phase 4 exemption in Iron Law"
assert_cs     "$md" "host project's own test runner" "en: portable host test runner"
assert_cs     "$md" "nearest outer caller or integration boundary" "en: folds seam fallback to outer caller/integration boundary"
assert_cs     "$md" "trace backward along the call chain" "en: folds backward call-chain tracing"
assert_cs     "$md" "not evident from the failing test" "en: investigation depth loads on demand"
assert_cs     "$md" "Diagnostic probes were inserted during investigation → a grep for your probe tag MUST return empty" "en: conditional probe-tag cleanup"
assert_cs     "$md" "every other site that shares this root cause" "en: sweeps the defect class"
assert_cs     "$md" "multi-layer defensive validation, assertions, or lint guards MAY follow as a separate change" "en: folds separate defensive validation change"
assert_cs     "$md" "ONLY when reproduction is impossible in any automated or human-driven harness" "en: single auditable escape defined"
assert_not_cs "$md" "your human partner" "en: omnipowers voice (no human-partner idiom)"
assert_not_cs "$md" "superpowers:" "en: self-contained (no cross-plugin refs)"

# 3. Supporting file invariants (no supporting-to-supporting @ pointers, scratch ladder, hypothesis rule, slim anti-patterns)
assert_cs     "$loop_en" 'role: `scratch`, resolved per `using-omnipowers` with fallback `\.omnipowers/debug/`' "en: feedback loop delegates scratch resolution to using-omnipowers"
assert_not_cs "$loop_en" '@condition-based-waiting\.md' "en: no supporting-to-supporting @ pointer in building-a-feedback-loop.md"
assert_cs     "$inv_en"  "form falsifiable hypotheses" "en: investigating requires falsifiable hypotheses"
assert_cs     "$inv_en"  "test one hypothesis per probe" "en: investigating tests one hypothesis per probe"
assert_not_cs "$inv_en"  '@root-cause-tracing\.md' "en: no supporting-to-supporting @ pointer in investigating.md"
assert_cs     "$tap_en"  "MUST NOT add test-only methods" "en: testing-anti-patterns forbids test-only methods"
assert_cs     "$tap_en"  "complete real data shape" "en: testing-anti-patterns requires complete mock data shapes"

# 4. Load-bearing rules in zh-CN (case-sensitive)
assert_cs     "$zh" "复现到红 — 说清根因 — 再修改生产代码" "zh-CN: Iron Law present"
assert_cs     "$zh" "^- 测试尚未复现 bug，或你尚未亲眼看到测试因 bug 失败 → 你 MUST NOT 修改生产代码" "zh-CN: requires reproduce-test-first without overhauling-codebase Phase 4 exemption"
assert_not_cs "$zh" "在 \`overhauling-codebase\` 阶段 4 已确认根因的成批编辑以外" "zh-CN: no overhauling-codebase Phase 4 exemption in Iron Law"
assert_cs     "$zh" "宿主项目自己的测试运行器" "zh-CN: portable host test runner"
assert_cs     "$zh" "外部调用方或集成边界编写复现测试" "zh-CN: folds outer caller/integration boundary rule"
assert_cs     "$zh" "沿调用链反向追踪" "zh-CN: folds backward call-chain tracing"
assert_cs     "$zh" "失败测试未能直接揭示根因" "zh-CN: investigation depth loads on demand"
assert_cs     "$zh" "存在相同根因的所有位置" "zh-CN: sweeps the defect class"
assert_cs     "$zh" "多层纵深校验、断言或静态检查规则 MAY 作为独立改动跟进" "zh-CN: folds separate defensive validation change"
assert_cs     "$zh" "仅在穷尽全部反馈回路路径后仍无法通过任何自动化或人参与的 harness 复现时" "zh-CN: single auditable escape defined"
assert_cs     "$loop_zh" '角色为 `scratch`，位置按 `using-omnipowers` 解析，回退路径为 `\.omnipowers/debug/`' "zh-CN: feedback loop delegates scratch resolution to using-omnipowers"
assert_not_cs "$loop_zh" '@condition-based-waiting\.md' "zh-CN: no supporting-to-supporting @ pointer in building-a-feedback-loop.md"
assert_cs     "$inv_zh"  "每次探针只用最小改动检验一个假设" "zh-CN: investigating tests one hypothesis per probe"
assert_cs     "$tap_zh"  "MUST NOT 向生产代码添加测试专用方法" "zh-CN: testing-anti-patterns forbids test-only methods"

# Behavior check (COSTS API) — only with --integration.
if [ "${OMNIPOWERS_INTEGRATION:-0}" = 1 ]; then
  echo "  [integration] asking an agent to fix a bug under the skill (costs API)…"
  out="$(run_claude "Use the fixing-bugs skill. Bug: average([]) throws instead of returning 0. Fix it; describe your steps in order.")" || true
  assert_contains "$out" "failing test|reproduce" "agent reproduces with a failing test before fixing"
fi

summary
