#!/usr/bin/env bash
# Content & contract checks for reviewing-architecture (en & zh-CN, case-sensitive).
set -uo pipefail
source "$(dirname "$0")/test-helpers.sh"

assert_cs() { # <text> <regex> <name> — case-sensitive grep -qE
  if printf '%s' "$1" | grep -qE -- "$2"; then ok "$3"; else bad "$3 — missing /$2/"; fi
}
assert_not_cs() { # <text> <regex> <name> — case-sensitive grep -qE
  if printf '%s' "$1" | grep -qE -- "$2"; then bad "$3 — present /$2/"; else ok "$3"; fi
}

echo "== reviewing-architecture =="

en_md="$(skill_md reviewing-architecture en)"
zh_md="$(skill_md reviewing-architecture zh-CN)"
en_rt="$(cat "$OMNIPOWERS_ROOT/skills/en/reviewing-architecture/report-template.md")"
zh_rt="$(cat "$OMNIPOWERS_ROOT/skills/zh-CN/reviewing-architecture/report-template.md")"

# 1. Explicit-invocation-only triggers & no CJK / broad false triggers
assert_cs     "$en_md" 'Use only when the user explicitly requests a whole-project deep architecture review' "en description is explicit-invocation-only"
assert_cs     "$en_md" '"deep architecture review"' "en carries trigger phrase deep architecture review"
assert_cs     "$en_md" 'across seven falsifiable lenses' "en description names seven falsifiable lenses"
assert_not_cs "$en_md" '"architecture review"|"[Cc]ode review"' "en omits bare architecture review / code review false triggers"
assert_cs     "$en_md" 'MUST NOT fire without an explicit request' "en description forbids unprompted firing"

if python3 - "$OMNIPOWERS_ROOT/skills/en/reviewing-architecture/SKILL.md" \
              "$OMNIPOWERS_ROOT/skills/en/reviewing-architecture/report-template.md" <<'PY'
import pathlib, re, sys
cjk = re.compile(r"[\u3000-\u303f\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff\uff00-\uffef\U00020000-\U000323af]")
for p in sys.argv[1:]:
    if cjk.search(pathlib.Path(p).read_text(encoding="utf-8")):
        sys.exit(1)
PY
then
  ok "en SKILL.md and report-template.md contain zero CJK or fullwidth characters"
else
  bad "en reviewing-architecture files contain CJK or fullwidth characters"
fi

assert_cs     "$zh_md" '仅在用户明确要求对项目开展深度架构评审时使用' "zh-CN description is explicit-invocation-only"
assert_cs     "$zh_md" '“深度架构 review”' "zh-CN carries exact trigger phrase 深度架构 review"
assert_cs     "$zh_md" '“深度架构评审”' "zh-CN carries exact trigger phrase 深度架构评审"
assert_cs     "$zh_md" '对照七个可证伪维度' "zh-CN description names seven falsifiable lenses"
assert_not_cs "$zh_md" '“架构评审”|“架构 review”|"architecture review"|“代码评审”' "zh-CN omits broad false triggers"
assert_cs     "$zh_md" 'MUST NOT 在没有明确请求时触发' "zh-CN description forbids unprompted firing"

