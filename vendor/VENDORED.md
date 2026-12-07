# Vendored skills

Third-party skills, pinned and vetted, installed to every agent CLI by
`install.sh` (see the README). This repo is public: vendor only what the
licence lets us redistribute. Re-vet before pulling an update; never
blind-update. Record every local edit below.

| Skills | Source | Pin | License | Vetting |
|---|---|---|---|---|
| `mk-*` (24) | github.com/coreyhaines31/marketingskills, `skills/` subset (`tools/` excluded) | 7868cb9251fad80a73d26e488a5ad5f6c4a9f335 | MIT | md + evals.json (+1 CSV) only, no allowed-tools, no `!` exec, no hooks/MCP; grep hits reviewed benign (2026-08-15) |
| `ogilvy` | github.com/boraoztunc/skills | 645553ca7622570479e330cc089c65fcf34e0ba8 | MIT | single SKILL.md, clean (2026-08-15) |
| `brand-guidelines`, `internal-comms` | github.com/anthropics/skills | f6656c1256d5a8adfa37db9110046ef20bac644c | Apache-2.0 (LICENSE.txt in each dir) | md only; blobs match the pin (2026-12-06) |
| `doc-coauthoring` | github.com/anthropics/skills | f6656c1256d5a8adfa37db9110046ef20bac644c | Apache-2.0 per the upstream README (no LICENSE file in the dir) | single SKILL.md; blob matches the pin (2026-12-06) |
| `rust-skills` | github.com/leonardomso/rust-skills | installed copy, 2026 (pin unknown) | MIT (LICENSE) | md rules only; README `curl -o` lines are docs, never run |
| `find-skills` | github.com/vercel-labs/skills, `skills/find-skills` | folder hash c2f31172b6f256272305a5e6e7228b258446899f (2026-03-11) | MIT (upstream repo) | single SKILL.md |

Not vendored: Anthropic's `docx`, `pdf`, `pptx` and `xlsx` are source-available
under a proprietary licence that forbids redistribution. Claude Code ships them
built in (`anthropic-skills:*`).

Also not vendored: `evidence-based-design` and `rust-coding-skill`, local
installs with no known source or licence. They stay local until a source is
found (or they move to `skills/` if they are our own).

## Local edits

- `mk-*`, `ogilvy`: frontmatter `name:` set to the directory name (upstream
  uses the bare name, e.g. `ai-seo`, `ogilvy-copywriting`), so CLIs that
  require name = directory load them.
- `find-skills`: dropped `-y` from the suggested `npx skills add` and told the
  agent to ask first, matching the re-vet rule above.
