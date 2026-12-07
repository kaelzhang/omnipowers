#!/usr/bin/env bash
# install-skills.sh — install omnipowers skills into Claude Code, Codex, and Antigravity.
#
# Skills from skills/<locale>/<name> are SYMLINKED as <name>, so edits auto-apply:
#   - Claude Code hot-reloads SKILL.md edits live in the current session.
#   - Codex auto-detects skill changes (restart Codex if an update does not show).
#   - Antigravity discovers global skills from ~/.gemini/config/skills/<name>.
#
# Discovery dirs (official):
#   Claude Code : ~/.claude/skills/<name>         https://code.claude.com/docs/en/skills
#   Codex       : ~/.agents/skills/<name>         https://developers.openai.com/codex/skills
#   Antigravity : ~/.gemini/config/skills/<name>  https://antigravity.google/docs/skills
#
# Usage:
#   install-skills.sh status [--locale en|zh-CN] [--targets "claude codex antigravity"]
#   install-skills.sh dev         # analyze, then symlink skills (idempotent; FORCE=1 to relink)
#   install-skills.sh uninstall   # remove omnipowers symlinks
#
# Configuration: CLI > OMNIPOWERS_TARGETS / OMNIPOWERS_LOCALE > .install.conf
# > defaults (targets=claude codex antigravity, locale=en). Never uses LANG.
# .install.conf contains key=value lines: targets=claude codex antigravity and locale=en.
# Env:
#   FORCE=1   re-link even if already installed, and replace a foreign symlink.
#             Never deletes a real file/directory.

set -euo pipefail
unset CDPATH

REPO="$(cd "$(dirname "$0")/.." && pwd -P)"
SKILLS_ROOT="$REPO/skills"
FORCE="${FORCE:-0}"
ALL_KNOWN_TARGETS="claude codex antigravity"

CLAUDE_DIR="$HOME/.claude/skills"
CODEX_DIR="$HOME/.agents/skills"
ANTIGRAVITY_DIR="$HOME/.gemini/config/skills"

trim_ws() {
  local s="${1//$'\r'/}"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

unquote_val() {
  local v
  v="$(trim_ws "$1")"
  case "$v" in
    \"*\") v="${v#\"}"; v="${v%\"}" ;;
    \'*\') v="${v#\'}"; v="${v%\'}" ;;
  esac
  trim_ws "$v"
}

# Read data only; never execute checkout configuration as shell code.
CONF_TARGETS="claude codex antigravity"
CONF_LOCALE="en"
if [ -f "$REPO/.install.conf" ]; then
  while IFS= read -r raw_line || [ -n "$raw_line" ]; do
    raw_line="${raw_line//$'\r'/}"
    raw_line="${raw_line%%#*}"
    raw_line="$(trim_ws "$raw_line")"
    [ -n "$raw_line" ] || continue
    case "$raw_line" in *=*) ;; *) continue ;; esac
    key="$(trim_ws "${raw_line%%=*}")"
    value="$(unquote_val "${raw_line#*=}")"
    case "$key" in
      targets) CONF_TARGETS="$value" ;;
      locale)  CONF_LOCALE="$value" ;;
    esac
  done < "$REPO/.install.conf"
fi

if [ "${OMNIPOWERS_TARGETS+x}" = "x" ]; then
  TARGETS="$OMNIPOWERS_TARGETS"
else
  TARGETS="$CONF_TARGETS"
fi
if [ "${OMNIPOWERS_LOCALE+x}" = "x" ]; then
  LOCALE="$OMNIPOWERS_LOCALE"
else
  LOCALE="$CONF_LOCALE"
fi

COMMAND="${1:-status}"
[ "$#" -eq 0 ] || shift
CLI_TARGETS=""
CLI_TARGETS_SET=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --locale)
      [ "$#" -ge 2 ] && [ -n "$2" ] || { printf 'missing value for %s\n' "$1" >&2; exit 2; }
      LOCALE="$2"
      shift 2 ;;
    --targets)
      [ "$#" -ge 2 ] || { printf 'missing value for %s\n' "$1" >&2; exit 2; }
      CLI_TARGETS="$2"
      CLI_TARGETS_SET=1
      shift 2 ;;
    claude|codex|antigravity|agy)
      CLI_TARGETS="${CLI_TARGETS:+$CLI_TARGETS }$1"
      CLI_TARGETS_SET=1
      shift ;;
    *) printf 'unknown argument: %s\n' "$1" >&2; exit 2 ;;
  esac
