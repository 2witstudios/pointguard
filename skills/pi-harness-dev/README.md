# pi-harness-dev

A development reference skill for building on the **pi.dev** coding-agent harness
(`@earendil-works/pi-coding-agent`).

## What

Accurate, source-grounded reference for pi's five extension points — Skills, Prompt
Templates, Extensions (the `ExtensionAPI`), Themes, and Pi Packages — plus the SDK
and RPC integration surface. Loaded by both **pi** and **Claude Code** (it lives in
the skill dirs pointguard's `install.sh` links it into).

## Why

The goal is to build the pi.dev harness: mold the AIDD methodology, PageSpace, and
PurePoint orchestration concepts into a CLI that runs in containers, manages
PageSpace, and drives full-scale development loops. That work requires building pi
extensions/skills/packages without hallucinating pi's API. This skill is that
foundation — it points every claim back to the cloned source at
`~/production/pi/packages/coding-agent`.

## Usage

- In **pi**: `/skill:pi-harness-dev`, or let the agent load it when working on pi
  extensions/skills/packages.
- In **Claude Code**: invoke when developing for pi.
- Start at `SKILL.md` (decision rule + the five points), then open the relevant
  `references/` file. Always verify against the cloned `src/core/extensions/types.ts`
  and `docs/` — re-ground after `git -C ~/production/pi pull` + `pi update`.

## Layout

```
SKILL.md                       # orientation, decision rule, the five extension points
references/
  extension-api.md             # full ExtensionAPI (registrations, events, ctx/ui)
  skills-and-prompts.md        # authoring pi Skills + Prompt Templates
  packages.md                  # Pi Package manifest, deps, install, filtering
  sdk-and-rpc.md               # createAgentSession, runtime, run modes, RPC/JSON
  capability-map.md            # harness goals → extension point → real example file
```

Grounded at pi `0.74.0`, repo `earendil-works/pi` commit `e56521e3`.
