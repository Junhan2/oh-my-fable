#!/usr/bin/env bash
# oh-my-fable hook. Four events, one script:
#   SessionStart    · the always-on working rules for the main session (plus a one-line status for the user)
#   SubagentStart   · a short version of the rules for subagents spawned with the Agent tool (forks skipped), also
#                     sent at the SessionStart a subagent runs after it compacts
#   PostModelSwitch · block N when a mid-session model switch moves the session to xhigh or max effort
#   PostToolUse     · (--post-tool-use) block N once per context when the live effort is xhigh or max and nothing
#                     added it yet: /effort raised mid-session, or the level was unknown at session start
#   --status      · print what is in effect (used by /fable-status); writes nothing
# For the user (never Claude's context), on a new session: the status line (plugin option status_line, on by default),
# one welcome line on the first session after install, one line saying what changed on the first session after an
# update, and a notice when a copy of the rules (rules file or CLAUDE.md section) is older than this plugin's text.
#
# Config (optional). Global: $CLAUDE_CONFIG_DIR/oh-my-fable.json (default ~/.claude)  Project: $CLAUDE_PROJECT_DIR/.claude/oh-my-fable.json
#   {"enabled": true, "mode": "auto" | "interactive" | "unattended", "delivery": "hook" | "rules-file" | "claude-md"}
# mode "auto" (default): unattended when Claude Code was started through the SDK or headless mode
# (CLAUDE_CODE_ENTRYPOINT is sdk-cli, sdk-ts, or sdk-py; `claude -p`, Agent SDK apps, and agent harnesses set
# this); otherwise background when CLAUDE_JOB_DIR is set ("Set by Claude Code in each background session", env-vars
# doc; seen in the SessionStart hook on 2.1.345); interactive otherwise (terminal, IDE). The SessionStart hook input
# carries no permission mode and not always the model, so these two variables are the only per-session signals.
# CLAUDE_CODE_SESSION_ATTENDED is not documented, so --status only shows it.
# Merge rule: a project file may only turn the plugin OFF ("enabled": false). "mode" and "delivery" are read
# from the global file only, so a cloned repository cannot switch an agent to unattended mode.
# Defaults: enabled, auto, hook.
#
# Where the base rules come from, in this order:
#   1. a CLAUDE.md section between oh-my-fable:start / oh-my-fable:end (static, user-managed): hook adds no rules,
#      and says so once per session when the section is older than this plugin's text (marker `start vN`, or
#      `start vN uM` when the section also holds the unattended paragraphs)
#   2. rules/oh-my-fable.md written by /fable-setup (marker oh-my-fable:rules vN): Claude Code auto-loads it for the
#      main session, regular subagents and teams; the hook adds only what depends on the session (block E for the
#      session's mode, which rules files from v4 on leave out, and the unattended paragraphs in background or
#      unattended sessions) and
#      warns once per session when the plugin ships a newer version of that file (or, when the file is newer than
#      this plugin copy, says to start a new session instead of refreshing)
#   3. any other rules/oh-my-fable.md (user-managed): hook stays silent
#   4. nothing else: the hook carries everything (hook only)
# Effort: when the level resolved at SessionStart is xhigh or max, the hook also adds effort-high.md (block N, from
# the Sonnet 5.5 guide: stop after the checks pass, no self-started review rounds) in states 2 and 4.
# Subagents: Explore, Plan and web-fetch never load CLAUDE.md or rules files ("The built-in Explore, Plan, and
# web-fetch agents skip this", subagents doc), so they get the short rules from this hook whenever the plugin is
# enabled. Other subagents get the short rules only in hook-only delivery (otherwise the rules file or CLAUDE.md
# section already reaches them). A subagent that compacts runs SessionStart with agent_id and agent_type (Claude Code
# 2.1.323+) and gets the same as at SubagentStart, never the main session's rules. That includes a fork: compaction
# replaces the conversation it inherited.
# A custom subagent whose definition sets omitClaudeMd: true (Claude Code 2.1.271+) loads no rules files either:
# measured 2026-09-29 on 2.1.284, such an agent saw neither ~/.claude/rules/*.md, the project's .claude/rules/*.md,
# nor CLAUDE.md, while the same agent without the flag saw all three. SubagentStart input carries only agent_type,
# not the agent's definition, so the hook cannot tell these agents apart: under hook-only delivery they get the short
# rules like every subagent; under the other deliveries they get nothing from this plugin. That fits the flag's
# purpose (a lean context); a rule that must reach such an agent belongs in its delegation prompt or its own prompt.
#
# Output: plain text when run by hand (no hook JSON on stdin); JSON with additionalContext / systemMessage when
# Claude Code runs it. No python, jq, or other runtime is needed (macOS, Linux, Windows Git Bash).
set -u
export LC_ALL=C
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJ="${CLAUDE_PROJECT_DIR:-.}"
CFG="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"   # Claude Code moves settings, rules and plugins with CLAUDE_CONFIG_DIR
GLOBAL="$CFG/oh-my-fable.json"
LOCAL="$PROJ/.claude/oh-my-fable.json"
STATUS=false; [ "${1:-}" = "--status" ] && STATUS=true
# PostToolUse runs on every tool call, so it leaves at once unless the live level is xhigh or max. Claude Code sets
# CLAUDE_EFFORT for this event, and the input's effort.level too (hooks doc, common input fields; both seen 2026-12-11
# on 2.1.345). When the variable is empty the input decides, below.
POST_TOOL=false
if [ "${1:-}" = "--post-tool-use" ]; then
  POST_TOOL=true
  case "${CLAUDE_EFFORT:-}" in xhigh|max|"") ;; *) cat >/dev/null 2>&1; exit 0;; esac
