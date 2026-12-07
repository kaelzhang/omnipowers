#!/usr/bin/env bash
# Installer tests — run in an isolated temp HOME; free, touches nothing real.
set -uo pipefail
source "$(dirname "$0")/test-helpers.sh"
unset OMNIPOWERS_TARGETS OMNIPOWERS_LOCALE FORCE TARGETS TARGET LOCALE

echo "== install-skills =="
TMP_HOME="$(mktemp -d)"
trap 'rm -rf "$TMP_HOME"' EXIT
mkdir -p "$TMP_HOME/.gemini/antigravity"

REAL_REPO="$(cd "$OMNIPOWERS_ROOT" && pwd -P)"

run_inst() {
  HOME="$TMP_HOME" OMNIPOWERS_TARGETS="${1:-claude codex antigravity}" OMNIPOWERS_LOCALE="${2:-en}" \
    bash "$OMNIPOWERS_ROOT/scripts/install-skills.sh" "${@:3}"
}

out="$(PATH="/usr/bin:/bin" run_inst "antigravity" "zh-CN" dev)"
assert_contains "$out" "Antigravity:.*\\.gemini/antigravity" "detects Antigravity desktop app dir"
assert_contains "$out" "Antigravity: brainstorming \\(installed\\)" "installs skills for antigravity target"

if [ -L "$TMP_HOME/.gemini/config/skills/brainstorming" ] && \
   [ "$(readlink "$TMP_HOME/.gemini/config/skills/brainstorming")" = "$REAL_REPO/skills/zh-CN/brainstorming" ]; then
  ok "symlinks point to skills/zh-CN/<name> under ~/.gemini/config/skills"
else
  bad "symlink target mismatch under ~/.gemini/config/skills"
fi

if [ ! -e "$TMP_HOME/.claude/skills" ] && [ ! -e "$TMP_HOME/.agents/skills" ]; then
  ok "only requested target directory is touched"
else
  bad "untouched targets were unexpectedly created"
fi

out_sw="$(run_inst "antigravity" "en" dev)"
assert_contains "$out_sw" "switched zh-CN → en" "switches locale cleanly on re-install"

out_st="$(run_inst "antigravity" "en" status)"
assert_contains "$out_st" "brainstorming \\(linked locale: en\\)" "status reports linked locale for Antigravity"
assert_contains "$out_st" "Antigravity[[:space:]]+→" "status includes selected Antigravity target (I-7)"
assert_not_contains "$out_st" "Claude Code[[:space:]]+→" "status omits unselected Claude Code target (I-7)"
assert_not_contains "$out_st" "Codex[[:space:]]+→" "status omits unselected Codex target (I-7)"

out_cli_st="$(HOME="$TMP_HOME" bash "$OMNIPOWERS_ROOT/scripts/install-skills.sh" status --targets codex --locale en)"
assert_contains "$out_cli_st" "Codex[[:space:]]+→" "status --targets codex shows Codex install state (I-7)"
assert_not_contains "$out_cli_st" "Claude Code[[:space:]]+→" "status --targets codex hides Claude Code install state (I-7)"
assert_not_contains "$out_cli_st" "Antigravity[[:space:]]+→" "status --targets codex hides Antigravity install state (I-7)"

out_un="$(HOME="$TMP_HOME" bash "$OMNIPOWERS_ROOT/scripts/install-skills.sh" uninstall antigravity --locale en)"
assert_contains "$out_un" "removed .*/\\.gemini/config/skills/brainstorming" "uninstall removes Antigravity symlinks"
if [ ! -L "$TMP_HOME/.gemini/config/skills/brainstorming" ]; then
  ok "Antigravity symlink removed after uninstall"
else
  bad "Antigravity symlink still present after uninstall"
fi

# Test Makefile parameterized dev/uninstall via TARGETS / TARGET (codex and agy alias)
HOME="$TMP_HOME" make -C "$OMNIPOWERS_ROOT" --no-print-directory dev TARGETS="codex,agy" LOCALE=zh-CN >/dev/null
if [ -L "$TMP_HOME/.agents/skills/brainstorming" ] && [ -L "$TMP_HOME/.gemini/config/skills/brainstorming" ]; then
  ok "make dev TARGETS=codex,agy symlinks skills"
else
  bad "make dev TARGETS=codex,agy failed to symlink"
fi

HOME="$TMP_HOME" make -C "$OMNIPOWERS_ROOT" --no-print-directory uninstall TARGETS="codex agy" >/dev/null
if [ ! -e "$TMP_HOME/.agents/skills/brainstorming" ] && [ ! -e "$TMP_HOME/.gemini/config/skills/brainstorming" ]; then
  ok "make uninstall TARGETS='codex agy' removes symlinks"
else
  bad "make uninstall TARGETS='codex agy' left symlinks behind"
fi

# Isolated fake repo tests: .install.conf parser (quotes, comments, CRLF, no trailing newline),
# empty TARGETS exit 2, relative symlinks + trailing slashes, cross-host retired symlink pruning,
# valid user alias preservation, and non-zero exit (1) + stderr on real-dir collision.
FAKE_REPO="$TMP_HOME/fake-repo"
mkdir -p "$FAKE_REPO/scripts" "$FAKE_REPO/skills/en/alpha" "$FAKE_REPO/skills/zh-CN/alpha" \
         "$FAKE_REPO/skills/en/retiring" "$FAKE_REPO/skills/zh-CN/retiring"
