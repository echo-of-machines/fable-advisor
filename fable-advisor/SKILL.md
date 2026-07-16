---
name: fable-advisor
description: Model-role doctrine for Opus-main sessions — consult a stronger Fable 5 advisor subagent at genuine decision points. On an Opus-main session, consult this whenever you reach a real decision point: about to commit to a non-obvious approach, choose how to delegate or fan out heavy reading/research/review work, weigh a change of course, are stuck on a recurring problem, or about to declare a substantial task done — even if the user didn't mention models or delegation. Spawns a Fable subagent (focused brief or read-only investigation) and returns weighted advice; Opus orchestrates, Sonnet does the volume workers, Fable advises the hard calls. ONLY for an Opus-main session — Fable advising Fable is waste. Step 0 inside verifies the live main model with a deterministic transcript probe (mid-session /model switches make remembered identity stale): it routes to `fable-coordinator` on Fable-main and skips on Sonnet/Haiku, so when unsure which applies, load this and let step 0 route.
---

# Fable Advisor (Opus-main)

**This skill is the Opus-main path. Step 0 — derive the current main model; never trust
what you remember being.** A mid-session `/model` switch (or an automatic usage-limit
fallback) silently invalidates the identity you formed earlier in the conversation, and the
history keeps pulling you back toward that stale belief — so measure, don't introspect. Run
the bundled probe:

```bash
bash ~/claude-skills/fable-advisor/scripts/current-model.sh
```

It reads the session transcript and prints exactly one token. Branch on it:

- **`opus`** → you're in the right place; continue below.
- **`fable`** → stop; use the `fable-coordinator` skill instead (on Fable-main there is
  nothing stronger to consult — you coordinate workers *down*, you don't escalate *up*).
- **`sonnet` / `haiku` / `unknown`** → neither skill applies; skip rather than guess
  (`unknown` = the probe couldn't read the transcript; it fails soft on purpose).

Re-run the probe every time this skill is invoked — a switch can happen between any two
turns — and always re-check immediately before spawning a `model:"fable"` advisor: that
spawn is the expensive mistake this step exists to prevent.

Why a script and not an inline one-liner: the obvious probe — read the last assistant
message's `.message.model` — is **stale on the first tool call of a turn** (the current
turn's message isn't flushed to the transcript yet), which is exactly when step 0 runs, so
right after a switch it returns the *old* model. The script instead takes the freshest of
the `/model` switch confirmation and the last completed assistant tag, correctly follows
automatic model fallback, and is hardened against tool-result text that merely quotes these
strings. Full rationale is in `scripts/current-model.sh` and the README. One residual,
fail-soft gap: resuming a session under a different model can leave the probe one turn stale
until the first assistant message flushes — it self-corrects, and errs toward `unknown`
(skip), never toward a wrong consult.

Anthropic's multi-agent docs name three delegation patterns: **parallelization** (fan out
independent subtasks), **specialization** (route to narrowly-scoped agents), and
**escalation** (consult a more capable model for the hardest subtasks). This skill is the
**escalation** pattern: Opus orchestrates and does the routing, Sonnet subagents do the
volume, and a Fable subagent gives second opinions on the hard calls.

Approximates the Claude API "advisor tool" (which is API-only and NOT available inside
Claude Code) by spawning a **Fable 5 subagent** as a second opinion at genuine decision
points.

**Only use this skill when the main model is Opus.** If the main model is Fable, there is
nothing stronger to consult and Fable→Fable is pure token waste — use the `fable-coordinator`
skill instead.

## When to consult (the decision points)

- **Before substantive or irreversible work** — before writing/editing files, committing to
  an interpretation, or building on an assumption. Orientation (reading files, searching,
  fetching a source) is NOT substantive — do that first, *then* consult so Fable sees real
  context.
- **When stuck** — errors recurring, an approach not converging, results that don't fit.
- **When considering a change of approach.**
- **Before declaring a substantial task done** — and make the deliverable durable FIRST
  (write the file, save, commit): the consult takes time; a durable result survives an
  interruption, an unwritten one doesn't.
- **For design / architecture / risk judgment calls** — including how to decompose or fan out a
  big task before you spawn the workers — where your answer would be analysis or a recommendation
  with no other tool call; that's where a second opinion is highest-value.

### Restraint — this is a rationing tool
Fable is the priciest tier and drains the shared usage pool fastest; reserving it is the whole
point. So:
- Reserve consults for **genuine decision points on non-trivial tasks**. One consult before
  committing to an approach and one before declaring done is the norm for a multi-step task.
- **Skip** on short reactive turns where the next action is dictated by tool output you just
  read, on trivial/mechanical edits, and on simple factual or arithmetic questions.
- Do NOT consult every turn. If you're unsure a decision is "high-value," it probably isn't.

## How to consult — pick the mode per call

Spawn a subagent with **`model: "fable"`** (this is the explicit exception to the
default-Sonnet subagent rule). The subagent does NOT see this conversation — it starts fresh
with only the prompt you give it. Two modes:

**1. Focused brief** (default — design, architecture, risk, "which approach", judgment calls).
Package the context into the prompt yourself:
- the task/goal and any hard constraints,
- the approach(es) under consideration,
- what you've already tried and the key results/evidence,
- the specific question you want answered.

End with: *"Keep your guidance focused — a sharp starting point, not a comprehensive plan
(aim ~150 words)."* Prefer a mechanically read-only agent type (`Plan`, the read-only
architect); a `general-purpose` agent with an "advise only, do not modify anything"
instruction is acceptable here only because the input is trusted — the instruction is a
convention, not a tool-level boundary.

**2. Read-tools investigation** (code review, "check my work", decisions that hinge on details
across many files). Spawn Fable with a read-only agent (`Explore`, or `general-purpose`
instructed not to edit) plus pointers to the relevant files/dirs and the question. Let it read
the code itself and advise. More Fable tokens — use when hand-packaging context would lose the
detail the decision depends on.

Either way, the subagent's final message returns as the tool result — that's the advice.

## How to weight the advice (from the advisor tool's own best-practice guidance)

- **Give it serious weight** — it's a stronger model with a fresh perspective.
- Adapt only on **empirical failure** (you followed a step and it failed) or **primary-source
  contradiction** (the file says X, the paper says Y against a specific claim). A passing
  self-test is NOT evidence the advice is wrong — it may mean your test doesn't check what the
  advice checks.
- **Don't silently switch** away from evidence you already have. If you'd gathered data
  pointing one way and Fable points another, reconcile in ONE more focused Fable call:
  "I found X, you suggest Y — which constraint breaks the tie?" A reconcile call is cheaper
  than committing to the wrong branch.

## After consulting
Incorporate the advice, then briefly tell the user what Fable advised and how it changed or
confirmed the plan — don't bury a course-correction.
