#!/usr/bin/env bash
# oh-my-fable hook. Three events, one script:
#   SessionStart    · the always-on working rules for the main session (plus a one-line status for the user)
#   SubagentStart   · a short version of the rules for subagents spawned with the Agent tool (forks skipped), also
#                     sent at the SessionStart a subagent runs after it compacts
#   PostToolUse     · (--post-tool-use) block N once per context, at the first tool call that runs at xhigh or max
#                     (the live level, however it was set: saved, --effort, /effort or a model switch)
#   --status      · print what is in effect (used by /fable-status); writes nothing
#   --moonshot on|off · switch high-goal mode for every session (used by /fable-moonshot); writes the global config file
# For the user (never Claude's context), on a new session: the status line (plugin option status_line, on by default),
# one welcome line on the first session after install, one line saying what changed on the first session after an
# update, and a notice when a copy of the rules (rules file or CLAUDE.md section) is older than this plugin's text.
#
# Config (optional). Global: $CLAUDE_CONFIG_DIR/oh-my-fable.json (default ~/.claude)  Project: $CLAUDE_PROJECT_DIR/.claude/oh-my-fable.json
#   {"enabled": true, "mode": "auto" | "interactive" | "unattended", "delivery": "hook" | "rules-file" | "claude-md", "moonshot": false}
# mode "auto" (default): unattended when Claude Code was started through the SDK or headless mode
# (CLAUDE_CODE_ENTRYPOINT is sdk-cli, sdk-ts, or sdk-py; `claude -p`, Agent SDK apps, and agent harnesses set
# this); otherwise background when CLAUDE_JOB_DIR is set ("Set by Claude Code in each background session", env-vars
# doc; seen in the SessionStart hook on 2.1.345); interactive otherwise (terminal, IDE). The SessionStart hook input
# carries no permission mode and not always the model, so these two variables are the only per-session signals.
# CLAUDE_CODE_SESSION_ATTENDED is not documented, so --status only shows it.
# Merge rule: a project file may only turn the plugin OFF ("enabled": false). "mode", "delivery" and "moonshot" are read
# from the global file only, so a cloned repository cannot switch an agent to unattended or high-goal mode.
# Defaults: enabled, auto, hook, high-goal mode off.
# High-goal mode ("moonshot": true): the main session also gets moonshot.md, under every delivery, since no rules file or
# CLAUDE.md section carries it. Subagents do not: the lead passes the target on in its brief when it matters.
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
# Effort: at the first tool call that runs at xhigh or max, the PostToolUse hook adds effort-high.md (block N, from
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
# --moonshot on|off: set the "moonshot" key of the global config file and keep everything else in it. A file that holds no
# JSON object is left alone.
if [ "${1:-}" = "--moonshot" ]; then
  case "${2:-}" in on) new='"moonshot": true';; off) new='"moonshot": false';; *) echo "usage: session-start.sh --moonshot on|off" >&2; exit 2;; esac
  t='{}'; [ -s "$GLOBAL" ] && t="$(<"$GLOBAL")"
  case "$t" in *"{"*"}"*) ;; *) echo "not changed: $GLOBAL holds no JSON object" >&2; exit 1;; esac
  re='"moonshot"[[:space:]]*:[[:space:]]*(true|false)'
  if [[ $t =~ $re ]]; then old="${BASH_REMATCH[0]}"; t="${t/"$old"/$new}"
  else rest="${t#*"{"}"; sep=', '; re='^[[:space:]]*[}]'; [[ $rest =~ $re ]] && sep=''; t="{$new$sep$rest"; fi
  { mkdir -p "$CFG" && printf '%s\n' "$t" > "$GLOBAL"; } 2>/dev/null || { echo "not changed: cannot write $GLOBAL" >&2; exit 1; }
  echo "moonshot: $2 ($GLOBAL)"; exit 0
fi
# The plugin's data folder (CLAUDE_PLUGIN_DATA, kept across updates) is used only when its name carries the plugin's
# id; a path without it was inherited from another plugin's process and is not ours to write to. NMARK records that
# block N is in this session's context, so PostToolUse adds it once. Hook processes get the session id in
# CLAUDE_CODE_SESSION_ID (env-vars doc: it "matches the session_id field in the hook JSON input").
case "${CLAUDE_PLUGIN_DATA:-}" in *oh-my-fable*) OURS=true;; *) OURS=false;; esac
SID="${CLAUDE_CODE_SESSION_ID:-}"; SID="${SID//[^A-Za-z0-9-]/}"
NMARK="${CLAUDE_PLUGIN_DATA:-}/effort-n/$SID"
# PostToolUse runs on every tool call, so it leaves at once, before reading its input, unless the live level is xhigh
# or max and N is not in this context yet. Claude Code sets CLAUDE_EFFORT for this event, and the input's effort.level
# too (hooks doc, common input fields; both seen 2026-12-11 on 2.1.345); when the variable is empty the input decides,
# below. Leaving without reading the input is safe: a hook that never read a 360 KB tool result ran clean (same day).
POST_TOOL=false
if [ "${1:-}" = "--post-tool-use" ]; then
  POST_TOOL=true
  case "${CLAUDE_EFFORT:-}" in xhigh|max|"") ;; *) exit 0;; esac
  # without the data folder the hook cannot remember adding N, so it adds nothing rather than repeat N on every call
  [ "$OURS" = true ] || exit 0
  [ -n "$SID" ] && [ -f "$NMARK" ] && exit 0