fi

# hook input (JSON on stdin); empty when run by hand or with --status
IN=""
if [ "$STATUS" = false ] && [ ! -t 0 ]; then IN="$(cat 2>/dev/null || true)"; fi
jget() { printf '%s' "$IN" | tr -d '[:space:]' | grep -o "\"$1\":\"[^\"]*\"" | head -1 | sed 's/^[^:]*://; s/"//g'; }
EVENT="$(jget hook_event_name)"; SOURCE="$(jget source)"; AGENT="$(jget agent_type)"
# a fork inherits the whole conversation, these rules included (sub-agents doc): nothing to add, so stop before any work
[ "$EVENT" = SubagentStart ] && [ "$AGENT" = fork ] && exit 0
# The plugin's data folder (CLAUDE_PLUGIN_DATA, kept across updates) is used only when its name carries the plugin's
# id; a path without it was inherited from another plugin's process and is not ours to write to. NMARK records that
# block N is in this session's context, so PostToolUse adds it once.
case "${CLAUDE_PLUGIN_DATA:-}" in *oh-my-fable*) OURS=true;; *) OURS=false;; esac
SID="$(jget session_id | tr -cd 'A-Za-z0-9-')"
NMARK="${CLAUDE_PLUGIN_DATA:-}/effort-n/$SID"
if [ "$POST_TOOL" = true ]; then
  LIVE="${CLAUDE_EFFORT:-}"
  [ -n "$LIVE" ] || LIVE="$(printf '%s' "$IN" | tr -d '[:space:]' | grep -o '"effort":{[^}]*}' | grep -o '"level":"[a-z]*"' | head -1 | sed 's/.*:"//; s/"//')"
  case "$LIVE" in xhigh|max) ;; *) exit 0;; esac
  # Inside a subagent (agent_id set) the level is the subagent's own, and N is for the main session. Without the data
  # folder the hook cannot remember adding N, so it adds nothing rather than repeat N on every call.
  { [ "$OURS" = true ] && [ -n "$SID" ] && [ ! -f "$NMARK" ] && [ -z "$(jget agent_id)" ]; } || exit 0
fi
# SessionStart inside a subagent that compacted carries agent_id and agent_type (changelog 2.1.323). agent_id alone can
# also mark an in-process teammate, and agent_type alone a main session started with --agent (hooks doc, common input
# fields), so it takes both.
SUBAGENT=false
[ "$EVENT" = SubagentStart ] && SUBAGENT=true
[ "$EVENT" = SessionStart ] && [ -n "$AGENT" ] && [ -n "$(jget agent_id)" ] && SUBAGENT=true