cp "$OMNIPOWERS_ROOT/scripts/install-skills.sh" "$FAKE_REPO/scripts/install-skills.sh"
chmod +x "$FAKE_REPO/scripts/install-skills.sh"
for f in "$FAKE_REPO/skills/en/alpha/SKILL.md" "$FAKE_REPO/skills/zh-CN/alpha/SKILL.md" \
         "$FAKE_REPO/skills/en/retiring/SKILL.md" "$FAKE_REPO/skills/zh-CN/retiring/SKILL.md"; do
  printf -- '---\nname: test\ndescription: test\n---\n' > "$f"
done

# 1) .install.conf with comments, spaces around =, quotes, CRLF, and no trailing newline
printf '# comment line\r\ntargets = "codex, agy" # inline comment\r\nlocale = '\''zh-CN'\''' > "$FAKE_REPO/.install.conf"
conf_out="$(HOME="$TMP_HOME" bash "$FAKE_REPO/scripts/install-skills.sh" dev)"
assert_contains "$conf_out" "selected locale: zh-CN" ".install.conf parses single-quoted locale without trailing newline"
assert_contains "$conf_out" "targets: codex antigravity" ".install.conf parses double-quoted targets with inline comment and spaces"
conf_st="$(HOME="$TMP_HOME" bash "$FAKE_REPO/scripts/install-skills.sh" status)"
assert_contains "$conf_st" "Codex[[:space:]]+→" ".install.conf status includes configured Codex target (I-7)"
assert_contains "$conf_st" "Antigravity[[:space:]]+→" ".install.conf status includes configured Antigravity target (I-7)"
assert_not_contains "$conf_st" "Claude Code[[:space:]]+→" ".install.conf status filters out unconfigured Claude Code target (I-7)"

# 2) Empty TARGETS in .install.conf or CLI exits 2
printf 'targets = "" # empty\n' > "$FAKE_REPO/.install.conf"
HOME="$TMP_HOME" bash "$FAKE_REPO/scripts/install-skills.sh" status >/dev/null 2>&1
rc_empty=$?
[ "$rc_empty" = 2 ] && ok "empty TARGETS in .install.conf exits 2" || bad "empty TARGETS exited $rc_empty (want 2)"
rm -f "$FAKE_REPO/.install.conf"

# 3) Relative symlink with trailing slash + parent symlink (/var -> /private/var on macOS) recognized as ours
rm -rf "$TMP_HOME/.claude/skills" "$TMP_HOME/.agents/skills" "$TMP_HOME/.gemini/config/skills"
mkdir -p "$TMP_HOME/.claude/skills"
ln -s "../../fake-repo/skills/en/alpha/" "$TMP_HOME/.claude/skills/alpha"
rel_st="$(HOME="$TMP_HOME" bash "$FAKE_REPO/scripts/install-skills.sh" status --targets claude --locale en)"
assert_contains "$rel_st" "alpha \\(linked locale: en\\)" "relative symlink with trailing slash is normalized and recognized as ours"

# 4) Cross-host retired symlink pruning + valid user alias preservation
HOME="$TMP_HOME" bash "$FAKE_REPO/scripts/install-skills.sh" dev --targets "claude codex antigravity" --locale en >/dev/null
FAKE_REPO_PHYS="$(cd "$FAKE_REPO" && pwd -P)"
ln -s "$FAKE_REPO_PHYS/skills/en/alpha" "$TMP_HOME/.claude/skills/my-alpha-alias"
rm -rf "$FAKE_REPO/skills/en/retiring" "$FAKE_REPO/skills/zh-CN/retiring"

# Run dev targeting ONLY antigravity: retired symlinks in claude and codex MUST still be pruned,
# while valid user alias my-alpha-alias in claude MUST survive!
prune_out="$(HOME="$TMP_HOME" bash "$FAKE_REPO/scripts/install-skills.sh" dev --targets antigravity --locale en 2>/dev/null)"
if [ ! -L "$TMP_HOME/.claude/skills/retiring" ] && \
   [ ! -L "$TMP_HOME/.agents/skills/retiring" ] && \
   [ ! -L "$TMP_HOME/.gemini/config/skills/retiring" ]; then
  ok "retired symlinks pruned across all 3 discovery dirs even when only 1 target is active"
else
  bad "retired dangling symlink survived in an unconfigured host dir"
fi
if [ -L "$TMP_HOME/.claude/skills/my-alpha-alias" ]; then
  ok "valid user alias pointing to live skill is preserved"
else
  bad "valid user alias was wrongly pruned"
fi

# 5) Real directory collision writes err() to stderr and exits 1 without deleting directory
rm -f "$TMP_HOME/.claude/skills/alpha" "$TMP_HOME/.claude/skills/my-alpha-alias"
mkdir -p "$TMP_HOME/.claude/skills/alpha"
printf 'keep\n' > "$TMP_HOME/.claude/skills/alpha/user.txt"
coll_err="$(HOME="$TMP_HOME" bash "$FAKE_REPO/scripts/install-skills.sh" dev --targets claude --locale en 2>&1 >/dev/null)"
rc_coll=$?
[ "$rc_coll" = 1 ] && ok "real-dir collision exits 1" || bad "real-dir collision exited $rc_coll (want 1)"
assert_contains "$coll_err" "real file/dir at .*/alpha" "collision error is emitted on stderr"
[ -f "$TMP_HOME/.claude/skills/alpha/user.txt" ] && ok "real directory contents preserved on collision" || bad "real directory was modified"

summary