fi

# hook input (JSON on stdin); empty when run by hand or with --status
IN=""
if [ "$STATUS" = false ] && [ ! -t 0 ]; then IN="$(cat 2>/dev/null || true)"; fi
# jset VAR KEY: the first "KEY": "value" of the input into VAR, with bash's own matching. A pipeline of small tools per
# field made a session start take about a second on Windows, where every new process is slow (measured on a GitHub
# runner, 2026-12-11).
jset() {
  local re="\"$2\"[[:space:]]*:[[:space:]]*\"([^\"]*)\""
  if [[ $IN =~ $re ]]; then printf -v "$1" '%s' "${BASH_REMATCH[1]}"; else printf -v "$1" '%s' ''; fi
}
jset EVENT hook_event_name; jset SOURCE source; jset AGENT agent_type; jset AGENT_ID agent_id
if [ -z "$SID" ]; then jset SID session_id; SID="${SID//[^A-Za-z0-9-]/}"; NMARK="${CLAUDE_PLUGIN_DATA:-}/effort-n/$SID"; fi
# a fork inherits the whole conversation, these rules included (sub-agents doc): nothing to add, so stop before any work
[ "$EVENT" = SubagentStart ] && [ "$AGENT" = fork ] && exit 0
if [ "$POST_TOOL" = true ]; then
  LIVE="${CLAUDE_EFFORT:-}"
  if [ -z "$LIVE" ]; then
    re='"effort"[[:space:]]*:[[:space:]]*\{[^}]*"level"[[:space:]]*:[[:space:]]*"([a-z]+)"'
    [[ $IN =~ $re ]] && LIVE="${BASH_REMATCH[1]}"
  fi
  case "$LIVE" in xhigh|max) ;; *) exit 0;; esac
  # inside a subagent (agent_id set) the level is the subagent's own, and N is for the main session
  { [ -n "$SID" ] && [ ! -f "$NMARK" ] && [ -z "$AGENT_ID" ]; } || exit 0
fi
# SessionStart inside a subagent that compacted carries agent_id and agent_type (changelog 2.1.323). agent_id alone can
# also mark an in-process teammate, and agent_type alone a main session started with --agent (hooks doc, common input
# fields), so it takes both.
SUBAGENT=false
[ "$EVENT" = SubagentStart ] && SUBAGENT=true
[ "$EVENT" = SessionStart ] && [ -n "$AGENT" ] && [ -n "$AGENT_ID" ] && SUBAGENT=true

