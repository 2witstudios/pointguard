# SDK & RPC Reference

Grounded in `docs/sdk.md`, `docs/rpc.md`, `docs/json.md`, and `examples/sdk/`.
The SDK ships in the main package (`@earendil-works/pi-coding-agent`) — no separate
install.

## When to use which

- **SDK** (same Node process, typed): custom UI, pipelines with agent reasoning,
  tools that spawn sub-agents, programmatic tests, direct agent-state access.
- **RPC mode** (`pi --mode rpc`, subprocess): integrate from another language,
  process isolation, language-agnostic clients.
- **JSON mode** (`pi --mode json`): emit all events as JSON lines (read-only stream;
  see `docs/json.md`).
- **Print mode** (`pi -p`): single-shot; also merges piped stdin into the prompt
  (`cat README.md | pi -p "summarize"`).

## SDK quick start

```typescript
import { AuthStorage, createAgentSession, ModelRegistry, SessionManager }
  from "@earendil-works/pi-coding-agent";

const authStorage = AuthStorage.create();
const modelRegistry = ModelRegistry.create(authStorage);
const { session } = await createAgentSession({
  sessionManager: SessionManager.inMemory(),
  authStorage, modelRegistry,
});
session.subscribe((e) => {
  if (e.type === "message_update" && e.assistantMessageEvent.type === "text_delta")
    process.stdout.write(e.assistantMessageEvent.delta);
});
await session.prompt("What files are in the current directory?");
```

### createAgentSession(options)
Single `AgentSession`. Key options: `model`, `thinkingLevel`
(`off|minimal|low|medium|high|xhigh`), `scopedModels`, `tools` (built-ins:
`read bash edit write grep find ls`; default `read bash edit write`), `noTools`
(`"all"|"builtin"`), `excludeTools`, `customTools` (use `defineTool`), `cwd`,
`agentDir`, `authStorage`, `modelRegistry`, `sessionManager`, `settingsManager`,
`resourceLoader`. Returns `{ session, extensionsResult, modelFallbackMessage? }`.

### AgentSession
`prompt(text, opts?)`, `steer(text)`, `followUp(text)`,
`subscribe(listener) => unsubscribe`, `setModel`, `setThinkingLevel`,
`cycleModel`/`cycleThinkingLevel`, `navigateTree`, `compact`/`abortCompaction`,
`abort`, `dispose`. State: `agent`, `model`, `messages`, `isStreaming`,
`sessionFile`, `sessionId`. During streaming, `prompt()` requires
`{ streamingBehavior: "steer" | "followUp" }` or it throws.

### createAgentSessionRuntime() / AgentSessionRuntime
Use when you must **replace the active session** (new/switch/fork/clone/import) and
rebuild cwd-bound state — the layer the built-in interactive/print/RPC modes use.
After replacement: `runtime.session` changes, **re-subscribe** events, and re-call
`runtime.session.bindExtensions(...)` if using extensions. Pattern uses
`createAgentSessionServices` + `createAgentSessionFromServices` in the factory.

### Resource loading / customization
`DefaultResourceLoader` discovers extensions/skills/prompts/themes/context files.
Override hooks: `systemPromptOverride`, `additionalExtensionPaths`,
`extensionFactories` (inline extensions), `skillsOverride`, `promptsOverride`,
`agentsFilesOverride`, shared `eventBus` (`createEventBus()`). Call `await
loader.reload()` then pass as `resourceLoader`.

### SettingsManager / SessionManager
`SettingsManager.create(cwd?, agentDir?)` (file-backed, global+project merge) /
`.inMemory(settings?)`; `applyOverrides`, `await flush()`, `drainErrors()`.
`SessionManager.create(cwd)` / `.inMemory()` / `.continueRecent(cwd)` /
`.open(path)`; tree API: `getEntries/getTree/getPath/getLeafEntry/getEntry/
getChildren`, `branch/branchWithSummary/createBranchedSession`, label ops.

### Run-mode utilities (build a custom front-end)
`InteractiveMode`, `runPrintMode(runtime, {...})`, `runRpcMode(runtime)` — each takes
an `AgentSessionRuntime`.

### Notable exports
`createAgentSession`, `createAgentSessionRuntime`, `AgentSessionRuntime`,
`AuthStorage`, `ModelRegistry`, `DefaultResourceLoader`, `createEventBus`,
`defineTool`, `SessionManager`, `SettingsManager`,
`createCodingTools`/`createReadOnlyTools`/`createReadTool`/`createBashTool`/…,
types `ExtensionAPI`/`ExtensionFactory`/`ToolDefinition`/`Skill`/`PromptTemplate`/`Tool`.

## RPC mode

```bash
pi --mode rpc --no-session
```

**Framing: strict LF-delimited JSONL.** Clients MUST split records on `\n` only —
do NOT use generic line readers (Node `readline`, etc.) that also split on Unicode
separators inside JSON payloads. Full request/response/event protocol (methods,
extension-UI bridging) is in `~/production/pi/packages/coding-agent/docs/rpc.md`;
pair with `examples/extensions/rpc-demo.ts` and `examples/rpc-extension-ui.ts`. For
a real-world SDK integration, see `openclaw/openclaw`.

## Relevance to the pi.dev harness

PurePoint-style orchestration (spawn/monitor sub-agents, parallel worktrees) can be
built **in-process** by spawning child `AgentSession`s from a tool (see
`examples/extensions/subagent/`), or **out-of-process** by launching `pi --mode rpc`
subprocesses and driving them over JSONL (process isolation per agent, the natural
fit for container/worktree-per-agent execution).
