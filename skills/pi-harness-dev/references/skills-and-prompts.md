# Skills & Prompt Templates Reference

Grounded in `docs/skills.md` and `docs/prompt-templates.md`.

## Skills

Self-contained capability packages the agent loads on-demand. pi implements the
[Agent Skills standard](https://agentskills.io/specification) (lenient: most
violations warn but still load). Progressive disclosure: only `name` + `description`
are always in context; the full `SKILL.md` is `read` when a task matches (models
don't always auto-load — force with `/skill:name`).

### Structure
```
my-skill/
├── SKILL.md        # required: frontmatter + instructions
├── scripts/        # helper scripts the model invokes via bash
├── references/     # deep docs loaded on demand (use relative links)
└── assets/         # templates, data
```

### Frontmatter
| Field | Req | Notes |
|-------|-----|-------|
| `name` | yes | 1–64 chars, `[a-z0-9-]`, no leading/trailing/consecutive hyphens. **pi does NOT require name == dir** (unlike the standard) — good for shared dirs. |
| `description` | yes | ≤1024 chars; decides when the skill loads — be specific (what it does AND when to use it). Missing description = skill not loaded. |
| `license` | no | |
| `compatibility` | no | ≤500 chars, environment requirements |
| `metadata` | no | arbitrary key-values |
| `allowed-tools` | no | space-delimited pre-approved tools (experimental) |
| `disable-model-invocation` | no | `true` hides from system prompt; user must `/skill:name` |

### Locations & discovery
- Global: `~/.pi/agent/skills/`, `~/.agents/skills/`
- Project: `.pi/skills/`, `.agents/skills/` (cwd up to git/fs root)
- Packages (`skills/` dir or `pi.skills`), settings `skills[]`, CLI `--skill <path>`
  (repeatable, loads even with `--no-skills`).
- In `~/.pi/agent/skills/` and `.pi/skills/`, root `.md` files load as individual
  skills. In `~/.agents/skills/` and `.agents/skills/`, **root `.md` files are
  ignored** — must be a dir with `SKILL.md`. Name collisions: first found wins (warns).

### Commands
`/skill:name` loads + executes; args append as `User: <args>`. Toggle with
`enableSkillCommands` in settings.

### Cross-harness sharing (important for this setup)
`~/.agents/skills/` is read by **pi AND Claude Code AND Codex** conventions. A
single `SKILL.md` there serves all three — which is why this very skill lives at
`~/.agents/skills/pi-harness-dev/`. To pull in another harness's skills, add to
settings:
```json
{ "skills": ["~/.claude/skills", "~/.codex/skills"] }
```
Public skill repos: `anthropics/skills`, `badlogic/pi-skills`.

## Prompt Templates

Markdown snippets that expand when you type `/name` (filename without `.md`).

```markdown
---
description: Review staged git changes
argument-hint: "<focus>"
---
Review the staged changes (`git diff --cached`). Focus on: $@
```

- Filename → command name (`review.md` → `/review`). `description` optional (else
  first non-empty line). `argument-hint`: `<required>` / `[optional]` shown in
  autocomplete.
- Args: `$1`, `$2`, … positional; `$@` / `$ARGUMENTS` = all; `${@:N}` from Nth;
  `${@:N:L}` L args from N.
- Locations: `~/.pi/agent/prompts/*.md`, `.pi/prompts/*.md`, package `prompts/` or
  `pi.prompts`, settings `prompts[]`, CLI `--prompt-template <path>`. Discovery is
  **non-recursive** — add subdirs explicitly. Disable with `--no-prompt-templates`.

### Skill vs Prompt Template
- **Prompt template** = a canned message the *user* fires with `/name` (one-shot
  expansion into the editor).
- **Skill** = an instruction set the *model* pulls in when relevant (or `/skill:`),
  can carry scripts/assets and reference files.