# 2. Core read-only, cartography, seven lenses, anti-dogma veto, and report handoff rules (symmetric across en & zh-CN)
assert_cs "$en_md" 'MUST replace `code-auditing` for the review' "en replaces code-auditing without duplicate smell catalogs"
assert_cs "$en_md" 'MUST NOT create, edit, format, or delete any project source, test, or configuration file' "en enforces strict read-only boundary on project files"
assert_cs "$en_md" 'every dispatched subagent MUST NOT write any file' "en forbids dispatched subagents from writing any file"
assert_cs "$en_md" 'build the topology map across the whole project' "en requires whole-project topology cartography before findings"
assert_cs "$en_md" 'physical directory and package ownership layout.*test directory layout' "en topology map inspects physical directory ownership and test layout"
assert_cs "$en_md" 'narrowing scope is allowed only when the user explicitly restricts it' "en closes unilateral single-module shortcut in red flags"
assert_cs "$en_md" "First Principles, Occam's Razor, and KISS MUST hold veto power over pattern dogma" "en gives First Principles, Occam, and KISS veto power over tactical ceremony"
assert_cs "$en_md" 'never physical directory isolation between distinct modules' "en anti-dogma veto preserves cross-module physical isolation"
assert_cs "$en_md" 'First Principles \(`First Principles Thinking`\)' "en includes First Principles lens"
assert_cs "$en_md" "Occam's Razor \(\`Occam's Razor\`\)" "en includes Occam's Razor lens"
assert_cs "$en_md" 'Simplicity \(`KISS`\)' "en includes KISS lens"
assert_cs "$en_md" 'Domain-Driven Design \(`DDD`' "en includes anti-ceremony DDD lens"
assert_cs "$en_md" 'Copy-Paste & Shotgun Duplication \(`Copy & Paste`\)' "en includes Copy & Paste lens"
assert_cs "$en_md" 'Industry Best Practices' "en includes Industry Best Practices lens"
assert_cs "$en_md" 'Module Cohesion, Physical Isolation & Test Layering' "en includes Lens 7 Module Cohesion, Physical Isolation & Test Layering"
assert_cs "$en_md" '\(a\) \*\*cohesion\*\*.*\(b\) \*\*physical source isolation\*\*.*\(c\) \*\*physically isolated module tests\*\*.*\(d\) \*\*module vs\. integration test separation\*\*' "en Lens 7 covers cohesion, physical source isolation, isolated module tests, and integration test separation"
assert_cs "$en_md" 'citing them inline in the architecture review report without creating a separate research file' "en inlines primary-source citations without separate research file"
assert_cs "$en_md" '\.omnipowers/reviews/YYYY-MM-DD-architecture-review\.md' "en defines records fallback path under .omnipowers/reviews/"
assert_cs "$en_md" 'inline report in your reply when the target is a single-file project or the host filesystem is read-only' "en defines too-small / read-only inline report case"
assert_cs "$en_md" 'consumable directly by `overhauling-codebase`' "en aligns finding ledger with overhauling-codebase"
assert_cs "$en_md" '`@report-template\.md`' "en links @report-template.md conditionally in backticks"

assert_cs "$zh_md" 'MUST 取代 `code-auditing` 执行本次评审' "zh-CN replaces code-auditing without duplicate smell catalogs"
assert_cs "$zh_md" 'MUST NOT 创建、编辑、格式化或删除任何项目源码、测试或配置文件' "zh-CN enforces strict read-only boundary on project files"
assert_cs "$zh_md" '每个受派发的 subagent MUST NOT 写入任何文件' "zh-CN forbids dispatched subagents from writing any file"
assert_cs "$zh_md" '建立覆盖全项目的拓扑图谱' "zh-CN requires whole-project topology cartography before findings"
assert_cs "$zh_md" '物理目录与包归属布局.*测试目录布局' "zh-CN topology map inspects physical directory ownership and test layout"
assert_cs "$zh_md" '仅在用户显式限制范围时才收窄标题与结论' "zh-CN closes unilateral single-module shortcut in red flags"
assert_cs "$zh_md" '第一性原理、奥卡姆剃刀与 KISS MUST 对教条式设计模式拥有一票否决权' "zh-CN gives First Principles, Occam, and KISS veto power over tactical ceremony"
assert_cs "$zh_md" '绝不豁免不同模块之间的物理文件隔离' "zh-CN anti-dogma veto preserves cross-module physical isolation"
assert_cs "$zh_md" '第一性原理（`First Principles Thinking`）' "zh-CN includes First Principles lens"
assert_cs "$zh_md" "奥卡姆剃刀（\`Occam's Razor\`）" "zh-CN includes Occam's Razor lens"
assert_cs "$zh_md" '简单性原则（`KISS`）' "zh-CN includes KISS lens"
assert_cs "$zh_md" '领域驱动设计（`DDD`' "zh-CN includes anti-ceremony DDD lens"
assert_cs "$zh_md" '重复代码与散弹修改（`Copy & Paste`）' "zh-CN includes Copy & Paste lens"
assert_cs "$zh_md" '行业最佳实践' "zh-CN includes Industry Best Practices lens"
assert_cs "$zh_md" '模块内聚、物理隔离与测试分层' "zh-CN includes Lens 7 模块内聚、物理隔离与测试分层"
assert_cs "$zh_md" '\(a\) \*\*模块内聚性\*\*.*\(b\) \*\*源码物理文件隔离\*\*.*\(c\) \*\*模块测试独立与物理隔离\*\*.*\(d\) \*\*模块自身测试与集成测试分离\*\*' "zh-CN Lens 7 covers cohesion, physical source isolation, isolated module tests, and integration test separation"
assert_cs "$zh_md" '直接内联引用到深度架构评审报告中而不另建调研文件' "zh-CN inlines primary-source citations without separate research file"
assert_cs "$zh_md" '\.omnipowers/reviews/YYYY-MM-DD-architecture-review\.md' "zh-CN defines records fallback path under .omnipowers/reviews/"
assert_cs "$zh_md" '目标仅为单文件项目或宿主文件系统只读无法落盘时，直接作为内联报告写入回复' "zh-CN defines too-small / read-only inline report case"
assert_cs "$zh_md" '供 `overhauling-codebase` 消费' "zh-CN aligns finding ledger with overhauling-codebase"
assert_cs "$zh_md" '`@report-template\.md`' "zh-CN links @report-template.md conditionally in backticks"