# read a JSON string/bool value for key $2 from file $1, ignoring whitespace; empty if absent
val() { [ -f "$1" ] || return 0; tr -d '[:space:]' < "$1" | grep -o "\"$2\":\"\{0,1\}[A-Za-z-]*" | head -1 | sed 's/.*://; s/"//g'; }
# JSON string escaping for the text files (backslash, quote, tab, newline)
jesc() { sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/	/\\t/g' | awk 'NR>1{printf "\\n"} {printf "%s", $0}'; }
VERSION="$(grep -o '"version": *"[^"]*"' "$HERE/../.claude-plugin/plugin.json" 2>/dev/null | head -1 | sed 's/.*: *"//; s/"//')"

ENABLED=true; MODE=auto; DELIVERY=hook
[ "$(val "$GLOBAL" enabled)" = "false" ] && ENABLED=false
[ "$(val "$LOCAL" enabled)" = "false" ] && ENABLED=false
m="$(val "$GLOBAL" mode)"; case "$m" in interactive|unattended) MODE="$m";; esac
AUTO=""; MODE_WHY="pinned in $GLOBAL"
if [ "$MODE" = auto ]; then
  AUTO=" (auto)"
  case "${CLAUDE_CODE_ENTRYPOINT:-}" in
    sdk-cli|sdk-ts|sdk-py) MODE=unattended; MODE_WHY="entrypoint $CLAUDE_CODE_ENTRYPOINT";;
    *) if [ -n "${CLAUDE_JOB_DIR:-}" ]; then MODE=background; MODE_WHY="CLAUDE_JOB_DIR is set"
       else MODE=interactive; MODE_WHY="entrypoint ${CLAUDE_CODE_ENTRYPOINT:-(none)}, no CLAUDE_JOB_DIR"; fi;;
  esac
fi
d="$(val "$GLOBAL" delivery)"; [ -n "$d" ] && DELIVERY="$d"

# Where do the base rules come from? STATE: disabled | claude-md | rules-file | user-rules | hook-only
STATE=hook-only; BASE=""; RULES_V=""; PLUGIN_V="$(grep -o 'oh-my-fable:rules v[0-9]*' "$HERE/rules-file.md" | head -1 | sed 's/.*v//')"
for f in "$CFG/CLAUDE.md" "$PROJ/CLAUDE.md" "$PROJ/.claude/CLAUDE.md"; do
  [ -f "$f" ] && grep -q 'oh-my-fable:start' "$f" && { STATE=claude-md; BASE="$f"; break; }
done
if [ "$STATE" = hook-only ]; then
  for f in "$PROJ/.claude/rules/oh-my-fable.md" "$CFG/rules/oh-my-fable.md"; do
    [ -f "$f" ] || continue
    BASE="$f"
    RULES_V="$(grep -o 'oh-my-fable:rules v[0-9]*' "$f" | head -1 | sed 's/.*v//')"
    if [ -n "$RULES_V" ]; then STATE=rules-file; else STATE=user-rules; fi
    break
  done
fi
[ "$STATE" = hook-only ] && [ "$DELIVERY" = claude-md ] && STATE=claude-md   # config says CLAUDE.md, section not found yet
[ "$ENABLED" = true ] || STATE=disabled

