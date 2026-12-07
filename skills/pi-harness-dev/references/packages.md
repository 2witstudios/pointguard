# Pi Packages Reference

Grounded in `docs/packages.md`. A Pi Package bundles extensions, skills, prompt
templates, and themes for sharing via npm or git.

## Manifest

Add a `pi` key to `package.json` (and the `pi-package` keyword for the gallery at
https://pi.dev/packages):

```json
{
  "name": "my-pi-package",
  "keywords": ["pi-package"],
  "pi": {
    "extensions": ["./extensions"],
    "skills": ["./skills"],
    "prompts": ["./prompts"],
    "themes": ["./themes"]
  }
}
```

- Paths are relative to package root; arrays support globs and `!exclusions`.
- Optional gallery preview: `pi.video` (MP4, autoplays on hover) / `pi.image`
  (PNG/JPEG/GIF/WebP). Video wins if both set.
- **Without a `pi` manifest**, pi auto-discovers conventional dirs: `extensions/`
  (`.ts`/`.js`), `skills/` (recursive `SKILL.md` + top-level `.md`), `prompts/`
  (`.md`), `themes/` (`.json`).

## Dependencies (get this right)

- Runtime third-party deps → `dependencies` (pi runs `npm install` on install).
- **pi's own packages are bundled by the host** — if you import any of these, put
  them in `peerDependencies` with `"*"` and **do not bundle**:
  `@earendil-works/pi-ai`, `@earendil-works/pi-agent-core`,
  `@earendil-works/pi-coding-agent`, `@earendil-works/pi-tui`, `typebox`.
- Another pi package you depend on must be bundled: add to both `dependencies` and
  `bundledDependencies`, then reference its resources via `node_modules/...` paths
  in your `pi` manifest. pi loads packages with separate module roots (no collision).

## Install / manage

```bash
pi install npm:@scope/pkg@1.2.3       # versioned = pinned, skipped by updates
pi install git:github.com/user/repo@v1 # tag/commit pinned
pi install git:git@github.com:user/repo   ssh://git@github.com/user/repo
pi install https://github.com/user/repo   /abs/path   ./rel/path
pi install ... -l                     # project-local (.pi/) instead of user (~/.pi)
pi remove npm:@scope/pkg              # alias: uninstall
pi list                               # installed packages from settings
pi update [ --extensions | --self | npm:@scope/pkg ]
pi config                             # enable/disable individual resources (global+project)
pi -e npm:@scope/pkg                  # try without installing (temp dir, this run only)
```

- Default `install`/`remove` write user settings (`~/.pi/agent/settings.json`);
  `-l` writes project settings (`.pi/settings.json`), which the team shares and pi
  auto-installs on startup.
- Install dirs: npm → `~/.pi/agent/npm/` or `.pi/npm/`; git →
  `~/.pi/agent/git/<host>/<path>` or `.pi/git/...`.
- Git packages: `npm install --omit=dev` by default → runtime deps must be under
  `dependencies`. CI: `GIT_TERMINAL_PROMPT=0`, `GIT_SSH_COMMAND="ssh -o BatchMode=yes"`.
- Node version managers: set `npmCommand` so installs use a stable npm, e.g.
  `"npmCommand": ["mise", "exec", "node@20", "--", "npm"]`.

## Filtering & scope

Object form in settings narrows what a package loads:
```json
{ "packages": [ "npm:simple",
  { "source": "npm:my-package",
    "extensions": ["extensions/*.ts", "!extensions/legacy.ts"],
    "skills": [], "prompts": ["prompts/review.md"], "themes": ["+themes/x.json"] } ] }
```
Omit a key = load all of that type; `[]` = none; `!pattern` excludes; `+path`
force-includes; `-path` force-excludes (exact, relative to package root). Project
entry wins over global for the same package (identity: npm name / git URL w/o ref /
resolved local path).

## Packaging strategy for the pi.dev harness

The molded harness (AIDD + PageSpace + PurePoint workflows) is best shipped as **one
pi package** with `extensions/` (tools + orchestration + gates), `skills/`
(workflows, ported AIDD methodology), and `prompts/` (canned commands). During
development, install it project-local with `pi install -l ./path` (or list the local
path in `.pi/settings.json`) and iterate with `/reload`. Publish to npm/git when stable.