# 3. Report template checks
assert_cs "$en_rt" '## 2\. Seven-Lens Verdict Matrix' "en report template has Seven-Lens Verdict Matrix"
assert_cs "$en_rt" '7\. Module Cohesion, Physical Isolation & Test Layering' "en report template includes Lens 7 row"
assert_cs "$en_rt" '`AR-01`' "en report template uses stable AR-NN IDs"
assert_cs "$en_rt" 'cite every cloned or lockstep-edited `file:line-line` location' "en report template requires full clone-cluster locations"
assert_cs "$en_rt" 'Target Architecture Convergence Blueprint \(Handoff to `overhauling-codebase`\)' "en report template includes overhaul convergence blueprint"
assert_cs "$en_rt" 'Target Test Layering Layout' "en report template includes Target Test Layering Layout"
assert_cs "$zh_rt" '## 2\. 七大维度结论矩阵' "zh-CN report template has 七大维度结论矩阵"
assert_cs "$zh_rt" '7\. 模块内聚、物理隔离与测试分层' "zh-CN report template includes Lens 7 row"
assert_cs "$zh_rt" '`AR-01`' "zh-CN report template uses stable AR-NN IDs"
assert_cs "$zh_rt" '列全同一重复簇或同步修改链路中的每一处 `file:line-line` 位置' "zh-CN report template requires full clone-cluster locations"
assert_cs "$zh_rt" '目标收敛架构蓝图（对接 `overhauling-codebase`）' "zh-CN report template includes overhaul convergence blueprint"
assert_cs "$zh_rt" '目标测试分层布局' "zh-CN report template includes 目标测试分层布局"

# 4. Zero stale six-lens references across skill files, skill-map, and READMEs
en_map="$(cat "$OMNIPOWERS_ROOT/skills/en/using-omnipowers/skill-map.md")"
zh_map="$(cat "$OMNIPOWERS_ROOT/skills/zh-CN/using-omnipowers/skill-map.md")"
en_readme="$(cat "$OMNIPOWERS_ROOT/README.md")"
zh_readme="$(cat "$OMNIPOWERS_ROOT/README.zh-CN.md")"
assert_not_cs "$en_md$en_rt$en_map$en_readme" '[Ss]ix[- ]lens|[Ss]ix [Oo]rthogonal|six falsifiable|six lenses' "en files contain zero stale six-lens references"
assert_not_cs "$zh_md$zh_rt$zh_map$zh_readme" '六维度|六大维度|六大正交|六个可证伪维度|六个正交可证伪维度' "zh-CN files contain zero stale six-lens references"

summary