# effort, shown in the startup status line and used for the xhigh/max paragraph. Claude Code sets CLAUDE_EFFORT (and
# the effort input field) only inside tool-use contexts, never for SessionStart (hooks doc, common input fields;
# measured on 2.1.280), so a CLAUDE_EFFORT seen at SessionStart was inherited from a parent session's Bash tool and
# describes that session: ignored. With --status (run by the Bash tool inside the session) CLAUDE_EFFORT is the live
# level and wins. Otherwise: the env override, then the user settings file, where modelSettings.<canonical
# model>.effortLevel beats the top-level effortLevel, then the model's default (model-config doc). A maxEffortLevel
# (modelSettings.<model>.maxEffortLevel, else top-level) caps whatever was resolved, the default included (settings
# reference). Only the user settings file is read; levels and caps from project or managed settings are not seen.
# `claude -p` sends SessionStart no model field (measured 2026-09-29 on 2.1.284), so headless runs resolve effort
# only from CLAUDE_CODE_EFFORT_LEVEL; without it the status line shows none and block N is not added. After /clear or
# a compaction the model can be omitted too (hooks doc); the session keeps the model it ran, normally the one /model
# saved to the user settings' `model` field (model-config doc), so there it is read from that field.
# Per model: the default effort and whether a user-scope top-level effortLevel is ignored ("Opus 5.5 and models
# released after it", model-config doc). Fable 5.2 shipped after Opus 5.5: `medium` in Claude Code (its API default is
# `high`) and the top-level key ignored. When a model ships, extend this table, and the alias map in
# model_from_settings when an alias moves to it.
model_traits() {   # sets DEFAULT_EFFORT and IGNORES_TOP for model $1
  IGNORES_TOP=false
  case "$1" in
    claude-opus-5-5*|claude-sonnet-5-5*|claude-haiku-5-5*|claude-fable-5-2*) DEFAULT_EFFORT=medium; IGNORES_TOP=true;;
    claude-opus-4-7*) DEFAULT_EFFORT=xhigh;;
    *) DEFAULT_EFFORT=high;;
  esac
}
canon() { printf '%s' "$1" | sed 's/\[1m\]$//; s/-[0-9]\{8\}$//'; }   # canonical id: no [1m], no date suffix
# The settings' model in Claude Code's order (ANTHROPIC_MODEL, settings, ANTHROPIC_DEFAULT_MODEL). An alias maps to
# what it means on the Anthropic API today (model-config alias table); with a third-party provider aliases mean older
# models, so only the ANTHROPIC_DEFAULT_<FAMILY>_MODEL overrides count. best, opusplan and default stay unknown.
# `fable` means Fable 5.2, except in Claude apps gateway sessions, where it means Fable 5 (model-config doc); the hook
# has no signal for such a session, so after /clear or a compaction there it reads Fable 5.2's default.
model_from_settings() {
  local m over def
  m="${ANTHROPIC_MODEL:-}"
  [ -n "$m" ] || m="$(printf '%s' "$SJ" | top_val model)"
  [ -n "$m" ] || m="${ANTHROPIC_DEFAULT_MODEL:-}"
  m="$(canon "$m")"
  case "$m" in
    opus)   over="${ANTHROPIC_DEFAULT_OPUS_MODEL:-}";   def=claude-opus-5-5;;
    sonnet) over="${ANTHROPIC_DEFAULT_SONNET_MODEL:-}"; def=claude-sonnet-5-5;;
    haiku)  over="${ANTHROPIC_DEFAULT_HAIKU_MODEL:-}";  def=claude-haiku-5-5;;
    fable)  over="${ANTHROPIC_DEFAULT_FABLE_MODEL:-}";  def=claude-fable-5-2;;
    claude-*) printf '%s' "$m"; return 0;;
    *) return 0;;
  esac
  if [ -n "$over" ]; then canon "$over"; return 0; fi
  [ -n "${CLAUDE_CODE_USE_BEDROCK:-}${CLAUDE_CODE_USE_VERTEX:-}${CLAUDE_CODE_USE_FOUNDRY:-}${CLAUDE_CODE_USE_ANTHROPIC_AWS:-}${CLAUDE_CODE_USE_MANTLE:-}" ] || echo "$def"
}
level_rank() { case "$1" in low) echo 1;; medium) echo 2;; high) echo 3;; xhigh) echo 4;; max) echo 5;; *) echo 0;; esac; }
key_val() { grep -o "\"$1\":\"[^\"]*\"" | head -1 | sed 's/^[^:]*://; s/"//g'; }   # first "key":"value" on stdin
top_val() { sed "s/\"[^\"]*\":{[^{}]*\"$1\":\"[^\"]*\"[^{}]*}//g" | key_val "$1"; }   # the same, outside per-model objects
EFFORT=""; SRC=""; HIGH_EFFORT=false; MODEL_NOTE=""
SJ=""; [ "$SUBAGENT" = false ] && [ "$POST_TOOL" = false ] && [ -f "$CFG/settings.json" ] && SJ="$(tr -d '[:space:]' < "$CFG/settings.json")"
# resolve_effort: sets EFFORT, SRC and HIGH_EFFORT for $MODEL (may be empty); MODEL_NOTE follows a source read for it
resolve_effort() {
  EFFORT=""; SRC=""; HIGH_EFFORT=false
  MOBJ=""; [ -n "$MODEL" ] && MOBJ="$(printf '%s' "$SJ" | grep -o "\"$MODEL\":{[^}]*}")"
  if [ "$STATUS" = true ] && [ -n "${CLAUDE_EFFORT:-}" ]; then EFFORT="$CLAUDE_EFFORT"; SRC=live
  elif [ -n "${CLAUDE_CODE_EFFORT_LEVEL:-}" ]; then EFFORT="$CLAUDE_CODE_EFFORT_LEVEL"; SRC=env
  elif [ -n "$MODEL" ]; then
    model_traits "$MODEL"
    PER_MODEL="$(printf '%s' "$MOBJ" | key_val effortLevel)"
    TOP=""; IGNORED=""; [ -n "$PER_MODEL" ] || TOP="$(printf '%s' "$SJ" | top_val effortLevel)"
    if [ -n "$TOP" ] && [ "$IGNORES_TOP" = true ]; then IGNORED=", top-level effortLevel $TOP ignored"; TOP=""; fi
    if [ -n "$PER_MODEL" ]; then EFFORT="$PER_MODEL"; SRC=saved
    elif [ -n "$TOP" ]; then EFFORT="$TOP"; SRC=settings
    else EFFORT="$DEFAULT_EFFORT"; SRC="model default$IGNORED"; fi
    SRC="$SRC$MODEL_NOTE"
  fi
  CAP="$(printf '%s' "$MOBJ" | key_val maxEffortLevel)"; [ -n "$CAP" ] || CAP="$(printf '%s' "$SJ" | top_val maxEffortLevel)"
  if [ -n "$EFFORT" ] && [ "$(level_rank "$CAP")" -gt 0 ] && [ "$(level_rank "$EFFORT")" -gt "$(level_rank "$CAP")" ]; then
    SRC="$SRC, $EFFORT → $CAP by maxEffortLevel"; EFFORT="$CAP"
  fi
  case "$EFFORT" in xhigh|max) HIGH_EFFORT=true;; esac
}
P2=$'\n\n'
# block N with a one-line lead-in: $1 states the level and where it comes from
high_paragraph() { printf '%s' "$1; the user's standing rule for that level follows.$P2$(cat "$HERE/effort-high.md")"; }
n_mark() { { mkdir -p "${NMARK%/*}" && : > "$NMARK"; } 2>/dev/null; }   # needs OURS and SID; fails when it cannot write
if [ "$STATUS" = true ] || [ -z "$EVENT" ] || [ "$EVENT" = SessionStart ]; then
  MODEL="$(canon "$(jget model)")"
  if [ -z "$MODEL" ] && [ "$EVENT" = SessionStart ] && [ "$SOURCE" != startup ]; then
    MODEL="$(model_from_settings)"; [ -n "$MODEL" ] && MODEL_NOTE=", model $MODEL from settings"
  fi
  resolve_effort
