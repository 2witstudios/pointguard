---
name: pi-harness-dev
description: Reference for developing the pi.dev coding-agent harness (@earendil-works/pi-coding-agent) — writing pi Extensions (TypeScript ExtensionAPI), Skills, Prompt Templates, Themes, and Pi Packages, plus the SDK and RPC integration surface. Use when building or modifying pi extensions/skills/prompts/packages, embedding pi via the SDK/RPC, or molding workflows (AIDD, PageSpace, PurePoint-style orchestration) onto pi's extension points.
metadata:
  pi-version: "0.74.0"
  source-repo: "https://github.com/earendil-works/pi"
  source-path: "~/production/pi/packages/coding-agent"
  grounded-at-commit: "e56521e3"
---

# pi.dev Harness Development

**pi** (`@earendil-works/pi-coding-agent`, "pi.dev") is a minimal, aggressively
extensible terminal coding harness. The core ships four tools (`read`, `write`,
`edit`, `bash`) and **deliberately omits** MCP, sub-agents, plan mode, permission
popups, background bash, and todos. The design intent: **extend pi, don't fork it.**
Everything else is built on five extension points.

This skill is a **development reference**. When building anything for pi, load the
relevant `references/` file below and verify against the cloned source — do not
invent API names. Authoritative source of truth (ground every claim here):

- API types: `~/production/pi/packages/coding-agent/src/core/extensions/types.ts`
- Docs: `~/production/pi/packages/coding-agent/docs/` (`extensions.md`, `skills.md`,
  `prompt-templates.md`, `packages.md`, `sdk.md`, `rpc.md`, `json.md`,
  `settings.md`, `models.md`, `custom-provider.md`, `compaction.md`)
- Working examples: `~/production/pi/packages/coding-agent/examples/extensions/`
  and `examples/sdk/`

> Installed pi (`which pi`) may lag the cloned repo. When they disagree, the
> cloned `src/` + `docs/` at the pinned commit win for *authoring*; the installed
> binary wins for *what runs today*. Re-ground after `git pull` + `pi update`.

## The five extension points

| Point | What it is | Author in | Lives in |
|-------|-----------|-----------|----------|
| **Skills** | On-demand capability packages (Agent Skills standard, `SKILL.md`); `/skill:name` | Markdown | `~/.pi/agent/skills/`, `~/.agents/skills/`, `.pi/skills/`, `.agents/skills/` |
| **Prompt Templates** | Reusable prompts, `/name`, `$1`/`$@` args | Markdown | `~/.pi/agent/prompts/`, `.pi/prompts/` |
| **Extensions** | TypeScript modules: tools, commands, events, UI, providers | TypeScript (`ExtensionAPI`) | `~/.pi/agent/extensions/`, `.pi/extensions/`; `-e path.ts` to test; `/reload` hot-reloads |
| **Themes** | TUI color themes (hot-reload) | JSON | `~/.pi/agent/themes/`, `.pi/themes/` |
| **Pi Packages** | Bundle any/all of the above; share via npm or git | `package.json` `pi` manifest + `keywords:["pi-package"]` | `pi install npm:\|git:\|https:\|ssh:\|<path>` |

Context / system-prompt files pi loads: `AGENTS.md` (or `CLAUDE.md`) walking up
from cwd + `~/.pi/agent/AGENTS.md`; replace the system prompt with `.pi/SYSTEM.md`
(or `~/.pi/agent/SYSTEM.md`), append with `APPEND_SYSTEM.md`.

## Pick the right tool (decision rule)

- **Deterministic logic / new LLM-callable capability** → an **Extension** with
  `pi.registerTool` (or a CLI tool the model calls via `bash` documented by a
  **Skill** — pi's "no MCP" stance favors CLI-tools-with-READMEs).
- **A reusable instruction/workflow the model loads on demand** → a **Skill**.
- **A canned prompt the user invokes with `/name`** → a **Prompt Template**.
- **Intercept/modify/gate agent behavior** (block tool calls, inject context,
  custom compaction, plan mode, sub-agents, checkpoints) → an **Extension** event
  handler. pi exposes no plugin hooks beyond `pi.on(...)`.
- **Embed pi in another app / drive it from another language** → **SDK** (same
  process, typed) or **RPC mode** (subprocess, JSONL). See `references/sdk-and-rpc.md`.
- **Distribute to others / the team** → wrap it in a **Pi Package**.

## References

- `references/extension-api.md` — the full `ExtensionAPI`: factory shape,
  `registerTool`/`registerCommand`/`registerShortcut`/`registerFlag`/
  `registerMessageRenderer`/`registerProvider`, every `pi.on(...)` event with its
  result type, `ctx`/`ctx.ui`, and the canonical `execute` signature (+ a doc
  inconsistency to avoid).
- `references/skills-and-prompts.md` — authoring pi Skills and Prompt Templates,
  discovery rules, cross-harness skill sharing (pi ↔ Claude Code ↔ Codex).
- `references/packages.md` — Pi Package manifest, dependencies (peer vs bundled),
  install sources, filtering, project-local installs, `npmCommand`.
- `references/sdk-and-rpc.md` — `createAgentSession`, `AgentSessionRuntime`, run
  modes, key exports, and RPC/JSON modes.
- `references/capability-map.md` — maps the pi.dev harness goals (run in
  containers, manage PageSpace, drive dev loops + orchestration) to the exact
  extension point and the real example file(s) that demonstrate the pattern.

## Authoring conventions (for skills/extensions you write here)

- Keep `SKILL.md` concise; push deep material into `references/` (progressive
  disclosure). Skill `description` decides when it loads — be specific.
- Extensions: `export default function (pi) {…}` (sync or `async`; pi awaits async
  factories before startup). Tool string params: use `StringEnum([...] as const)`
  from `@earendil-works/pi-ai`, **not** `Type.Union(Type.Literal...)` (Google API
  compatibility). Persist tool state in result `details` so forking works.
- Test fast with `pi -e ./ext.ts` or `pi --skill ./skill-dir`; iterate with
  `/reload`. Don't bundle pi's own packages — list them in `peerDependencies`.
- This is reference scope only: it tells you *how* to build on pi. The actual
  AIDD + PageSpace + PurePoint product design (container runtime, PageSpace tools,
  orchestration engine) is built on top of this, not specified here.