# fval FILE KEY: a JSON string or bool value from a small config file into VAL; empty if the file or key is absent
fval() {
  VAL=""; [ -f "$1" ] || return 0
  local t re="\"$2\"[[:space:]]*:[[:space:]]*\"?([A-Za-z-]*)"
  t="$(<"$1")"; [[ $t =~ $re ]] && VAL="${BASH_REMATCH[1]}"; return 0
}
# jesc TEXT: JSON string escaping (backslash, quote, tab, newline) into JESC, in bash itself. Carriage returns are
# dropped: a CRLF checkout of the text files (Git for Windows' default) must not put raw control characters in the JSON.
jesc() {
  local s=$1
  s=${s//\\/\\\\}; s=${s//\"/\\\"}; s=${s//$'\t'/\\t}; s=${s//$'\r'/}; s=${s//$'\n'/\\n}
  JESC=$s
}
# rd FILE: a text file into TXT, without carriage returns and without trailing newlines
rd() { TXT="$(<"$1")"; TXT="${TXT//$'\r'/}"; while [ "${TXT%$'\n'}" != "$TXT" ]; do TXT="${TXT%$'\n'}"; done; }
VERSION=""; t="$(<"$HERE/../.claude-plugin/plugin.json")"; re='"version"[[:space:]]*:[[:space:]]*"([^"]*)"'
[[ $t =~ $re ]] && VERSION="${BASH_REMATCH[1]}"

ENABLED=true; MODE=auto; DELIVERY=hook
fval "$GLOBAL" enabled; [ "$VAL" = false ] && ENABLED=false
fval "$LOCAL" enabled; [ "$VAL" = false ] && ENABLED=false
fval "$GLOBAL" mode; case "$VAL" in interactive|unattended) MODE="$VAL";; esac
AUTO=""; MODE_WHY="pinned in $GLOBAL"
if [ "$MODE" = auto ]; then
  AUTO=" (auto)"
  case "${CLAUDE_CODE_ENTRYPOINT:-}" in
    sdk-cli|sdk-ts|sdk-py) MODE=unattended; MODE_WHY="entrypoint $CLAUDE_CODE_ENTRYPOINT";;
    *) if [ -n "${CLAUDE_JOB_DIR:-}" ]; then MODE=background; MODE_WHY="CLAUDE_JOB_DIR is set"
       else MODE=interactive; MODE_WHY="entrypoint ${CLAUDE_CODE_ENTRYPOINT:-(none)}, no CLAUDE_JOB_DIR"; fi;;
  esac
fi
fval "$GLOBAL" delivery; [ -n "$VAL" ] && DELIVERY="$VAL"
MOONSHOT=off; fval "$GLOBAL" moonshot; [ "$VAL" = true ] && MOONSHOT=on

# Where do the base rules come from? STATE: disabled | claude-md | rules-file | user-rules | hook-only
STATE=hook-only; BASE=""; RULES_V=""; RULES_TEXT=""; PLUGIN_V=""; vre='oh-my-fable:rules v([0-9]+)'
t="$(<"$HERE/rules-file.md")"; [[ $t =~ $vre ]] && PLUGIN_V="${BASH_REMATCH[1]}"
for f in "$CFG/CLAUDE.md" "$PROJ/CLAUDE.md" "$PROJ/.claude/CLAUDE.md"; do
  [ -f "$f" ] && grep -q 'oh-my-fable:start' "$f" && { STATE=claude-md; BASE="$f"; break; }
done
if [ "$STATE" = hook-only ]; then
  for f in "$PROJ/.claude/rules/oh-my-fable.md" "$CFG/rules/oh-my-fable.md"; do
    [ -f "$f" ] || continue
    BASE="$f"
    RULES_TEXT="$(<"$f")"; [[ $RULES_TEXT =~ $vre ]] && RULES_V="${BASH_REMATCH[1]}"
    if [ -n "$RULES_V" ]; then STATE=rules-file; else STATE=user-rules; fi
    break
  done
fi
[ "$STATE" = hook-only ] && [ "$DELIVERY" = claude-md ] && STATE=claude-md   # config says CLAUDE.md, section not found yet
[ "$ENABLED" = true ] || STATE=disabled

# Effort is not read at session start any more. Up to 2.9.0's first draft the hook resolved it from the user settings
# file and a table of model defaults, to show it in the status line and to add block N at SessionStart. That guess was
# wrong whenever the level came from somewhere else, three times on 2026-12-11: --effort max shown as medium,
# --effort low shown as "xhigh (saved)" under Claude Code's own "low effort" header (with N added to a low-effort
# session), and a model switch said to run at xhigh while the requests went out at max. The live level is exact where
# it matters: Claude Code gives it to PostToolUse, which adds N once per context (above and below). So the hook reads
# no settings file, and no model table needs a new line when a model ships.
P2=$'\n\n'
# block N with a one-line lead-in: $1 states the level
high_paragraph() { rd "$HERE/effort-high.md"; printf '%s' "$1; the user's standing rule for that level follows.$P2$TXT"; }
# Claim the marker: fails when it is already there (noclobber creates the file or fails, in one step) or cannot be
# written. Parallel tool calls run their PostToolUse hooks at the same time, and only one of them may add N.
n_claim() { mkdir -p "${NMARK%/*}" 2>/dev/null && ( set -C; : > "$NMARK" ) 2>/dev/null; }

