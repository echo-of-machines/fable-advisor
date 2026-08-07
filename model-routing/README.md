# model-routing — install & setup

One skill holding the delegation doctrine for **any** session: plan big, execute small.
Which work you keep, which you delegate, to which tier, and how to brief it.

The organising idea is that **model identities live in a table, and the rules never name a
model.** The doctrine is written in role words — *plan-and-judge* (you), the *executor*
tier, the *volume* tier, the *consult* tier — and a small tier table maps those roles onto
whatever models exist today, one seat per task shape. A model launch should be a one-row
table edit, not a rewrite.

That constraint is the whole reason this skill exists in this shape. Its predecessors —
`fable-advisor` and `fable-coordinator` — hard-coded model names into the prose, and needed
**four rounds of surgery in twelve days** across 2026-07 as models shipped and shifted. Same
doctrine, wrong packaging.

## What it covers

- **Step 0** — derive the live main model from the session transcript, then read your tier row.
- **The routing order** — trivial inline → planning/judgment with a non-transferable
  live-session dependency stays with you → execution-shaped work ALWAYS goes to the executor
  tier (a non-transferable execution leg is spec debt you pay down, never work you keep) →
  transferable judgment-shaped work to the executor tier → mechanical sweeps fan out to the
  volume tier.
- **The transferability test** — the one-sentence rule that decides "keep it" vs "delegate
  it" for *judgment-shaped* legs, replacing difficulty and familiarity as the criterion;
  execution-shaped legs bypass it (they always delegate — it only measures spec debt).
- **Brief rigor** — briefs stand alone and carry an explicit verification standard; this
  matters *more*, not less, as the worker's tier rises.
- **Grounding** — Anthropic's `CMA_plan_big_execute_small` cookbook economics plus the
  BrowseComp accuracy tradeoff, so the cost win is never quoted without its quality cost.

## Step-0 model probe (`scripts/current-model.sh`)

The skill must know the session's **current** main model, and a model can't reliably report
its own identity after a `/model` switch — the conversation history keeps it anchored to what
it was earlier. So the probe *derives* the answer from the session transcript
(`~/.claude/projects/*/$CLAUDE_CODE_SESSION_ID.jsonl`) and prints one token: `fable`, `opus`,
`sonnet`, `haiku`, or `unknown`.

The naive approach — `tail -1` of assistant messages' `.message.model` — is **wrong**: the
current turn's assistant message isn't flushed to the transcript until after its tool
round-trip, and step 0 is always the *first* tool call of a turn, so the naive read returns
the previous turn's model. Right after a switch that's the stale, pre-switch model — the
exact failure the probe exists to prevent.

Instead the script takes the **last, in file order,** of three transcript signals, so the
freshest always wins:

1. a `/model` switch **confirmation** (`<local-command-stdout>Set model to X</local-command-stdout>`) —
   written immediately as a user record, so it's present on the first tool call after a switch;
2. the `/model` **request** (`<command-args>X</command-args>`) — the confirmation above overrides it;
3. a non-sidechain assistant message's `.message.model` — the freshest *completed* turn, which
   correctly overrides an older `/model` record when the model changed with no command
   (automatic usage-limit fallback).

It is hardened against false matches: genuine `/model` records have **string** content that
starts with the tag, whereas tool results that merely quote those strings (including this
probe's own test output) always have **array** content — the script reads only string content
and anchors at the start. `<synthetic>` assistant tags are filtered. Any missing or
unreadable input prints `unknown`, which callers treat as "skip". Adversarial tests (poison,
auto-fallback, synthetic, prose-quoting, sidechain isolation, variant `[1m]` suffix, missing
transcript) all pass.

**Residual gap (accepted, fail-soft):** resuming a session under a different model can leave
the probe one turn stale until the first assistant flush; it self-corrects and errs toward
`unknown` (skip), never toward a wrong tier. **Upgrade path if that ever matters:** a Claude
Code *statusline* command receives the live `model.id` on stdin every render and could tee
`session_id → model` to a file with zero flush lag — not wired up, since it would couple
correctness to user statusline config.

The probe only works where `CLAUDE_CODE_SESSION_ID` and the transcript exist — i.e. Claude
Code. Under other agent runtimes that share this skills directory it prints `unknown` and the
skill correctly skips, which is the right behaviour there anyway.

## On-demand vs. automatic firing

- **On-demand:** invoke `/model-routing` directly.
- **Automatic at decision points:** a skill can't self-trigger on always-on meta-behavior, so
  the standing rules (apply the routing order / always pass the worker model explicitly) live
  in **`~/.claude/CLAUDE.md`** — the canonical section is **"Model Routing — delegation
  doctrine"**. That CLAUDE.md text is the **single source of truth** for the auto-fire
  behavior. Do **not** paste a second copy of the rule here or elsewhere — every past desync
  between the skill, the mirror, and a doc copy was a bug source. Installing this folder alone
  gives on-demand use; automatic firing travels only if that CLAUDE.md section is present.

## Install

- **Claude Code / Desktop Code mode (filesystem):** this folder lives in the git-tracked
  skills dir `~/claude-skills/`, which `~/.claude/skills` (and any other agent skills dirs you
  symlink) point to; Claude Code discovers it at session start. The standalone `claude` CLI
  and Desktop "Code mode" both read through that symlink, so edits here propagate with no
  extra step.
- **From a `.skill` package:** import the folder through Claude Desktop's Skills feature
  (opening the file surfaces a "Save skill" card).

## Requirements

- `jq` and a Claude Code session transcript, for the step-0 probe. Without them the probe
  prints `unknown` and the skill skips — it fails soft, it doesn't fail loud.
- Access on your plan to whichever tiers the table names. Rows pointing at a tier you can't
  reach should be edited out, not left aspirational. Some tiers are Anthropic-API-only (not
  served via Bedrock, Vertex, or Foundry) — check platform availability for whichever tier
  your table names before relying on a seat there.

## Maintaining the tier table

When a model ships or your access changes, edit **only** the table in `SKILL.md`. The table
holds a **seat per task shape** (plan-and-judge / executor / volume / consult), so the
question per cell is never "which model is strongest?" but "which model is best at *this
shape of work*?" — since 2026-08 the two frontier tiers split exactly that way (one the
better planner, one the better implementer). Check three things while you're there:

1. **Rates** — the table carries per-MTok prices so the doctrine can judge whether a
   delegation actually buys anything. Stale prices make the routing lie.
2. **Each seat's evidence** — record which kind set it: operator experience on the real
   workload outranks benchmarks, and benchmarks outrank marketing position. Scope consult
   cells to the task shapes the evidence actually supports (e.g. "planning calls only").
3. **Tier aliases** — the Agent tool takes tier-name aliases (the same tokens the step-0
   probe prints), not pinned versions, so a seat's real capability can change under you when
   the harness remaps an alias. Re-verify after harness updates.

> History and rationale — the merge, the retired cross-vendor tier, the move to task-shape
> seats, and the probe's development — are summarised in `SKILL.md`'s closing History note
> and recorded in full in this repository's commit messages. (A working `HANDOFF.md` dev log
> also sits alongside this file in the author's local checkout; it carries workload-specific
> notes and isn't part of the distributed skill.)
