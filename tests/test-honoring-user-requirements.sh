#!/usr/bin/env bash
# Contract checks for honoring-user-requirements (en and zh-CN).
set -uo pipefail
source "$(dirname "$0")/test-helpers.sh"

echo "== honoring-user-requirements =="

hur_en_path="$OMNIPOWERS_ROOT/skills/en/honoring-user-requirements/SKILL.md"
hur_en="$(skill_md honoring-user-requirements en)"
hur_zh="$(skill_md honoring-user-requirements zh-CN)"

# 1. Immediate pre-action ledger recording of every ruling and rule-bearing instruction, no round-end batching
assert_contains "$hur_en" 'including every ruling.*MUST record the requirement verbatim in the corresponding ledger before acting on it' "en records every ruling verbatim before acting"
assert_contains "$hur_en" 'MUST NOT defer entries to a round-end batch' "en forbids round-end batch recording"
assert_contains "$hur_zh" '包含每一项裁定.*MUST 在据此行动前将用户原话逐字记入对应台账' "zh-CN records every ruling verbatim before acting"
assert_contains "$hur_zh" 'MUST NOT 留到轮末批量补记' "zh-CN forbids round-end batch recording"

# 2. Option-label / context-dependent shorthand replies keep verbatim quote AND record answered question + chosen option/proposal
assert_contains "$hur_en" "option label or context-dependent shorthand.*MUST keep the user's exact words in quotes and record the answered question and chosen option or proposal text in the same entry" "en mandates standalone question + option/proposal context alongside verbatim shorthand quote"
assert_contains "$hur_zh" '选项标签或依赖上下文的简短指代.*MUST 在引号内逐字保留用户原话，并在同一条目中一并记入所答问题与所选选项或提议文本' "zh-CN mandates standalone question + option/proposal context alongside verbatim shorthand quote"

# 3. Both standing and work ledger templates carry the shorthand-context slot
assert_count "$hur_en" 'context if shorthand: <answered question> → <chosen option or proposal>' 2 "en standing and work ledger templates carry shorthand-context slot"
assert_count "$hur_zh" '简短指代时补充：<所答问题> → <所选选项或提议>' 2 "zh-CN standing and work ledger templates carry shorthand-context slot"

# 4. Post-compaction unconditional re-read & evidence verification before completion
assert_contains "$hur_en" 'reads before compaction do not count' "en invalidates pre-compaction reads"
assert_contains "$hur_zh" '压缩前的阅读不算数' "zh-CN invalidates pre-compaction reads"
assert_contains "$hur_en" 'Before claiming work is complete, fixed, or ready.*MUST verify every applicable standing rule, open work-ledger entry, and entrypoint requirement with concrete evidence' "en verifies all applicable requirements with evidence before completion"
assert_contains "$hur_zh" '声明工作已完成、已修复或已就绪前.*MUST 用具体证据全量核验每条适用的长期要求、未关闭工作台账条目与入口文件要求' "zh-CN verifies all applicable requirements with evidence before completion"

# 5. English SKILL.md contains zero CJK or fullwidth characters
if python3 - "$hur_en_path" <<'PY'
import pathlib, re, sys
text = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8")
m = re.search(r"[\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff\uff00-\uffef\u3000-\u303f\U00020000-\U000323af]", text)
sys.exit(1 if m else 0)
PY
then
  ok "en honoring-user-requirements contains zero CJK/fullwidth characters"
else
  bad "en honoring-user-requirements contains CJK or fullwidth characters"
fi

summary