case "$STATE" in
  claude-md)  HOW="CLAUDE.md section; hook silent";;
  rules-file) HOW="rules file v$RULES_V + hook";;
  user-rules) HOW="user-managed rules file; hook silent";;
  hook-only)  HOW="hook only";;
  disabled)   HOW="disabled by config";;
esac
STATUS_LINE="oh-my-fable ${VERSION:-?} · mode $MODE$AUTO · rules: $HOW"
[ "$MOONSHOT" = on ] && [ "$STATE" != disabled ] && STATUS_LINE="$STATUS_LINE · high-goal mode on"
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
  # run by the Bash tool inside a session, CLAUDE_EFFORT is that session's live level
  if [ -n "${CLAUDE_EFFORT:-}" ]; then EFFORT="$CLAUDE_EFFORT"; SRC=live
  elif [ -n "${CLAUDE_CODE_EFFORT_LEVEL:-}" ]; then EFFORT="$CLAUDE_CODE_EFFORT_LEVEL"; SRC=env
  else EFFORT="(not known outside a session; /effort shows it)"; SRC="(n/a)"; fi
  printf 'plugin_version: %s\nconfig_dir: %s\nproject_dir: %s\nentrypoint: %s\nenabled: %s\nmode: %s%s\nmode_reason: %s\njob_dir: %s\nsession_attended: %s\nmoonshot: %s\ndelivery_config: %s\nrules_source: %s\nbase_file: %s\nrules_file_version: %s\nplugin_rules_version: %s\neffort: %s\neffort_source: %s\nsubagents: %s\nnotice: %s\n' \
    "${VERSION:-?}" "$CFG" "$PROJ" "${CLAUDE_CODE_ENTRYPOINT:-(none)}" "$ENABLED" "$MODE" "$AUTO" "$MODE_WHY" "${JOB:-(not set)}" \
    "${CLAUDE_CODE_SESSION_ATTENDED:-(not set)} (reference only: not documented, not used for the mode)" "$MOONSHOT" "$DELIVERY" "$STATE" "${BASE:-(none)}" "${RULES_V:-(n/a)}" "${PLUGIN_V:-?}" "$EFFORT" "${SRC:-(n/a)}" "$SUB" "${NOTICE:-(none)}"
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
  rd "$HERE/subagent.md"; jesc "$TXT"
  printf '{"hookSpecificOutput":{"hookEventName":"%s","additionalContext":"%s"}}\n' "$EVENT" "$JESC"
  exit 0
fi

# ---------- PostToolUse (--post-tool-use) ----------
# Reached only at xhigh or max, outside subagents, while this context holds no N (checks at the top), and only where
# the hook delivers rules. The marker is claimed first: when it cannot be written, or another hook of the same batch
# of tool calls already has it, nothing is added. This also covers a model switch: up to 2.9.0's first draft a
# PostModelSwitch hook guessed the new model's level from the settings file, which named xhigh in a session that ran
# at max (seen 2026-12-11); the live level at the next tool call is exact.
if [ "$POST_TOOL" = true ]; then
  case "$STATE" in rules-file|hook-only) ;; *) exit 0;; esac
  n_claim || exit 0
  jesc "$(high_paragraph "Effort for this session is now $LIVE")"
  printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$JESC"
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
U_TEXT=""; [ "$MODE" = interactive ] || { rd "$HERE/autonomy-unattended.md"; U_TEXT="$TXT"; }
[ "$MODE" = background ] && U_TEXT="${U_TEXT/"$U_SENT"/$BG_SENT}"
UNATTENDED="$MODE_LEAD$P2$U_TEXT"
# Block E (progress updates) per mode: the plan sentence and the update sentence of the Opus 5.6 and Sonnet 5.6 guides,
# then the recap sentence of the Fable guides. Someone follows an interactive session: all three. Someone may look in on
# a background session: updates and recap. Nobody reads along in an unattended one: the recap alone.
rd "$HERE/always-on.md"; ALWAYS="$TXT"
E_FULL=""; re=$'(^|\n)(Before you start, tell the user[^\n]*)'; [[ $ALWAYS =~ $re ]] && E_FULL="${BASH_REMATCH[2]}"
E_RECAP="Close with a short recap${E_FULL#*"Close with a short recap"}"
case "$MODE" in
  interactive) E_MODE="$E_FULL";;
  background)  E_MODE="While you work, ${E_FULL#*"While you work, "}";;
  *)           E_MODE="$E_RECAP";;
