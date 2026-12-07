# Universal agent instructions

These apply to every agent in every repository. `install.sh` links this file to
`~/.claude/AGENTS.md`, `~/.config/opencode/AGENTS.md` and `~/.codex/AGENTS.md`.
A repository's own AGENTS.md adds to these.

## Reviews never run tests

When reviewing code (/review, /code-review, /aidd-review, /review-rust, a
spawned reviewer, a delta review), do not run tests, builds, type checks,
linters or benchmarks. The implementer runs them before handoff and CI runs
them on every push, so a reviewer re-running them only burns compute. Read
check status from CI instead (`gh pr checks <n>`, the PR's checks at the head
SHA) and review by reading the code. This overrides any review skill or
command that says otherwise.
