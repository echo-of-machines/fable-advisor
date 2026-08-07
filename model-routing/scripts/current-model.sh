#!/usr/bin/env bash
# current-model.sh — print the current MAIN model of this Claude Code session as
# ONE normalized token, then exit 0:
#
#     opus | fable | sonnet | haiku | unknown
#
# Used by the `model-routing` skill's step 0 to pick a row out of its tier
# table. A mid-session `/model` switch (or an automatic usage-limit fallback)
# silently invalidates whatever the model *remembers* being — so we DERIVE the
# answer from the session transcript instead of trusting self-image.
#
# (Was shared by the fable-advisor / fable-coordinator pair before they were
# merged into `model-routing` on 2026-07-27. Emits the same tokens; the caller
# now maps the token to a tier row rather than to one of two skills.)
#
# Why not just read the last assistant message's `.message.model`?
#   The current turn's assistant message is not flushed to the transcript until
#   after its tool round-trip completes. Step 0 is always the FIRST tool call of
#   a turn, so a naive `tail -1` on assistant tags reads the PREVIOUS turn's
#   model — stale by exactly one turn, which is the worst case right after a
#   switch. (Verified empirically 2026-07-16.)
#
# How this is robust instead — take the LAST of three signals in file order:
#   1. `<local-command-stdout>Set model to X</local-command-stdout>` — the
#      CONFIRMED outcome of a `/model` switch. Written immediately as a user
#      record, so it is present on the first tool call after a switch (fixes the
#      flush-timing gap above).
#   2. `<command-name>/model</command-name> … <command-args>X</command-args>` —
#      the `/model` REQUEST (secondary; the stdout in 1 follows it and wins).
#   3. a non-sidechain assistant message's `.message.model` — the freshest
#      COMPLETED turn. Because it participates in the same file-order `tail -1`,
#      it correctly overrides an older `/model` record when the model changed
#      with no `/model` command (e.g. automatic Opus→Sonnet usage fallback).
#
# Poison-proofing: `/model` and stdout records have STRING `.message.content`
# that STARTS WITH the tag; tool-results that merely quote these strings (this
# script's own test output, pasted logs, etc.) always have ARRAY content. We
# therefore only read string-typed user content and anchor the match at start.
# `<synthetic>` assistant tags (error/meta placeholders) are filtered out.
#
# Fail-soft: any missing/unreadable input prints `unknown`; callers treat
# `unknown` (and sonnet/haiku) as "neither skill applies — skip".

sid="${CLAUDE_CODE_SESSION_ID:-}"
if [ -z "$sid" ]; then echo unknown; exit 0; fi

# Session transcript lives under some project dir; match by session id.
T=$(ls ~/.claude/projects/*/"$sid".jsonl 2>/dev/null | head -1)
if [ -z "${T:-}" ] || [ ! -f "$T" ]; then echo unknown; exit 0; fi

if ! command -v jq >/dev/null 2>&1; then echo unknown; exit 0; fi

raw=$(jq -r '
  select(.isSidechain != true)
  | if (.type == "user" and (.message.content | type) == "string") then
      .message.content as $c
      | if ($c | test("^<local-command-stdout>Set model to ")) then
          ($c | capture("^<local-command-stdout>Set model to (?<m>[^<]+)</local-command-stdout>").m)
        elif ($c | test("^<command-name>/model</command-name>")) and ($c | test("<command-args>[^<]")) then
          ($c | capture("<command-args>(?<m>[^<]+)</command-args>").m)
        else empty end
    elif (.type == "assistant") then
      (.message.model // "") | select(. != "" and . != "<synthetic>")
    else empty end
' "$T" 2>/dev/null | tail -1)

id=$(printf '%s' "${raw:-}" | tr '[:upper:]' '[:lower:]')

case "$id" in
  *opusplan*) echo unknown ;;   # dual-model mode (Opus plans / Sonnet executes) — ambiguous; fail-soft to skip
  *opus*)     echo opus ;;
  *fable*)    echo fable ;;
  *sonnet*)   echo sonnet ;;
  *haiku*)    echo haiku ;;
  *)          echo unknown ;;
esac