done
[ "$CLI_TARGETS_SET" = 0 ] || TARGETS="$CLI_TARGETS"

available_locales() {
  local d
  for d in "$SKILLS_ROOT"/*/; do
    [ -d "$d" ] || continue
    basename "$d"
  done
}
AVAILABLE_LOCALES="$(available_locales | paste -sd ' ' -)"
if [ -z "$LOCALE" ] || [ "$LOCALE" = "." ] || [ "$LOCALE" = ".." ] || [[ "$LOCALE" == */* ]] || [ ! -d "$SKILLS_ROOT/$LOCALE" ]; then
  printf 'unknown locale: %s (available locales: %s)\n' "$LOCALE" "$AVAILABLE_LOCALES" >&2
  exit 2
fi
SKILLS_DIR="$SKILLS_ROOT/$LOCALE"

target_dir()          { case "$1" in claude) printf '%s' "$CLAUDE_DIR" ;; codex) printf '%s' "$CODEX_DIR" ;; antigravity) printf '%s' "$ANTIGRAVITY_DIR" ;; esac; }
target_label()        { case "$1" in claude) printf 'Claude     ' ;; codex) printf 'Codex      ' ;; antigravity) printf 'Antigravity' ;; esac; }
target_status_label() { case "$1" in claude) printf 'Claude Code' ;; codex) printf 'Codex' ;; antigravity) printf 'Antigravity' ;; esac; }

normalize_targets() {
  local raw="${1//,/ }" out="" t canon
  for t in $raw; do
    case "$t" in
      claude|codex|antigravity) canon="$t" ;;
      agy) canon="antigravity" ;;
      *) printf 'unknown target: %s (use claude, codex, and/or antigravity/agy)\n' "$t" >&2; exit 2 ;;
    esac
    case " $out " in
      *" $canon "*) ;;
      *) out="${out:+$out }$canon" ;;
    esac
  done
  printf '%s' "$out"
}
TARGETS="$(normalize_targets "$TARGETS")"
if [ -z "$TARGETS" ]; then
  printf 'no targets specified (use claude, codex, and/or antigravity/agy)\n' >&2
  exit 2
fi

if [ -t 1 ]; then
  B=$'\033[1m'; G=$'\033[32m'; Y=$'\033[33m'; R=$'\033[31m'; C=$'\033[36m'; N=$'\033[0m'
else
  B=''; G=''; Y=''; R=''; C=''; N=''
fi

info() { printf '%s\n' "$*"; }
ok()   { printf '  %s✓%s %s\n' "$G" "$N" "$*"; }
warn() { printf '  %s!%s %s\n' "$Y" "$N" "$*"; }
err()  { printf '  %s✗%s %s\n' "$R" "$N" "$*" >&2; }

# Print skill names in the selected locale.
skill_names() {
  local d
  for d in "$SKILLS_DIR"/*/; do
    [ -f "${d}SKILL.md" ] || continue
    basename "$d"
  done
}

cli_path() { command -v "$1" 2>/dev/null || true; }

# Resolve relative/absolute symlink targets cleanly (normalizing trailing slashes,
# `..` segments, and symlinked ancestor directories, even on dangling leaves).
link_target() {
  local link="$1" target
  target="$(readlink "$link")"
  case "$target" in
    "$SKILLS_ROOT"/*/*)
      case "$target" in
        */|*/../*|*/./*|*/..|*/.) ;;
        *) printf '%s\n' "$target"; return 0 ;;
      esac
      ;;
  esac
  python3 -c '
import os, sys
link, raw = sys.argv[1], sys.argv[2]
if os.path.isabs(raw):
    p = os.path.normpath(raw)
else:
    p = os.path.normpath(os.path.join(os.path.realpath(os.path.dirname(link)), raw))
leaf = os.path.basename(p)
parent = os.path.dirname(p)
tail = [leaf] if leaf else []
cur = parent
while not os.path.exists(cur) and cur != os.path.dirname(cur):
    tail.append(os.path.basename(cur))
    cur = os.path.dirname(cur)
