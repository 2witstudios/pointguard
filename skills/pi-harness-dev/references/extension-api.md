# Extension API Reference

Grounded in `~/production/pi/packages/coding-agent/src/core/extensions/types.ts`
(the authoritative `ExtensionAPI`) and `docs/extensions.md`. Examples live in
`examples/extensions/`.

## Factory

```typescript
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";

export default function (pi: ExtensionAPI) { /* register here */ }
// or: export default async function (pi: ExtensionAPI) { await init(); ... }
```

`ExtensionFactory = (pi: ExtensionAPI) => void | Promise<void>`. pi **awaits async
factories before startup continues** — use this for one-time init (e.g. fetch a
remote model list before `pi.registerProvider`).

Auto-discovered locations support `/reload` hot-reload: `~/.pi/agent/extensions/`,
`.pi/extensions/`. Use `pi -e ./path.ts` only for quick tests.

## registerTool

```typescript
pi.registerTool({
  name: "greet",                 // LLM-facing tool name
  label: "Greet",                // UI label
  description: "Greet someone",  // LLM description
  parameters: Type.Object({ name: Type.String({ description: "Name" }) }),
  // promptSnippet?  one-line entry in the system-prompt "Available tools" list
  // promptGuidelines?  string[] appended to system-prompt Guidelines when active
  // executionMode?  "sequential" | "parallel"
  // renderShell?  "default" | "self"   renderCall?/renderResult?  custom TUI
  async execute(toolCallId, params, signal, onUpdate, ctx) {
    return { content: [{ type: "text", text: `Hello, ${params.name}!` }], details: {} };
  },
});
```

**Canonical `execute` signature** (from `types.ts`, `ToolDefinition.execute`):
`execute(toolCallId, params, signal, onUpdate, ctx)` → `Promise<AgentToolResult>`.

> ⚠️ Doc inconsistency: `examples/extensions/README.md` shows
> `execute(toolCallId, params, onUpdate, ctx, signal)` — **wrong order**. Trust
> `types.ts`: `signal` is 3rd, `onUpdate` 4th, `ctx` (`ExtensionContext`) 5th.

- String params: use `StringEnum([...] as const)` from `@earendil-works/pi-ai`,
  not `Type.Union(Type.Literal...)` (Google API compatibility).
