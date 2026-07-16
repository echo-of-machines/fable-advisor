# fable-coordinator — install & setup (Fable-main half of the model-role pair)

This is the **Fable-main** half of a matched pair with **`fable-advisor`** (Opus-main). Same
subject — Fable 5's configured role in a session — split by the session's MAIN model so each
session loads only the half that applies.

- **`fable-coordinator`** (this folder) — **Fable-main.** Fable *is* the coordinator: plan big,
  execute small. Keep only non-transferable in-session judgment; route frontier-grade legs to the
  Codex delegate; fan mechanical legs out to `model:"sonnet"` workers in parallel. Never spawn a
  Fable subagent — nothing stronger exists above you.
- **`fable-advisor`** (sibling folder) — **Opus-main.** Opus orchestrates, Sonnet does workers,
  a Fable subagent advises at decision points.

Each skill's `description` self-gates on the main model, so the session picks the right one on its
own — and because a mid-session `/model` switch (or an automatic usage-limit fallback) can leave
the session with a stale self-image, the SKILL.md opens with a deterministic **step-0 probe** that
redirects to `fable-advisor` if this half loads on an Opus session. On Sonnet-/Haiku-main sessions
neither applies. The probe is the shared script **`../fable-advisor/scripts/current-model.sh`**
(the pair is always co-installed); its full rationale — why a naive `tail -1` on assistant model
tags is stale exactly at step 0, and how the script fixes it — lives in that sibling's README.

**Install and the automatic-firing setup are shared with the sibling** — see the full instructions
in `../fable-advisor/README.md`. In short: both folders live in `~/claude-skills/` (symlinked from
`~/.claude/skills`), and the standing auto-fire rules are the canonical CLAUDE.md sections
("Fable Advisor / Coordinator …" and "Agent Tool — Default Subagent Model"), never duplicated here.