fi
EFFORT_SHOWN="${EFFORT:+ · effort $EFFORT ($SRC)}"; [ -n "$EFFORT" ] || EFFORT="(not known at session start; /effort shows it)"

case "$STATE" in
  claude-md)  HOW="CLAUDE.md section; hook silent";;
  rules-file) HOW="rules file v$RULES_V + hook";;
  user-rules) HOW="user-managed rules file; hook silent";;
  hook-only)  HOW="hook only";;
  disabled)   HOW="disabled by config";;
esac
STATUS_LINE="oh-my-fable ${VERSION:-?} · mode $MODE$AUTO · rules: $HOW$EFFORT_SHOWN"
# a rules file newer than this plugin copy: the session started before an update, or this folder's plugin is older
NOTICE=""
if [ "$STATE" = rules-file ] && [ -n "$PLUGIN_V" ]; then
  if [ "$RULES_V" -lt "$PLUGIN_V" ]; then
    NOTICE="oh-my-fable: your rules file is v$RULES_V, the plugin ships v$PLUGIN_V. Run /fable-setup refresh to update it."
  elif [ "$RULES_V" -gt "$PLUGIN_V" ]; then
    NOTICE="oh-my-fable: your rules file is v$RULES_V, newer than the v$PLUGIN_V this plugin ships, so this session runs an older plugin. Start a new session (update the plugin first if it is not updated yet). Don't run /fable-setup refresh: it would downgrade the file."
  fi
