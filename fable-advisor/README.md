# fable-advisor + fable-coordinator — install & setup (the model-role pair)

`fable-advisor` and `fable-coordinator` are a **matched pair** covering one subject — Fable 5's
configured role in a session — split by the session's **MAIN model** so each session loads only
the half that applies:

- **`fable-advisor`** (this folder) — **Opus-main.** Opus orchestrates, Sonnet does the volume
  workers, and a **Fable subagent advises** at genuine decision points. Approximates the Claude
  API "advisor tool" (which is API-only and not available inside Claude Code).
- **`fable-coordinator`** (sibling folder) — **Fable-main.** Fable *is* the coordinator:
  plan big, execute small — keep only non-transferable in-session judgment, route
  frontier-grade legs to the Codex delegate, and fan mechanical legs out to `model:"sonnet"`
  workers.

Each skill's `description` self-gates on the main model, so the session picks the right one on
its own — and because a mid-session `/model` switch (or an automatic usage-limit fallback) can
leave the session with a stale self-image, each SKILL.md opens with a deterministic **step-0
probe** that redirects to the sibling if the wrong half loads. On Sonnet-/Haiku-main sessions
neither applies. The probe logic is single-sourced in **`scripts/current-model.sh`** (this
folder); both SKILL.mds call it and CLAUDE.md describes it, so there is exactly one copy of the
logic to maintain.

## Step-0 model probe (`scripts/current-model.sh`)

Both skills must know the session's **current** main model, and the model can't reliably report
its own identity after a `/model` switch — the conversation history keeps it anchored to what it
was earlier. So the probe *derives* the answer from the session transcript
(`~/.claude/projects/*/$CLAUDE_CODE_SESSION_ID.jsonl`) and prints one token: `opus`, `fable`,
`sonnet`, `haiku`, or `unknown`.

The naive approach — `tail -1` of assistant messages' `.message.model` — is **wrong**: the
current turn's assistant message isn't flushed to the transcript until after its tool round-trip,
and step 0 is always the *first* tool call of a turn, so the naive read returns the previous
turn's model. Right after a switch that's the stale, pre-switch model — the exact failure the
probe exists to prevent. (An inline-jq version with this bug shipped briefly on 2026-07-16 and
was replaced the same day.)

Instead the script takes the **last, in file order,** of three transcript signals, so the
freshest always wins:

1. a `/model` switch **confirmation** (`<local-command-stdout>Set model to X</local-command-stdout>`) —
   written immediately as a user record, so it's present on the first tool call after a switch;
2. the `/model` **request** (`<command-args>X</command-args>`) — the confirmation in 1 follows and overrides it;
3. a non-sidechain assistant message's `.message.model` — the freshest *completed* turn, which
   correctly overrides an older `/model` record when the model changed with no command (automatic
   Opus→Sonnet usage fallback).

It is hardened against false matches: genuine `/model`/stdout records have **string** content
that starts with the tag, whereas tool-results that merely quote those strings (including this
probe's own test output) always have **array** content — the script reads only string content and
anchors at the start. `<synthetic>` assistant tags are filtered. Any missing/unreadable input
prints `unknown`, which callers treat as "skip". Adversarial tests (poison, auto-fallback,
synthetic, prose-quoting, sidechain isolation, variant `[1m]` suffix) all pass.

**Residual gap (accepted, fail-soft):** resuming a session under a different model can leave the
probe one turn stale until the first assistant flush; it self-corrects and errs toward `unknown`
(skip), never toward a wrong consult. **Upgrade path if that ever matters:** a Claude Code
*statusline* command receives the live `model.id` on stdin every render and could tee
`session_id → model` to a file with zero flush lag — not wired up, since it couples correctness to
user statusline config.

> Split from a former single two-mode `fable-advisor` skill on 2026-07-15. History and rationale:
> `HANDOFF-optimization-2026-07-14.md` in this folder.

## On-demand vs. automatic firing

- **On-demand:** invoke `/fable-advisor` or `/fable-coordinator` directly.
- **Automatic at decision points:** a skill can't self-trigger on always-on meta-behavior, so the
  standing rules (consult at decision points / apply the routing order / always spawn workers on
  Sonnet) live in **`~/.claude/CLAUDE.md`** — the canonical sections are **"Fable Advisor /
  Coordinator — two skills, one per MAIN model"** and **"Agent Tool — Default Subagent Model."**
  That CLAUDE.md text is the **single source of truth** for the auto-fire behavior. Do **not**
  paste a second copy of the rule here or elsewhere — every past desync between the skill, the
  mirror, and a doc copy was a bug source. Installing a skill folder alone gives on-demand use;
  automatic firing travels only if those CLAUDE.md sections are present.

## Install

- **Claude Code / Desktop Code mode (filesystem):** both folders live in the git-tracked skills
  dir `~/claude-skills/`, which `~/.claude/skills` (and any other agent skills dirs you symlink) point to; Claude Code
  discovers them at session start. The standalone `claude` CLI and Desktop "Code mode" both read
  through that symlink, so edits here propagate to them with no extra step.
- **Codex CLI (optional):** Codex reads a user-global `~/.agents/skills/` path. Keep it a symlink
  to `~/claude-skills/` (the same pattern as `~/.claude/skills`) so both skills stay in sync there
  too — a plain copy goes stale (that is exactly what happened before 2026-07-15).
- **From a `.skill` package:** import the folder through Claude Desktop's Skills feature (opening
  the file surfaces a "Save skill" card).

## Requirements

- **Opus-main only** for `fable-advisor` (Fable advising Fable is waste); **Fable-main only** for
  `fable-coordinator`.
- **Fable access** on your plan, plus the **Anthropic API** — the Fable tier is not available via
  Bedrock, Vertex, or Foundry.
- For `fable-coordinator`'s Codex delegate: the `codex@openai-codex` plugin + an authenticated
  codex CLI (see that skill's "Codex delegate" section for verified versions).
