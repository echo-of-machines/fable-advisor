# model-routing

A Claude Code skill holding one delegation doctrine: **plan big, execute small, route by task
shape.** Which work you keep, which you hand off, to which tier, and how to brief it.

→ **[`model-routing/`](model-routing/)** — the skill. Drop the folder into `~/.claude/skills/`.

## The idea

Most delegation advice hard-codes model names into its rules, so every model launch invalidates
the prose. This skill inverts that: **the rules are written in role words and every model
identity lives in one table.**

The roles are seats, one per kind of work:

| Seat | Gets |
|---|---|
| **plan & judge** | you — the main session |
| **executor** | execution-shaped work: implementation, coding, programmatic operation |
| **volume** | decomposable mechanical sweeps, run in parallel |
| **consult** | escalation *for the task shapes that tier is genuinely better at* — often empty |

Seats are filled by **task-shape fit, not rank.** Once one model is the better planner while
another is the better implementer, a single "which is stronger" ladder stops describing
reality — so the table asks what shape a leg is before asking who is strongest.

A model launch should be a one-row table edit, not a rewrite.

## What's in it

- **Step 0** — a deterministic probe (`scripts/current-model.sh`) that derives the live main
  model from the session transcript rather than trusting what the model *remembers* being.
  Mid-session `/model` switches and automatic usage-limit fallbacks both silently invalidate
  remembered identity; the obvious probe (read the last assistant message's model tag) is
  stale on the first tool call of a turn, which is exactly when it runs. The script works
  around that and is hardened against tool output that merely quotes model ids.
- **A five-step routing order**, first match wins — including the rule that **execution never
  stays with the planner**: an execution leg that isn't transferable yet is spec debt you pay
  down, not work you keep.
- **Eleven delegation rules** — the transferability test, brief rigor and verification
  standards, batching to the granularity optimum, parallelize-and-join, verifying the premise
  before you fan out, and a security rule for workers handling untrusted input.
- **Grounding** — Anthropic's `CMA_plan_big_execute_small` cookbook economics, quoted together
  with the BrowseComp accuracy tradeoff so the cost win never appears without its quality cost.

## History

This repository began as `fable-advisor`, a skill for consulting a stronger model at decision
points, and briefly held a two-skill pair (`fable-advisor` + `fable-coordinator`) split by
which model was running the session. Both were folded into `model-routing` once it became clear
the model-specific framing — not the doctrine — was what kept breaking. The repository name is
retained for URL stability. Full history is in the commit log and in `model-routing/SKILL.md`'s
closing note.
