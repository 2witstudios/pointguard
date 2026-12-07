#!/bin/zsh
# Install pointguard into every agent CLI: this repo is the single source of
# truth, and every installed skill or instructions file is a symlink back here.
#
#   skills/*         -> ~/.claude/skills, ~/.agents/skills (Codex, Gemini, ...),
#                       ~/.config/opencode/skills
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

REPO="$(cd "$(dirname "$0")" && pwd)"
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

# A shared and a Codex-only skill must not share a name.
for skill in "$REPO"/codex-skills/*(/N); do
  if [[ -e "$REPO/skills/${skill:t}" ]]; then
    echo "error: ${skill:t} is in both skills/ and codex-skills/" >&2; exit 1
  fi
done

# True when dest is a symlink into this repo.
ours() { [[ -L "$1" && "${1:A}" == "$REPO"/* ]]; }

# True when the CLI owning this path is installed (its config dir exists).
cli_present() {
  local root="${1#$HOME/}"; root="$HOME/${root%%/*}"
  [[ "$root" == "$HOME/.config" ]] && root="$HOME/.config/opencode"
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
  elif [[ -L "$dest" || -e "$dest" ]]; then
    if (( ! FORCE )); then echo "skip $dest (not ours, use --force to replace)"; return; fi
    backup "$dest"
  fi
  mkdir -p "${dest:h}"
  ln -s "$src" "$dest"
  echo "linked $dest -> $src"
}

# Take our name out of dest: our link is removed; anything else only with --force.
unlink_name() {
  local dest="$1"
  if ours "$dest"; then
    rm -f "$dest"; echo "unlinked $dest"
  elif [[ -L "$dest" || -e "$dest" ]]; then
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
      if ours "$target/$old" || [[ -L "$target/$old" && ! -e "$target/$old" ]]; then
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
install_skills codex-skills $CODEX_ONLY

# Shared skills reach Codex through ~/.agents/skills; drop duplicates.
for target in $CODEX_ONLY; do
  [[ -d "$target" ]] || continue
  for skill in "$REPO"/skills/*(/N); do unlink_name "$target/${skill:t}"; done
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