fi
# A CLAUDE.md section is a snapshot too. Its marker carries the base rules version (vN) and, when the section also holds
# the unattended paragraphs, their version (uM); the plugin's own numbers are in rules-file.md and in the header of
# rules-file-unattended.md. A section whose marker carries no number is left alone.
if [ "$STATE" = claude-md ] && [ -n "$BASE" ] && [ -n "$PLUGIN_V" ]; then
  SEC="$(grep -o 'oh-my-fable:start v[0-9]*\( u[0-9]*\)\{0,1\}' "$BASE" | head -1)"
  SEC_V="$(printf '%s' "$SEC" | sed -n 's/.*start v\([0-9]*\).*/\1/p')"
  SEC_U="$(printf '%s' "$SEC" | sed -n 's/.* u\([0-9]*\)$/\1/p')"
  PLUGIN_U="$(grep -o 'oh-my-fable:static v[0-9]* u[0-9]*' "$HERE/rules-file-unattended.md" | head -1 | sed 's/.* u//')"
  STALE=false
  [ -n "$SEC_V" ] && [ "$SEC_V" -lt "$PLUGIN_V" ] && STALE=true
  if [ -n "$SEC_V" ] && [ -n "$PLUGIN_U" ] && grep -q 'You are operating autonomously' "$BASE"; then
    [ "${SEC_U:-0}" -lt "$PLUGIN_U" ] && STALE=true
  fi
  [ "$STALE" = true ] && NOTICE="oh-my-fable: the rules section in $BASE is older than the text this plugin ships. Run /fable-setup claude-md to replace it."
fi

if [ "$STATUS" = true ]; then
  case "$STATE" in
    disabled|user-rules) SUB="nothing from the hook";;
    hook-only) SUB="short rules to every subagent (SubagentStart hook)";;
    *) SUB="base file reaches regular subagents; Explore, Plan and web-fetch get the short rules from the hook";;
  esac
  JOB="${CLAUDE_JOB_DIR:+set}"
  printf 'plugin_version: %s\nconfig_dir: %s\nproject_dir: %s\nentrypoint: %s\nenabled: %s\nmode: %s%s\nmode_reason: %s\njob_dir: %s\nsession_attended: %s\ndelivery_config: %s\nrules_source: %s\nbase_file: %s\nrules_file_version: %s\nplugin_rules_version: %s\neffort: %s\neffort_source: %s\nsubagents: %s\nnotice: %s\n' \
    "${VERSION:-?}" "$CFG" "$PROJ" "${CLAUDE_CODE_ENTRYPOINT:-(none)}" "$ENABLED" "$MODE" "$AUTO" "$MODE_WHY" "${JOB:-(not set)}" \
    "${CLAUDE_CODE_SESSION_ATTENDED:-(not set)} (reference only: not documented, not used for the mode)" "$DELIVERY" "$STATE" "${BASE:-(none)}" "${RULES_V:-(n/a)}" "${PLUGIN_V:-?}" "$EFFORT" "${SRC:-(n/a)}" "$SUB" "${NOTICE:-(none)}"
  exit 0
fi

[ "$STATE" = disabled ] && exit 0

# ---------- SubagentStart, or SessionStart after a subagent compacts ----------
if [ "$SUBAGENT" = true ]; then
  case "$STATE" in
    user-rules) exit 0;;
    hook-only) ;;
    *) case "$AGENT" in Explore|Plan|web-fetch) ;; *) exit 0;; esac;;
  esac
  printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":"%s"}}\n' "$EVENT" "$(jesc < "$HERE/subagent.md")"
  exit 0
fi

# ---------- PostModelSwitch ----------
# The session's model changed (2.1.251+; hooks doc). Add block N when the new model runs at xhigh or max. A paragraph
# injected earlier cannot be taken back, and a switch between two such models repeats it, which is harmless. A resume
# restores the model and replays the earlier context, so it adds nothing.
if [ "$EVENT" = PostModelSwitch ]; then
  case "$STATE" in rules-file|hook-only) ;; *) exit 0;; esac
  [ "$SOURCE" = resume ] && exit 0
  MODEL="$(canon "$(jget to_model)")"; resolve_effort
  [ "$HIGH_EFFORT" = true ] || exit 0
  [ "$OURS" = true ] && [ -n "$SID" ] && n_mark
  printf '{"hookSpecificOutput":{"hookEventName":"PostModelSwitch","additionalContext":"%s"}}\n' "$(high_paragraph "This session runs at $EFFORT effort ($SRC)" | jesc)"
  exit 0