- Persist state in `details` (it's saved in the session and survives fork); rebuild
  state on `session_start`. See `examples/extensions/todo.ts`,
  `dynamic-tools.ts`, `structured-output.ts` (returns `terminate: true`).
- Use `defineTool({...})` for standalone (non-inline) tool definitions so param
  types are inferred; inline `pi.registerTool({...})` already infers.

## Other registrations

```typescript
pi.registerCommand("hello", {              // → /hello
  description: "Say hello",
  getArgumentCompletions?: (prefix) => AutocompleteItem[] | null | Promise<...>,
  handler: async (args, ctx /* ExtensionCommandContext */) => { ctx.ui.notify("Hi"); },
});

pi.registerShortcut(keyId, { description?, handler: (ctx) => void | Promise<void> });
pi.registerFlag("preset", { type: "string" | "boolean", default?, description? });
pi.getFlag("preset");                       // boolean | string | undefined
pi.registerMessageRenderer<T>(customType, (message, options, theme) => Component | undefined);
```

Command handlers get `ExtensionCommandContext` (superset of `ExtensionContext`) with
session-control methods: `waitForIdle()`, `newSession()`, `fork(entryId, …)`,
`navigateTree(targetId, …)`, `switchSession(path, …)`, `reload()`. These power
plan-mode / handoff / sub-agent patterns.

## Events: `pi.on(event, handler)`

`handler = (event, ctx: ExtensionContext) => R | void | Promise<R | void>`. Returning
a result object influences behavior (per event). Full list from `types.ts`:

**Resource:** `resources_discover` → `{ skillPaths?, promptPaths?, themePaths? }`
(provide extra resources dynamically; see `dynamic-resources/`).

**Session:** `session_start` (`reason: startup|reload|new|resume|fork`),
`session_before_switch`/`session_before_fork`/`session_before_compact`/
`session_before_tree` (all cancelable via `{ cancel: true }`; compact/tree can also
inject a custom summary), `session_compact`, `session_tree`, `session_shutdown`.

**Agent:** `context` (return `{ messages }` to rewrite history before the LLM call),
`before_provider_request` (replace raw payload), `after_provider_response`,
`before_agent_start` (return `{ systemPrompt }` to replace for the turn, or a
`message`), `agent_start`, `agent_end`, `turn_start`, `turn_end`, `message_start`,
`message_update` (token deltas), `message_end` (return `{ message }` to replace).

**Tool:** `tool_call` → return `{ block: true, reason }` to block; **mutate
`event.input` in place** to patch args (no re-validation). `tool_result` → return
`{ content?, details?, isError? }` to modify. Narrow built-in tools with
`isToolCallEventType("bash", event)`; custom tools need explicit type params.
`tool_execution_start|update|end` are observational.

**Model / input / bash:** `model_select`, `thinking_level_select`,
`user_bash` (return `{ operations }` or `{ result }` to handle `!`/`!!` yourself),
`input` → `{ action: "continue" | "transform", text, images } | { action: "handled" }`.

## ExtensionContext (`ctx`)

`ctx.ui` (see below), `ctx.mode` (`"tui"|"rpc"|"json"|"print"`), `ctx.hasUI`,
`ctx.cwd`, `ctx.sessionManager` (read-only), `ctx.modelRegistry`, `ctx.model`,
`ctx.signal`, `ctx.isIdle()`, `ctx.abort()`, `ctx.hasPendingMessages()`,
`ctx.shutdown()`, `ctx.getContextUsage()`, `ctx.compact(options?)`,
`ctx.getSystemPrompt()`.

`ctx.ui`: `select(title, options, opts?)`, `confirm(title, message, opts?)`,
`input(title, placeholder?, opts?)`, `notify(message, "info"|"warning"|"error")`,
`editor(title, prefill?)`, `custom<T>(factory, opts?)` (full TUI component with
keyboard focus / overlays), `setStatus`, `setWidget` (`aboveEditor|belowEditor`),
`setFooter`, `setHeader`, `setTitle`, `setWorkingMessage/Indicator/Visible`,
`setEditorText`/`getEditorText`/`pasteToEditor`, `setEditorComponent` (custom
editor — extend `CustomEditor`), `addAutocompleteProvider`, theme getters/setters,
`setToolsExpanded`. Dialog opts: `{ signal?, timeout? }` (auto-dismiss w/ countdown;
see `timed-confirm.ts`). Guard TUI-only UI with `ctx.mode === "tui"` / `ctx.hasUI`.

## Top-level `pi.*` actions (beyond registration)

`pi.sendMessage(msg, opts?)`, `pi.sendUserMessage(content, { deliverAs })`,
`pi.appendEntry(customType, data?)` (persist non-LLM state),
`pi.setSessionName`/`getSessionName`, `pi.setLabel(entryId, label)`,
`pi.exec(command, args, opts?)`, `pi.getActiveTools()`/`getAllTools()`/
`setActiveTools()`, `pi.getCommands()`, `pi.setModel(model)`,
`pi.getThinkingLevel()`/`setThinkingLevel()`,
`pi.registerProvider(name, config)`/`unregisterProvider(name)`,
`pi.events` (shared `EventBus` for inter-extension comms; see `event-bus.ts`).

`registerProvider` takes effect immediately after load (no `/reload` needed); config
supports `baseUrl`, `apiKey` (`$ENV`/`${ENV}`/`!command`), `api`, `models[]`,
`streamSimple`, `headers`, `oauth` (`login`/`refreshToken`/`getApiKey`). See
`custom-provider-anthropic/`, `custom-provider-gitlab-duo/`, `docs/custom-provider.md`.

## Example index (by capability)

Safety/gates: `permission-gate.ts`, `protected-paths.ts`, `confirm-destructive.ts`,
`dirty-repo-guard.ts`, `sandbox/`. Tools: `hello.ts`, `todo.ts`, `dynamic-tools.ts`,
`structured-output.ts`, `tool-override.ts`, `ssh.ts`, `subagent/`. UI/commands:
`plan-mode/`, `handoff.ts`, `preset.ts`, `status-line.ts`, `question(naire).ts`,
`custom-footer/header.ts`, `modal-editor.ts`. Git/loops: `git-checkpoint.ts`,
`auto-commit-on-exit.ts`, `file-trigger.ts`, `trigger-compact.ts`,
`custom-compaction.ts`. Comms: `event-bus.ts`, `send-user-message.ts`,
`message-renderer.ts`, `interactive-shell.ts`, `inline-bash.ts`.
