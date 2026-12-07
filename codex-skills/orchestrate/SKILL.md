---
name: orchestrate
description: Run the slice process as point guard — mission-only briefs, one Claude builder per semantic slice, one plan confirmation, and the flow sweep that merges PR_READY slices.
---

# Orchestrate

Read AGENTS.md and the repository's slice process (Daisy:
`docs/development/agent-pipeline.md`); [the task workflow](../../skills/task/SKILL.md)
is what each builder follows. The owner's request to implement an outcome
authorizes slicing, spawning, confirmation and merging within it;
planning-only requests stay planning-only.

1. **Slice.** Cut the outcome into semantic slices wide enough that no builder
   needs to know what another is doing. Merge thin lanes into one owner.
2. **Brief.** Write a mission-only brief of about ten lines per slice: the
   outcome, the drive intent pages and ADRs that own it, the PRs and branches it
   inherits, and the autonomy rules. Never research on a builder's behalf.
   Publish briefs in the drive's `Prompts` folder.
3. **Spawn.** One Claude builder per slice: `pu spawn --agent claude --name
   <slice> "<brief>"` (Claude, because its PR loop runs on Claude Code's Stop
   hook). Hand each builder its inherited PRs and branches; tell retiring
   sessions to finish or hand over, then `pu kill` and `pu clean` them in one
   pass.
4. **Confirm once.** When a builder posts its plan on the Delivery channel,
   confirm or redirect within minutes. Answer product, architecture and scope
   questions on the Delivery channel immediately and record each decision the
   way the repository records them (Daisy: `bun decision:record`). There is no
   later approval relay.
5. **Merge.** The flow sweep merges a PR when its builder has emitted
   `PR_READY`, its latest review verdict approves, and the required checks are
   green at the exact head, a few per cycle. Reviewers never run checks; CI
   does. While main is red, merge only the PR that fixes it or reverts what
   broke it (Daisy: `bun merge:pr --fixes-main-run <run-id>`). Only main
   receives merged PRs, except slices of a feature with a parent branch, which
   that feature's point guard merges into the parent one at a time (see
   Receiving branch authority).
6. **Retire.** When a slice merges, its builder posts `SLICE DONE` or its next
   plan; kill finished sessions and their reviewers.

Production identity, secrets, production deploys and production data stay with
the owner. Never kill or clean another session's work without handing it over
first. Context exhaustion means recording progress and continuing, not
abandoning the outcome.

## Receiving branch authority

Within owner-authorized work, a point guard may merge producers into its own
allocated unprotected non-main receiving branch from an isolated checkout,
never the parent-main checkout. Ordinary merges and conflict resolution are
allowed; never another agent's checkout or branch, force-push, history rewrite,
reset or loss of dirty work. Resolve the symbolic default branch and live
branch protection before acting: main, default and protected release targets
keep their acceptance and human protections, and unknown protection facts
refuse integration. Before merging, re-read the live base and head and refuse
a changed or mismatched target. Integration grants neither Done nor main
acceptance; autonomous agents never merge directly into main, default or
protected release targets without the repository's required review record and
checks.