fi

# ---------- PostToolUse (--post-tool-use) ----------
# Reached only at xhigh or max, outside subagents, while this context holds no N (checks at the top). Same states as
# PostModelSwitch. The marker is written first: when it cannot be written, nothing is added.
if [ "$POST_TOOL" = true ]; then
  case "$STATE" in rules-file|hook-only) ;; *) exit 0;; esac
  n_mark || exit 0
  printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$(high_paragraph "Effort for this session is now $LIVE" | jesc)"
  exit 0
fi

# ---------- SessionStart (or run by hand) ----------
# Each injected part opens with a one-line factual lead-in: the hooks doc asks for additionalContext written as
# factual statements, because text framed as out-of-band system commands can trigger prompt-injection defenses.
# The rule paragraphs themselves are unchanged, except for the two per-mode cuts below.
if [ -z "$AUTO" ]; then MODE_LEAD="The user set oh-my-fable to $MODE mode for every session; the user's standing rules for such sessions follow."
elif [ "$MODE" = background ]; then MODE_LEAD="This session was started in the background (CLAUDE_JOB_DIR is set); the user's standing rules for such sessions follow."
else MODE_LEAD="This session was started headless (entrypoint ${CLAUDE_CODE_ENTRYPOINT:-unknown}); the user's standing rules for such sessions follow."; fi
# The unattended paragraphs say the user is not watching. Someone may check on a background session, so there the
# plugin's own sentence replaces that one; the rest is unchanged. tests/hook-input.sh fails when the replacement misses.
U_SENT="The user is not watching in real time and cannot answer questions mid-task, so asking 'Want me to…?' or 'Shall I…?' will block the work."
BG_SENT="This session runs as a background job. The user may check in, but may also be away for a long time, so a question can leave the work waiting."
U_TEXT="$(cat "$HERE/autonomy-unattended.md")"
[ "$MODE" = background ] && U_TEXT="${U_TEXT/"$U_SENT"/$BG_SENT}"
UNATTENDED="$MODE_LEAD$P2$U_TEXT"
# Block E (progress updates) per mode. The Fable 5.2 guide says to use it "where a human is directly in the loop", notes
# about 20 percent more output tokens, and offers "Every few tool calls, give the user a one-line update on where
# things stand." for other sessions. Background: that sentence, then the recap sentence. Unattended: the recap alone.
E_FULL="$(grep '^Before you start, say in a line' "$HERE/always-on.md" | head -1)"
E_RECAP="${E_FULL#"Before you start, say in a line what you're about to do; brief updates while you work help the user follow along. "}"
case "$MODE" in
  interactive) E_MODE="$E_FULL";;
  background)  E_MODE="Every few tool calls, give the user a one-line update on where things stand. $E_RECAP";;
  *)           E_MODE="$E_RECAP";;
esac
HIGH="$(high_paragraph "This session started at $EFFORT effort ($SRC)")"
CTX=""
case "$STATE" in
  claude-md|user-rules) ;;
  rules-file)   # the base rules come from the rules file; add only what depends on this session
    # a rules file written by 2.8.0 or earlier (v3) still holds the full block E: add no second copy
    grep -qF 'Close with a short recap' "$BASE" && E_MODE=""
    EXTRA=""
    if [ "$MODE" = interactive ]; then
      [ -n "$E_MODE" ] && EXTRA="The user's standing rule for progress updates follows.$P2$E_MODE"
    else
      EXTRA="$UNATTENDED"; [ -n "$E_MODE" ] && EXTRA="$EXTRA$P2$E_MODE"
    fi
    [ "$HIGH_EFFORT" = true ] && EXTRA="${EXTRA:+$EXTRA$P2}$HIGH"
    [ -n "$EXTRA" ] && CTX="# Working rules (oh-my-fable), this session$P2$EXTRA";;
  hook-only)
    BODY="$(cat "$HERE/always-on.md")"
    [ "$MODE" = interactive ] || BODY="${BODY/"$E_FULL"/$E_MODE}"
    HEAD="$(printf '%s\n' "$BODY" | sed -n '1p')"
    REST="$(printf '%s\n' "$BODY" | sed '1d')"
    CTX="The user installed oh-my-fable; these are the user's standing working rules.$P2$HEAD"
    [ "$MODE" = interactive ] || CTX="$CTX$P2$UNATTENDED"
    CTX="$CTX"$'\n'"$REST"
    [ "$HIGH_EFFORT" = true ] && CTX="$CTX$P2$HIGH";;