if os.path.exists(cur):
    cur = os.path.realpath(cur)
for part in reversed(tail):
    cur = os.path.join(cur, part)
print(os.path.normpath(cur))
' "$link" "$target"
}

# Only locale-scoped links into this checkout belong to us.
ours() { case "$1" in "$SKILLS_ROOT"/*/*) return 0 ;; *) return 1 ;; esac; }
linked_locale() { local rest="${1#"$SKILLS_ROOT"/}"; printf '%s' "${rest%%/*}"; }

retired_links() { # dir
  local dir="$1" link name target target_skill
  [ -d "$dir" ] || return 0
  for link in "$dir"/*; do
    [ -L "$link" ] || continue
    name="$(basename "$link")"
    target="$(link_target "$link")"
    ours "$target" || continue
    target_skill="$(basename "$target")"
    # A link is retired when its target SKILL.md is gone, or when $name was a
    # direct skill link (not a valid user alias) whose skill dir no longer exists
    # in the selected locale.
    if [ ! -f "$target/SKILL.md" ] || { [ "$name" = "$target_skill" ] && [ ! -d "$SKILLS_ROOT/$LOCALE/$name" ]; }; then
      printf '%s\n' "$name"
    fi
  done
}

prune_retired() { # dir label
  local dir="$1" label="$2" name rlinks
  rlinks="$(retired_links "$dir")"
  [ -n "$rlinks" ] || return 0
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    rm -f "$dir/$name"
    warn "$label: $name (removed — retired from this repo)"
  done <<< "$rlinks"
}

status_target() { # label dir
  local label="$1" dir="$2" name link target old snames rlinks
  info "  ${C}$label${N}  →  $dir"
  [ -d "$dir" ] || warn "    directory does not exist yet (created on install)"
  snames="$(skill_names)"
  if [ -n "$snames" ]; then
    while IFS= read -r name; do
      [ -n "$name" ] || continue
      link="$dir/$name"
      if [ -L "$link" ]; then
        target="$(link_target "$link")"
        if [ "$target" = "$SKILLS_DIR/$name" ]; then
          ok "    $name (linked locale: $LOCALE)"
        elif ours "$target"; then
          old="$(linked_locale "$target")"
          warn "    $name (linked locale: $old; mismatch, selected $LOCALE — run make dev to switch)"
        else
          warn "    $name (foreign symlink → $(readlink "$link"))"
        fi
      elif [ -e "$link" ]; then
        err "    $name (real file/dir present — not managed by omnipowers)"
      else
        info "    $name (not installed)"
      fi
    done <<< "$snames"
  fi
  rlinks="$(retired_links "$dir")"
  if [ -n "$rlinks" ]; then
    while IFS= read -r name; do
      [ -n "$name" ] || continue
      err "    $name (RETIRED from this repo but still installed — run 'make dev' to prune)"
    done <<< "$rlinks"
  fi
}

print_status() {
  info "${B}omnipowers — environment status${N}"
  info "  repo: $REPO"
  info "  selected locale: $LOCALE"
  info "  available locales: $AVAILABLE_LOCALES"
  info ""
  info "${B}Hosts${N}"
  local claude codex agy
  claude="$(cli_path claude)"; codex="$(cli_path codex)"; agy="$(cli_path agy)"
  if [ -n "$claude" ]; then ok "Claude Code: $claude"; else warn "Claude Code: not found"; fi
  if [ -n "$codex" ];  then ok "Codex: $codex";        else warn "Codex: not found"; fi
  if [ -n "$agy" ]; then
    ok "Antigravity: $agy"
  elif [ -d "$HOME/.gemini/antigravity" ]; then
    ok "Antigravity: $HOME/.gemini/antigravity"
  elif [ -d "$HOME/.gemini/antigravity-ide" ]; then
    ok "Antigravity: $HOME/.gemini/antigravity-ide"
  else
    warn "Antigravity: not found"
  fi
  info ""
  info "${B}Skills in this repo${N}"
  local n=0 name snames
  snames="$(skill_names)"
  if [ -n "$snames" ]; then
    while IFS= read -r name; do
      [ -n "$name" ] || continue
      n=$((n + 1))
      info "  - $name"
    done <<< "$snames"
  fi
  [ "$n" -gt 0 ] || warn "no skills found under $SKILLS_DIR"
  info ""
  info "${B}Install state${N}"
  info "  targets: $TARGETS"
  local t
  for t in $TARGETS; do
    status_target "$(target_status_label "$t")" "$(target_dir "$t")"
  done
}

INSTALL_ERRORS=0

link_one() { # name dir label
  local name="$1" dir="$2" label="$3"
  local src="$SKILLS_DIR/$name" link="$dir/$name" target old
  mkdir -p "$dir"
  if [ -L "$link" ]; then
    target="$(link_target "$link")"
    if [ "$target" = "$src" ]; then
      if [ "$FORCE" = "1" ]; then rm -f "$link"; ln -s "$src" "$link"; ok "$label: $name (re-linked)"
      else ok "$label: $name (already installed)"; fi
    elif ours "$target"; then
      old="$(linked_locale "$target")"
      rm -f "$link"; ln -s "$src" "$link"; ok "$label: $name (switched $old → $LOCALE)"
    elif [ "$FORCE" = "1" ]; then
      rm -f "$link"; ln -s "$src" "$link"; warn "$label: $name (replaced foreign symlink)"
    else
      warn "$label: $name (foreign symlink exists; FORCE=1 to replace)"
    fi
    return
  fi
  if [ -e "$link" ]; then
    err "$label: $name (real file/dir at $link — refusing to delete; remove it manually)"
    INSTALL_ERRORS=$((INSTALL_ERRORS + 1))
    return
  fi
  ln -s "$src" "$link"; ok "$label: $name (installed)"
}

do_install() {
  info "${B}Installing omnipowers skills${N} (FORCE=$FORCE, targets: $TARGETS)"
  INSTALL_ERRORS=0
  local t
  # Always prune broken/retired ours symlinks across all known discovery dirs so
  # retired skills never linger as dangling symlinks in unconfigured hosts.
  for t in $ALL_KNOWN_TARGETS; do prune_retired "$(target_dir "$t")" "$(target_label "$t")"; done
  local any=0 name snames
  snames="$(skill_names)"
  if [ -n "$snames" ]; then
    while IFS= read -r name; do
      [ -n "$name" ] || continue
      any=1
      for t in $TARGETS; do link_one "$name" "$(target_dir "$t")" "$(target_label "$t")"; done
    done <<< "$snames"
  fi
  if [ "$any" != 1 ]; then err "no skills found under $SKILLS_DIR"; exit 1; fi
  info ""
  info "Edits to a skill's SKILL.md auto-apply through the symlink:"
  info "  - Claude Code hot-reloads live (restart once only if ~/.claude/skills"
  info "    did not exist when Claude started)."
  info "  - Codex auto-detects changes (restart Codex if one does not show)."
  info "  - Antigravity discovers global skills from ~/.gemini/config/skills."
  [ "$INSTALL_ERRORS" -eq 0 ] || exit 1
}

do_uninstall() {
  info "${B}Uninstalling omnipowers skills${N} (targets: $TARGETS)"
  local t dir label link removed
  for t in $TARGETS; do
    dir="$(target_dir "$t")"
    label="$(target_label "$t")"
    removed=0
    if [ -d "$dir" ]; then
      for link in "$dir"/*; do
        [ -L "$link" ] && ours "$(link_target "$link")" || continue
        rm -f "$link"; ok "removed $link"; removed=$((removed + 1))
      done
      rmdir "$dir" 2>/dev/null || true
    fi
    [ "$removed" -gt 0 ] || info "  $label: nothing installed"
  done
  # Also prune broken/retired ours symlinks in unconfigured hosts so no dangling
  # omnipowers symlinks survive an uninstall.
  for t in $ALL_KNOWN_TARGETS; do
    case " $TARGETS " in *" $t "*) continue ;; esac
    dir="$(target_dir "$t")"
    [ -d "$dir" ] || continue
    prune_retired "$dir" "$(target_label "$t")"
    rmdir "$dir" 2>/dev/null || true
  done
}

case "$COMMAND" in
  status)    print_status ;;
  dev)       print_status; info ""; do_install ;;
  uninstall) do_uninstall ;;
  *) err "unknown command: $COMMAND"; info 'use: status | dev | uninstall [--locale en|zh-CN] [--targets "claude codex antigravity"]'; exit 2 ;;
esac