esac
CTX=""
case "$STATE" in
  claude-md|user-rules) ;;
  rules-file)   # the base rules come from the rules file; add only what depends on this session
    # a rules file written by 2.8.0 or earlier (v3) still holds the full block E: add no second copy
    case "$RULES_TEXT" in *'Close with a short recap'*) E_MODE="";; esac
    EXTRA=""
    if [ "$MODE" = interactive ]; then
      [ -n "$E_MODE" ] && EXTRA="The user's standing rule for progress updates follows.$P2$E_MODE"
    else
      EXTRA="$UNATTENDED"; [ -n "$E_MODE" ] && EXTRA="$EXTRA$P2$E_MODE"
    fi
    [ -n "$EXTRA" ] && CTX="# Working rules (oh-my-fable), this session$P2$EXTRA";;
  hook-only)
    BODY="$ALWAYS"
    [ "$MODE" = interactive ] || BODY="${BODY/"$E_FULL"/$E_MODE}"
    HEAD="${BODY%%$'\n'*}"; REST="${BODY#*$'\n'}"
    CTX="The user installed oh-my-fable; these are the user's standing working rules.$P2$HEAD"
    [ "$MODE" = interactive ] || CTX="$CTX$P2$UNATTENDED"
    CTX="$CTX"$'\n'"$REST";;
esac
if [ "$MOONSHOT" = on ]; then   # the user's own switch, so it applies under every delivery
  rd "$HERE/moonshot.md"
  [ -n "$CTX" ] || CTX="# Working rules (oh-my-fable), this session"
  CTX="$CTX${P2}The user keeps high-goal mode (/fable-moonshot) on for every session; the user's standing rules for it follow.$P2$TXT"
fi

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
# A new context (startup, /clear, compaction) holds no block N: clear the marker, so the next tool call at xhigh or max
# adds it again. Markers older than a week are removed at startup.
if [ "$OURS" = true ] && [ -n "$SID" ]; then
  [ -f "$NMARK" ] && rm -f "$NMARK" 2>/dev/null
  [ "$SOURCE" = startup ] && [ -d "${NMARK%/*}" ] && find "${NMARK%/*}" -type f -mtime +7 -exec rm -f {} + 2>/dev/null
fi
if [ "$SOURCE" = startup ] && [ "$OURS" = true ] && [ -n "$VERSION" ]; then
  SEEN=""; [ -f "$CLAUDE_PLUGIN_DATA/last-version" ] && { read -r SEEN < "$CLAUDE_PLUGIN_DATA/last-version" || true; SEEN="${SEEN//[^0-9.]/}"; }
  if [ "$SEEN" != "$VERSION" ]; then
    NEWS=""; while IFS= read -r line || [ -n "$line" ]; do
      case "$line" in "$VERSION: "*) NEWS="${line#"$VERSION: "}"; NEWS="${NEWS%$'\r'}"; break;; esac
    done < "$HERE/whats-new.txt"
    if [ -z "$SEEN" ]; then ONCE="oh-my-fable is on: the working rules load by themselves. Put /fable before a vague request to sharpen it; /fable-status shows what is in effect."
    else ONCE="oh-my-fable updated from $SEEN to $VERSION."; [ -n "$NEWS" ] && ONCE="$ONCE New in $VERSION: $NEWS"; fi
    { mkdir -p "$CLAUDE_PLUGIN_DATA" && printf '%s\n' "$VERSION" > "$CLAUDE_PLUGIN_DATA/last-version"; } 2>/dev/null || ONCE=""
  fi
fi
MSG=""
[ "$SOURCE" = startup ] && [ "$SHOW_STATUS" = true ] && MSG="$STATUS_LINE"
[ -n "$ONCE" ] && MSG="${MSG:+$MSG. }$ONCE"
[ -n "$NOTICE" ] && MSG="${MSG:+$MSG. }$NOTICE"
[ -z "$CTX" ] && [ -z "$MSG" ] && exit 0
OUT="{"
if [ -n "$CTX" ]; then jesc "$CTX"; OUT="$OUT\"hookSpecificOutput\":{\"hookEventName\":\"SessionStart\",\"additionalContext\":\"$JESC\"}"; fi
[ -n "$CTX" ] && [ -n "$MSG" ] && OUT="$OUT,"
if [ -n "$MSG" ]; then jesc "$MSG"; OUT="$OUT\"systemMessage\":\"$JESC\""; fi
printf '%s}\n' "$OUT"
exit 0
