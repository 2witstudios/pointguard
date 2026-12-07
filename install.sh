#!/bin/zsh
# Install pointguard into every agent CLI: this repo is the single source of
# truth, and every installed skill or instructions file is a symlink back here.
#
#   skills/*        -> ~/.claude/skills, ~/.agents/skills (Codex, Gemini, ...),
#                      ~/.config/opencode/skills
#   codex-skills/*  -> ~/.codex/skills (Codex-only; Claude has /pu:orchestrate
#                      and its own planning)
#   global/AGENTS.md -> ~/.claude/AGENTS.md, ~/.config/opencode/AGENTS.md,
#                      ~/.codex/AGENTS.md
#
# Codex also reads ~/.agents/skills, so a shared skill installed in
# ~/.codex/skills would show up twice: install.sh moves those copies out.
#
#   install.sh          — link everything; leave non-link copies in place
#   install.sh --force  — also replace non-link copies (and legacy aidd-* names)
#
# Nothing is deleted: a replaced copy moves to ~/.pointguard-backup/<time>/.
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
SHARED_TARGETS=("$HOME/.claude/skills" "$HOME/.agents/skills" "$HOME/.config/opencode/skills")
CODEX_TARGETS=("$HOME/.codex/skills")
GLOBAL_TARGETS=("$HOME/.claude/AGENTS.md" "$HOME/.config/opencode/AGENTS.md" "$HOME/.codex/AGENTS.md")
BACKUP="$HOME/.pointguard-backup/$(date +%Y%m%d-%H%M%S)"
FORCE=0
[[ "${1:-}" == "--force" ]] && FORCE=1

# legacy name -> new name (installed under the old aidd- prefix)
LEGACY=(aidd-triage:triage aidd-geo-interview:geo-interview)

# Move a non-link path into the backup dir.
backup() {
  local dest="$1" keep="$BACKUP/${1#$HOME/}"
  mkdir -p "${keep:h}"
  mv "$dest" "$keep"
  echo "moved $dest -> $keep"
}

# Point dest at src: replace a link; replace a copy only with --force.
link() {
  local src="$1" dest="$2"
  mkdir -p "${dest:h}"
  if [[ -L "$dest" ]]; then
    rm -f "$dest"
  elif [[ -e "$dest" ]]; then
    if (( ! FORCE )); then echo "skip $dest (a copy, use --force to replace)"; return; fi
    backup "$dest"
  fi
  ln -s "$src" "$dest"
  echo "linked $dest -> $src"
}

# Remove dest if it is ours (a link) or, with --force, back up a copy.
unlink_ours() {
  local dest="$1"
  if [[ -L "$dest" ]]; then
    rm -f "$dest"; echo "unlinked $dest"
  elif [[ -e "$dest" ]]; then
    if (( ! FORCE )); then echo "skip $dest (a duplicate copy, use --force to move it out)"; return; fi
    backup "$dest"
  fi
}

install_skills() {
  local source_dir="$1"; shift
  local target skill old new
  for target in "$@"; do
    for pair in $LEGACY; do
      old="${pair%%:*}"; new="${pair##*:}"
      if [[ -e "$target/$old" && ! -L "$target/$old" ]] && (( FORCE )); then backup "$target/$old"; fi
    done
    for skill in "$REPO/$source_dir"/*(/N); do
      link "$skill" "$target/${skill:t}"
    done
  done
}

install_skills skills $SHARED_TARGETS
install_skills codex-skills $CODEX_TARGETS

# Shared skills reach Codex through ~/.agents/skills; drop duplicates.
for target in $CODEX_TARGETS; do
  for skill in "$REPO"/skills/*(/N); do unlink_ours "$target/${skill:t}"; done
done
# Codex-only skills do not belong in the shared dirs.
for target in $SHARED_TARGETS; do
  for skill in "$REPO"/codex-skills/*(/N); do unlink_ours "$target/${skill:t}"; done
done

for dest in $GLOBAL_TARGETS; do
  link "$REPO/global/AGENTS.md" "$dest"
done
