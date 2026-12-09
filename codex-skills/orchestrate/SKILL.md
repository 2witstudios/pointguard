---
name: orchestrate
description: Run the slice process as point guard — mission-only briefs, contracts decided before spawn, lanes looping on goals against one integration branch, and one batch gate per batch into main.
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
   **Loop or decide.** Work with a machine-checkable finish line becomes a goal
   that a lane loops on. Work without one (wire shapes, IDs, names, protocol
   numbers, file ownership, product behaviour) is decided by you before spawn and
   written into the plan's Contracts section, numbered and versioned (C1, C2, …).
   Messages carry pointers to contracts, never their text. When slices run in
   parallel, make them lanes split by file ownership. Each lane loops through its
   goals with the repository's Goal loop prompt and commits directly to one
   integration branch, with no child PRs and no child reviews.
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
5. **Merge.** Review and full CI happen once per batch: the integration
   branch's standing draft PR to main runs Linux and Windows CI only. At the
   batch gate it is marked ready, runs full CI once, and gets one review round
   through the repository's Batch gate loop prompt. A flaky test is rerun once,
   then quarantined with an issue leaf; it never blocks a batch. The flow sweep
   merges a PR when its builder has emitted its loop's completion promise and the
   required checks are green at the exact head, a few per cycle (Daisy: at most
   two). Reviewers never run checks; CI does. Merge into
   main only through the repository's merge gate (Daisy: `bun merge:pr`);
   without one, request auto-merge under the live review-record ruleset or
   report the PR ready for the owner to merge. While main is red, merge only
   the PR that fixes it or reverts what broke it (Daisy: `bun merge:pr
   --fixes-main-run <run-id>`). Only main receives merged PRs, except slices of
   a feature with a parent branch, which that feature's point guard merges into
   the parent one at a time under [receiving branch
   authority](../../skills/triage/SKILL.md#receiving-branch-authority).
6. **Retire.** When a slice merges, its builder posts `SLICE DONE` or its next
   plan; kill finished sessions and their reviewers.

Production identity, secrets, production deploys and production data stay with
the owner. Never kill or clean another session's work without handing it over
first. Context exhaustion means recording progress and continuing, not
abandoning the outcome.