esac

if [ -z "$EVENT" ]; then
  # run by hand (/fable-setup verification, curious users): plain text, status last
  [ -n "$CTX" ] && printf '%s\n\n' "$CTX"
  printf '(%s)\n' "$STATUS_LINE"
  [ -n "$NOTICE" ] && printf '%s\n' "$NOTICE"
  exit 0
fi

# run by Claude Code: rules go to Claude's context, the lines below go to the user (new sessions only)
# The status line can be turned off in the plugin's options (status_line in plugin.json userConfig; the plugins
# reference says hook processes get each option as CLAUDE_PLUGIN_OPTION_<KEY>).
SHOW_STATUS=true; case "${CLAUDE_PLUGIN_OPTION_STATUS_LINE:-true}" in false|0|no|off) SHOW_STATUS=false;; esac
# One line, once: a welcome on the first session after install, what changed on the first session after an update.
# The last version seen is kept in the plugin's data folder (OURS, near the top). Without that folder, or when it
# cannot be written, nothing is shown, so the line cannot repeat every session.
ONCE=""
# A new context (startup, /clear, compaction) holds block N only when this SessionStart adds it: clear the marker, and
# set it again when N was added. Markers older than a week are removed at startup.
if [ "$OURS" = true ] && [ -n "$SID" ]; then
  rm -f "$NMARK" 2>/dev/null
  case "$STATE" in rules-file|hook-only) [ "$HIGH_EFFORT" = true ] && n_mark;; esac
  [ "$SOURCE" = startup ] && find "${NMARK%/*}" -type f -mtime +7 -exec rm -f {} + 2>/dev/null
fi
if [ "$SOURCE" = startup ] && [ "$OURS" = true ] && [ -n "$VERSION" ]; then
  SEEN="$(head -1 "$CLAUDE_PLUGIN_DATA/last-version" 2>/dev/null | tr -cd '0-9.')"
  if [ "$SEEN" != "$VERSION" ]; then
    NEWS="$(grep "^$VERSION: " "$HERE/whats-new.txt" 2>/dev/null | head -1 | sed 's/^[0-9.]*: //')"
    if [ -z "$SEEN" ]; then ONCE="oh-my-fable is on: the working rules load by themselves. Put /fable before a vague request to sharpen it; /fable-status shows what is in effect."
    else ONCE="oh-my-fable updated from $SEEN to $VERSION."; fi
    [ -n "$NEWS" ] && ONCE="$ONCE New in $VERSION: $NEWS"
    { mkdir -p "$CLAUDE_PLUGIN_DATA" && printf '%s\n' "$VERSION" > "$CLAUDE_PLUGIN_DATA/last-version"; } 2>/dev/null || ONCE=""
  fi
fi
MSG=""
[ "$SOURCE" = startup ] && [ "$SHOW_STATUS" = true ] && MSG="$STATUS_LINE"
[ -n "$ONCE" ] && MSG="${MSG:+$MSG. }$ONCE"
[ -n "$NOTICE" ] && MSG="${MSG:+$MSG. }$NOTICE"
[ -z "$CTX" ] && [ -z "$MSG" ] && exit 0
OUT="{"
[ -n "$CTX" ] && OUT="$OUT\"hookSpecificOutput\":{\"hookEventName\":\"SessionStart\",\"additionalContext\":\"$(printf '%s' "$CTX" | jesc)\"}"
[ -n "$CTX" ] && [ -n "$MSG" ] && OUT="$OUT,"
[ -n "$MSG" ] && OUT="$OUT\"systemMessage\":\"$(printf '%s' "$MSG" | jesc)\""
printf '%s}\n' "$OUT"
exit 0
