# Capability Map — pi.dev harness goals → pi extension points

This maps the intended harness capabilities to the **exact extension point** and the
**real example file(s)** in `~/production/pi/packages/coding-agent/examples/` that
demonstrate the pattern, so a build starts from working code, not guesses.

> Scope note: these are *reference pointers*, not the product design. The molded
> harness combines **AIDD** (methodology), **PageSpace** (the product it manages),
> and **PurePoint** (orchestration concepts). How those compose is a later design
> step — this file only says "to do X on pi, use Y, see Z."

## Run inside containers / sandboxing / safety

| Need | pi mechanism | Examples |
|------|--------------|----------|
| OS-level sandbox per project | extension wrapping execution | `examples/extensions/sandbox/` (uses `@anthropic-ai/sandbox-runtime`, per-project config) |
| Confirm/deny dangerous bash | `tool_call` → `{ block, reason }` | `permission-gate.ts`, `confirm-destructive.ts`, `timed-confirm.ts` |
| Block writes to secret/protected paths | `tool_call` on `write`/`edit` | `protected-paths.ts` |
| Refuse session changes with dirty git | `session_before_*` → `{ cancel }` | `dirty-repo-guard.ts` |
| Run all tools on a remote/container host | pluggable tool operations | `ssh.ts` (delegates tools over SSH), `interactive-shell.ts`, `bash-spawn-hook.ts` |

pi itself has no permission popups by design — you build the gate inline to match
your container/security model.

## Orchestration / sub-agents / plan mode (PurePoint concepts)

| Need | pi mechanism | Examples |
|------|--------------|----------|
| Delegate to sub-agents with isolated context | extension that spawns child sessions (SDK in-process) **or** `pi --mode rpc` subprocesses | `examples/extensions/subagent/` (full: `agents/`, `prompts/`, `index.ts`) |
| Plan-before-act, read-only exploration, step tracking | command + `tool_call` gating | `plan-mode/` (`/plan`, step tracking, read-only) |
| Hand off context to a fresh focused session | `ExtensionCommandContext.newSession/fork` | `handoff.ts` (`/handoff <goal>`) |
| Point-guard ↔ worker messaging | `pi.events` EventBus; `sendUserMessage` | `event-bus.ts`, `send-user-message.ts` |
| Long-horizon completion (spawn next agent as context fills) | `getContextUsage()` + `compact()`/spawn | `trigger-compact.ts`, `custom-compaction.ts` |
| Adversarial accountability / quality gates | `turn_end`/`agent_end` hooks running checks, `tool_call` gates | compose `permission-gate.ts` + custom check tools |

Worktree-per-agent + spawn/status/logs (the PurePoint model) maps cleanly to
**out-of-process** `pi --mode rpc` instances, one per git worktree/container, driven
over JSONL (see `references/sdk-and-rpc.md`).

## Drive full-scale development loops

| Need | pi mechanism | Examples |
|------|--------------|----------|
| Checkpoint/restore code each turn | `turn_start`/`session` hooks + git | `git-checkpoint.ts` (stash per turn), `auto-commit-on-exit.ts` |
| React to external file/CI triggers | watcher + `sendMessage`/`input` | `file-trigger.ts` (injects file contents), `github-issue-autocomplete.ts` |
| Structured final output (machine-consumable) | tool returning `terminate: true` | `structured-output.ts` |
| Stateful task/todo tracking | tool + `/command` + `details` persistence | `todo.ts` |
| Register tools/resources at runtime | `session_start` / `resources_discover` | `dynamic-tools.ts`, `dynamic-resources/` |
| Custom compaction to survive long loops | `session_before_compact` → `{ compaction }` | `custom-compaction.ts` |

AIDD's discover→task→execute→review→commit flow ports as **skills + prompt
templates** (the methodology text) plus **extension tools/gates** (the enforcement:
TDD gates, churn, review hooks). The existing `~/.agents/skills/aidd-*` skills are
already readable by pi — reuse them directly; build extensions only where
enforcement/automation is needed.

## Manage PageSpace

| Need | pi mechanism | Examples / notes |
|------|--------------|------------------|
| Expose PageSpace operations as agent tools | `pi.registerTool` per operation (or one tool with `StringEnum` action param) | `hello.ts`, `dynamic-tools.ts`, `tools.ts` |
| Bridge PageSpace MCP / 33+ agent tools | extension acting as an MCP client (pi has **no built-in MCP** by design) | build a client extension; see `docs` "Why no MCP"; or wrap PageSpace's CLI as bash-callable tools documented by a Skill |
| Auth / custom backend provider | `pi.registerProvider` (incl. `oauth`) | `custom-provider-anthropic/`, `custom-provider-gitlab-duo/` |
| Autocomplete PageSpace entities (pages, docs) | `ctx.ui.addAutocompleteProvider` | `github-issue-autocomplete.ts` (same pattern, swap source) |

PageSpace repos for reference: `~/production/PageSpace` (monorepo, bun),
`~/production/pagespace-mcp` (its MCP server), `~/production/pagespace-cli` (empty —
candidate home for a PageSpace-specific pi package or CLI). The "no MCP by default"
stance means PageSpace integration is either (a) a custom MCP-client extension, or
(b) PageSpace CLI commands the model calls via `bash`, documented by a Skill —
prefer (b) where a clean CLI exists (it is pi's recommended pattern).

## Build order suggestion (reference, not prescription)

1. Reuse existing `~/.agents/skills/aidd-*` skills as-is in pi (zero code).
2. Add gate/safety extensions for container execution (`sandbox/`, `permission-gate`).
3. Add PageSpace tools (registerTool or CLI+Skill).
4. Add orchestration (subagent in-process first; rpc subprocess + worktrees for scale).
5. Bundle everything into one pi package; install `-l` and iterate with `/reload`.
