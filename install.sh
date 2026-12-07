#!/bin/zsh
# Install pointguard into every agent CLI: this repo is the single source of
# truth, and every installed skill or instructions file is a symlink back here.
#
#   skills/*, vendor/* -> ~/.claude/skills, ~/.agents/skills (Codex, Gemini,
#                       ...), ~/.config/opencode/skills (vendor/VENDORED.md
#                       records third-party sources)
#   codex-skills/*   -> ~/.codex/skills (Codex-only; Claude has /pu:orchestrate
#                       and its own planning)
#   global/AGENTS.md -> ~/.claude/AGENTS.md, ~/.config/opencode/AGENTS.md,
#                       ~/.codex/AGENTS.md
#
# Codex also reads ~/.agents/skills, so a shared skill installed in
# ~/.codex/skills would show up twice: install.sh keeps them out of it.
# A CLI whose config dir does not exist is skipped.
#
#   install.sh          — link everything; leave anything not ours in place
#   install.sh --force  — also replace what is not ours under our names
#
# Nothing is deleted: anything replaced (a copy, or a link pointing somewhere
# else) moves to ~/.pointguard-backup/<time>-<pid>/.
set -euo pipefail

REPO="${0:A:h}"
SHARED_TARGETS=("$HOME/.claude/skills" "$HOME/.agents/skills" "$HOME/.config/opencode/skills")
CODEX_TARGETS=("$HOME/.codex/skills")
GLOBAL_TARGETS=("$HOME/.claude/AGENTS.md" "$HOME/.config/opencode/AGENTS.md" "$HOME/.codex/AGENTS.md")
BACKUP="$HOME/.pointguard-backup/$(date +%Y%m%d-%H%M%S)-$$"
FORCE=0
case "${1:-}" in
  "") ;;
  --force) FORCE=1 ;;
  *) echo "usage: install.sh [--force]" >&2; exit 2 ;;
esac

# legacy names (installed under the old aidd- prefix)
LEGACY=(aidd-triage aidd-geo-interview)

# Skill names must be unique across skills/, vendor/ and codex-skills/.
typeset -A SEEN
for skill in "$REPO"/{skills,vendor,codex-skills}/*(/N); do
  if [[ -n "${SEEN[${skill:t}]:-}" ]]; then
    echo "error: ${skill:t} is in both ${SEEN[${skill:t}]} and ${skill:h:t}/" >&2; exit 1
  fi
  SEEN[${skill:t}]="${skill:h:t}/"
done

# True when dest is a symlink into this repo (by its literal or resolved target).
ours() {
  [[ -L "$1" ]] || return 1
  local t; t="$(readlink "$1")"
  [[ "$t" != /* ]] && t="${1:h}/$t"
  [[ "$t" == "$REPO"/* || "${t:A}" == "$REPO"/* || "${1:A}" == "$REPO"/* ]]
}

# True when dest is a symlink to nothing (e.g. a moved or re-cloned repo).
dangling() { [[ -L "$1" && ! -e "$1" ]]; }

# True when the CLI owning this path is installed (its config dir exists).
# ~/.agents is a shared dir, not a CLI: it counts as present when it exists
# or when Codex (which reads it) is installed.
cli_present() {
  local root="${1#$HOME/}"; root="$HOME/${root%%/*}"
  [[ "$root" == "$HOME/.config" ]] && root="$HOME/.config/opencode"
  [[ "$root" == "$HOME/.agents" && -d "$HOME/.codex" ]] && return 0
  [[ -d "$root" ]]
}

# Move dest (a copy or a foreign link) into the backup dir.
backup() {
  local dest="$1" keep="$BACKUP/${1#$HOME/}"
  mkdir -p "${keep:h}"
  mv "$dest" "$keep"
  echo "moved $dest -> $keep"
}

# Point dest at src. Our links are replaced; anything else only with --force.
link() {
  local src="$1" dest="$2"
  if ours "$dest"; then
    rm -f "$dest"
  elif dangling "$dest"; then
    backup "$dest"
  elif [[ -L "$dest" || -e "$dest" ]]; then
    if (( ! FORCE )); then echo "skip $dest (not ours, use --force to replace)"; return; fi
    backup "$dest"
  fi
  mkdir -p "${dest:h}"
  ln -s "$src" "$dest"
  echo "linked $dest -> $src"
}

# Take our name out of dest: our link is removed. With "copies", a copy of
# the same skill (a stale duplicate) is also moved out under --force;
# without it, anything not ours is left alone.
unlink_name() {
  local dest="$1" mode="${2:-}"
  if ours "$dest"; then
    rm -f "$dest"; echo "unlinked $dest"
  elif [[ "$mode" == copies && ( -L "$dest" || -e "$dest" ) ]]; then
    if (( ! FORCE )); then echo "skip $dest (not ours, use --force to move it out)"; return; fi
    backup "$dest"
  fi
}

install_skills() {
  local source_dir="$1"; shift
  local target skill old
  for target in "$@"; do
    cli_present "$target" || { echo "skip $target (CLI not installed)"; continue; }
    for old in $LEGACY; do
      if ours "$target/$old" || dangling "$target/$old"; then
        rm -f "$target/$old"; echo "unlinked legacy $target/$old"
      elif [[ -e "$target/$old" ]] && (( FORCE )); then
        backup "$target/$old"
      fi
    done
    for skill in "$REPO/$source_dir"/*(/N); do
      link "$skill" "$target/${skill:t}"
    done
  done
}

# A Codex dir aliased to a shared dir (e.g. ~/.codex/skills linked to
# ~/.agents/skills) is not a Codex-only dir: skip it rather than leak
# Codex-only skills into every CLI.
typeset -a SHARED_RESOLVED CODEX_ONLY
for target in $SHARED_TARGETS; do SHARED_RESOLVED+=("${target:A}"); done
for target in $CODEX_TARGETS; do
  if (( ${SHARED_RESOLVED[(Ie)${target:A}]} )); then
    echo "skip $target (an alias of a shared skills dir; Codex-only skills not installed)"
  else
    CODEX_ONLY+=("$target")
  fi
done

install_skills skills $SHARED_TARGETS
install_skills vendor $SHARED_TARGETS
install_skills codex-skills $CODEX_ONLY

# Shared skills reach Codex through ~/.agents/skills; drop duplicates.
# Only once ~/.agents/skills holds them, so Codex never loses a skill.
for target in $CODEX_ONLY; do
  [[ -d "$target" ]] || continue
  for skill in "$REPO"/{skills,vendor}/*(/N); do
    if ours "$HOME/.agents/skills/${skill:t}"; then unlink_name "$target/${skill:t}" copies; fi
  done
done
# Codex-only skills do not belong in the shared dirs.
for target in $SHARED_TARGETS; do
  [[ -d "$target" ]] || continue
  for skill in "$REPO"/codex-skills/*(/N); do unlink_name "$target/${skill:t}"; done
done

for dest in $GLOBAL_TARGETS; do
  cli_present "$dest" || { echo "skip $dest (CLI not installed)"; continue; }
  link "$REPO/global/AGENTS.md" "$dest"
done
