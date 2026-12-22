#!/usr/bin/env bash
# Runs the hook on fake hook inputs and checks what it adds to Claude's context. Each run starts from an empty
# environment, so variables of the session running the test (CLAUDE_JOB_DIR, CLAUDE_EFFORT, ...) do not leak in.
# Run before a release: bash tests/hook-input.sh
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
pass=0; fail=0

# setup DELIVERY: an empty config folder (hook-only) or one holding the plugin's rules file (rules-file)
setup() {
  rm -rf "$TMP/cfg" "$TMP/proj" "$TMP/data-oh-my-fable"; mkdir -p "$TMP/cfg/rules" "$TMP/proj"
  [ "$1" = rules-file ] && cp "$ROOT/hooks/rules-file.md" "$TMP/cfg/rules/oh-my-fable.md"
  return 0
}
# run JSON [VAR=value ...]: the hook with only the given variables set, the JSON on stdin
run() {
  local input="$1"; shift
  printf '%s' "$input" | env -i HOME="$HOME" PATH="$PATH" CLAUDE_CONFIG_DIR="$TMP/cfg" CLAUDE_PROJECT_DIR="$TMP/proj" \
    CLAUDE_PLUGIN_DATA="$TMP/data-oh-my-fable" "$@" bash "$ROOT/hooks/session-start.sh"
}
# expect LABEL OUTPUT has|lacks|is TEXT, or expect LABEL OUTPUT empty
expect() {
  local ok=false
  case "$3" in
    empty) [ -z "$2" ] && ok=true;;
    has) case "$2" in *"$4"*) ok=true;; esac;;
    lacks) case "$2" in *"$4"*) ;; *) ok=true;; esac;;
    is) [ "$2" = "$4" ] && ok=true;;
  esac
  if [ "$ok" = true ]; then pass=$((pass+1)); printf 'ok    %s\n' "$1"
  else fail=$((fail+1)); printf 'FAIL  %s (%s %s)\n      got: %.300s\n' "$1" "$3" "${4:-}" "$2"; fi
}
SUB='You are a subagent.'
MAIN="The user installed oh-my-fable"

# ---- subagents
setup rules-file
out="$(run '{"hook_event_name":"SubagentStart","agent_id":"a1","agent_type":"web-fetch"}')"
expect "web-fetch subagent gets the short rules (rules file)" "$out" has "$SUB"
out="$(run '{"hook_event_name":"SubagentStart","agent_id":"a1","agent_type":"general-purpose"}')"
expect "regular subagent gets nothing from the hook (rules file)" "$out" empty
out="$(run '{"hook_event_name":"SessionStart","source":"compact","agent_id":"a1","agent_type":"Explore"}')"
expect "compacted Explore subagent gets the short rules (rules file)" "$out" has "$SUB"
out="$(run '{"hook_event_name":"SessionStart","source":"compact","agent_id":"a1","agent_type":"general-purpose"}')"
expect "compacted regular subagent gets nothing (rules file)" "$out" empty
setup hook-only
out="$(run '{"hook_event_name":"SessionStart","source":"compact","agent_id":"a1","agent_type":"general-purpose"}')"
expect "compacted subagent gets the short rules (hook only)" "$out" has "$SUB"
expect "compacted subagent does not get the main rules" "$out" lacks "$MAIN"
expect "compacted subagent's output is a SessionStart output" "$out" has '"hookEventName":"SessionStart"'
out="$(run '{"hook_event_name":"SessionStart","source":"compact","agent_type":"reviewer"}')"
expect "main session started with --agent still gets the main rules" "$out" has "$MAIN"
out="$(run '{"hook_event_name":"SessionStart","source":"compact","agent_id":"a1"}')"
expect "agent_id without agent_type (in-process teammate) still gets the main rules" "$out" has "$MAIN"

# ---- modes: block E and the unattended paragraphs per session
E_OPEN="Before you start, tell the user in a sentence or two what you plan to do."
E_UPDATES="While you work, give the user a short update alongside your next tool call"
E_RECAP="Close with a short recap that stands on its own"
U_SENT="The user is not watching in real time"
BG_SENT="This session runs as a background job. The user may check in"
START='{"hook_event_name":"SessionStart","source":"startup"}'
setup hook-only
out="$(run "$START" CLAUDE_CODE_ENTRYPOINT=cli)"
expect "terminal session gets the full block E" "$out" has "$E_OPEN $E_UPDATES"
expect "terminal session gets no unattended paragraphs" "$out" lacks "You are operating autonomously"
out="$(run "$START" CLAUDE_CODE_ENTRYPOINT=cli CLAUDE_JOB_DIR=/tmp/job)"
expect "background session gets the background sentence" "$out" has "$BG_SENT"
expect "background session does not get the 'not watching' sentence" "$out" lacks "$U_SENT"
expect "background session keeps the rest of the unattended paragraphs" "$out" has "You may meet ordinary obstacles"
expect "background session gets the updates sentence" "$out" has "$E_UPDATES"
expect "background session gets the recap sentence" "$out" has "$E_RECAP"
expect "background session gets no plan-first sentence" "$out" lacks "$E_OPEN"
out="$(run "$START" CLAUDE_CODE_ENTRYPOINT=sdk-cli CLAUDE_JOB_DIR=/tmp/job)"
expect "headless entrypoint wins over CLAUDE_JOB_DIR" "$out" has "$U_SENT"
expect "unattended session gets the recap sentence" "$out" has "$E_RECAP"
expect "unattended session gets no plan-first sentence" "$out" lacks "$E_OPEN"
expect "unattended session gets no updates sentence" "$out" lacks "$E_UPDATES"
printf '{"mode": "interactive"}' > "$TMP/cfg/oh-my-fable.json"
out="$(run "$START" CLAUDE_CODE_ENTRYPOINT=cli CLAUDE_JOB_DIR=/tmp/job)"
expect "pinned interactive mode wins over CLAUDE_JOB_DIR" "$out" has "$E_OPEN"
out="$(printf '' | env -i HOME="$HOME" PATH="$PATH" CLAUDE_CONFIG_DIR="$TMP/cfg" CLAUDE_PROJECT_DIR="$TMP/proj" \
  CLAUDE_JOB_DIR=/tmp/job bash "$ROOT/hooks/session-start.sh" --status)"
expect "--status names a pinned mode's source" "$out" has "mode_reason: pinned in"
setup hook-only
out="$(printf '' | env -i HOME="$HOME" PATH="$PATH" CLAUDE_CONFIG_DIR="$TMP/cfg" CLAUDE_PROJECT_DIR="$TMP/proj" \
  CLAUDE_JOB_DIR=/tmp/job bash "$ROOT/hooks/session-start.sh" --status)"
expect "--status shows background mode" "$out" has "mode: background (auto)"
expect "--status gives the reason" "$out" has "mode_reason: CLAUDE_JOB_DIR is set"
setup rules-file
out="$(run "$START" CLAUDE_CODE_ENTRYPOINT=cli)"
expect "rules file v4, terminal: the hook adds the full block E" "$out" has "$E_OPEN"
out="$(run "$START" CLAUDE_CODE_ENTRYPOINT=cli CLAUDE_JOB_DIR=/tmp/job)"
expect "rules file v4, background: the background sentence" "$out" has "$BG_SENT"
expect "rules file v4, background: the updates sentence" "$out" has "$E_UPDATES"
# a rules file written by 2.8.0 (v3) still holds the full block E
{ sed 's/oh-my-fable:rules v4/oh-my-fable:rules v3/' "$ROOT/hooks/rules-file.md"; printf '\n'; grep "^$E_OPEN" "$ROOT/hooks/always-on.md"; } > "$TMP/cfg/rules/oh-my-fable.md"
out="$(run "$START" CLAUDE_CODE_ENTRYPOINT=cli CLAUDE_JOB_DIR=/tmp/job)"
expect "rules file v3, background: no second block E" "$out" lacks "$E_RECAP"
expect "rules file v3: the notice to refresh it" "$out" has "Run /fable-setup refresh"

# ---- high-goal mode (/fable-moonshot on): the switch, and what a session gets
MOON_TEXT="Treat a request as a high goal whenever its result can be measured or compared"
moonshot() {   # moonshot on|off: the command the skill runs
  env -i HOME="$HOME" PATH="$PATH" CLAUDE_CONFIG_DIR="$TMP/cfg" bash "$ROOT/hooks/session-start.sh" --moonshot "$1" 2>&1
}
setup hook-only
expect "high-goal mode is off by default" "$(run "$START" CLAUDE_CODE_ENTRYPOINT=cli)" lacks "$MOON_TEXT"
expect "the switch says what it did" "$(moonshot on)" has "moonshot: on"
expect "the switch creates the config file" "$(cat "$TMP/cfg/oh-my-fable.json")" is '{"moonshot": true}'
out="$(run "$START" CLAUDE_CODE_ENTRYPOINT=cli)"
expect "on: a new session gets the high-goal rules" "$out" has "$MOON_TEXT"
expect "on: and still gets the base rules" "$out" has "$MAIN"
expect "on: the status line says so" "$out" has "high-goal mode on"
out="$(run '{"hook_event_name":"SubagentStart","agent_id":"a1","agent_type":"general-purpose"}')"
expect "on: subagents do not get them" "$out" lacks "$MOON_TEXT"
printf '{\n  "enabled": true,\n  "mode": "interactive"\n}\n' > "$TMP/cfg/oh-my-fable.json"
moonshot on >/dev/null; moonshot off >/dev/null; moonshot on >/dev/null
out="$(cat "$TMP/cfg/oh-my-fable.json")"
expect "the switch keeps the other keys" "$out" has '"mode": "interactive"'
expect "the switch writes its key once" "$(printf '%s' "$out" | grep -o moonshot | grep -c .)" is 1
if command -v jq >/dev/null 2>&1; then
  expect "the config file stays valid JSON" "$(jq -c . "$TMP/cfg/oh-my-fable.json" | tr -d '\r')" is '{"moonshot":true,"enabled":true,"mode":"interactive"}'
fi
moonshot off >/dev/null
expect "off: nothing is added" "$(run "$START" CLAUDE_CODE_ENTRYPOINT=cli)" lacks "$MOON_TEXT"
printf 'not json' > "$TMP/cfg/oh-my-fable.json"
expect "a file that is not JSON is left alone" "$(moonshot on)" has "not changed"
expect "and keeps its text" "$(cat "$TMP/cfg/oh-my-fable.json")" is "not json"
setup hook-only
mkdir -p "$TMP/proj/.claude"; printf '{"moonshot": true}' > "$TMP/proj/.claude/oh-my-fable.json"
expect "a project file cannot switch it on" "$(run "$START" CLAUDE_CODE_ENTRYPOINT=cli)" lacks "$MOON_TEXT"
setup rules-file
moonshot on >/dev/null
out="$(run "$START" CLAUDE_CODE_ENTRYPOINT=cli)"
expect "on, rules file: the hook adds the high-goal rules" "$out" has "$MOON_TEXT"
setup hook-only
printf '# my own rules\n' > "$TMP/cfg/rules/oh-my-fable.md"; moonshot on >/dev/null
out="$(run "$START" CLAUDE_CODE_ENTRYPOINT=cli)"
expect "on, a user-managed rules file: only the high-goal rules" "$out" has "$MOON_TEXT"
expect "and no base rules" "$out" lacks "Deliver what was asked"
printf '{"moonshot": true, "enabled": false}' > "$TMP/cfg/oh-my-fable.json"
expect "a disabled plugin adds nothing" "$(run "$START" CLAUDE_CODE_ENTRYPOINT=cli)" empty

# ---- the one-time line for the user: a welcome on a first install, the news only after an update
setup hook-only
out="$(run "$START" CLAUDE_CODE_ENTRYPOINT=cli)"
expect "first install: the welcome line" "$out" has "oh-my-fable is on"
expect "first install: no update news" "$out" lacks "New in"
setup hook-only
mkdir -p "$TMP/data-oh-my-fable" && echo 2.8.0 > "$TMP/data-oh-my-fable/last-version"
out="$(run "$START" CLAUDE_CODE_ENTRYPOINT=cli)"
expect "after an update: says so, with the news" "$out" has "updated from 2.8.0 to"
expect "after an update: the news line" "$out" has "New in"

# ---- effort raised mid-session: block N once per context, through PostToolUse
N_NOW="Effort for this session is now"
runp() {   # like run, with the --post-tool-use argument the PostToolUse hook passes
  local input="$1"; shift
  printf '%s' "$input" | env -i HOME="$HOME" PATH="$PATH" CLAUDE_CONFIG_DIR="$TMP/cfg" CLAUDE_PROJECT_DIR="$TMP/proj" \
    CLAUDE_PLUGIN_DATA="$TMP/data-oh-my-fable" "$@" bash "$ROOT/hooks/session-start.sh" --post-tool-use
}
TOOL='{"hook_event_name":"PostToolUse","session_id":"s1","tool_name":"Bash"}'
setup hook-only
out="$(runp "$TOOL" CLAUDE_EFFORT=high)"
expect "PostToolUse at high adds nothing" "$out" empty
out="$(runp "$TOOL" CLAUDE_EFFORT=max)"
expect "PostToolUse at max adds block N" "$out" has "$N_NOW max"
expect "PostToolUse output names its event" "$out" has '"hookEventName":"PostToolUse"'
out="$(runp "$TOOL" CLAUDE_EFFORT=max)"
expect "PostToolUse adds block N only once per context" "$out" empty
out="$(runp '{"hook_event_name":"PostToolUse","session_id":"s2","effort":{"level":"xhigh"}}')"
expect "without CLAUDE_EFFORT the input's effort.level decides" "$out" has "$N_NOW xhigh"
out="$(runp '{"hook_event_name":"PostToolUse","session_id":"s3","agent_id":"a1"}' CLAUDE_EFFORT=max)"
expect "a tool call inside a subagent adds nothing" "$out" empty
out="$(printf '%s' '{"hook_event_name":"PostToolUse","session_id":"s4"}' | env -i HOME="$HOME" PATH="$PATH" \
  CLAUDE_CONFIG_DIR="$TMP/cfg" CLAUDE_PROJECT_DIR="$TMP/proj" CLAUDE_PLUGIN_DATA="$TMP/other-plugin" CLAUDE_EFFORT=max \
  bash "$ROOT/hooks/session-start.sh" --post-tool-use)"
expect "without the plugin's own data folder nothing is added (it could not stop repeats)" "$out" empty
out="$(run '{"hook_event_name":"SessionStart","source":"startup","session_id":"s5"}' CLAUDE_CODE_EFFORT_LEVEL=max)"
expect "SessionStart adds no block N: the level is only known at a tool call" "$out" lacks "standing rule for that level"
expect "the status line names no effort level" "$out" lacks "· effort"
out="$(runp '{"hook_event_name":"PostToolUse","session_id":"s5"}' CLAUDE_EFFORT=max)"
expect "the first tool call at max adds block N" "$out" has "$N_NOW max"
run '{"hook_event_name":"SessionStart","source":"compact","session_id":"s5"}' >/dev/null
out="$(runp '{"hook_event_name":"PostToolUse","session_id":"s5"}' CLAUDE_EFFORT=max)"
expect "after a compaction the next tool call adds it again" "$out" has "$N_NOW max"
out="$(runp '{"hook_event_name":"PostToolUse"}' CLAUDE_EFFORT=max CLAUDE_CODE_SESSION_ID=s7)"
expect "the session id is taken from CLAUDE_CODE_SESSION_ID" "$out" has "$N_NOW max"
out="$(runp '{"hook_event_name":"PostToolUse"}' CLAUDE_EFFORT=max CLAUDE_CODE_SESSION_ID=s7)"
expect "and the second call with that id adds nothing" "$out" empty
# parallel tool calls run PostToolUse hooks at the same time: only one of them may add N
setup hook-only
for i in 1 2 3 4 5 6 7 8; do
  runp '{"hook_event_name":"PostToolUse","session_id":"s6","tool_name":"Read"}' CLAUDE_EFFORT=max > "$TMP/par.$i" &
done
wait
expect "eight parallel tool calls add block N once" "$(cat "$TMP"/par.* | grep -c "$N_NOW")" is 1
setup hook-only
printf '# my own rules\n' > "$TMP/cfg/rules/oh-my-fable.md"
out="$(runp "$TOOL" CLAUDE_EFFORT=max)"
expect "a user-managed rules file: PostToolUse stays silent" "$out" empty

# ---- the JSON the hook prints: no raw control character, valid, and the same text as the plain output
ctrl() { printf '%s' "$1" | tr -d '\n' | LC_ALL=C grep -c '[[:cntrl:]]'; }
CLEAR='{"hook_event_name":"SessionStart","source":"clear","session_id":"j1"}'
setup hook-only
json="$(run "$CLEAR" CLAUDE_CODE_ENTRYPOINT=sdk-cli)"
sub="$(run '{"hook_event_name":"SubagentStart","agent_id":"a1","agent_type":"general-purpose"}')"
tool="$(runp '{"hook_event_name":"PostToolUse","session_id":"j1"}' CLAUDE_EFFORT=max)"
expect "SessionStart output holds no raw control character" "$(ctrl "$json")" is 0
expect "SubagentStart output holds no raw control character" "$(ctrl "$sub")" is 0
expect "PostToolUse output holds no raw control character" "$(ctrl "$tool")" is 0
if command -v jq >/dev/null 2>&1; then
  plain="$(env -i HOME="$HOME" PATH="$PATH" CLAUDE_CONFIG_DIR="$TMP/cfg" CLAUDE_PROJECT_DIR="$TMP/proj" CLAUDE_CODE_ENTRYPOINT=sdk-cli \
    bash "$ROOT/hooks/session-start.sh" </dev/null | sed '/^(oh-my-fable /,$d')"
  expect "the JSON decodes to the plain text, character for character" \
    "$(printf '%s' "$json" | jq -r '.hookSpecificOutput.additionalContext' | tr -d '\r')" is "$plain"
  expect "SubagentStart and PostToolUse outputs are valid JSON" \
    "$(printf '%s\n%s\n' "$sub" "$tool" | jq -r '.hookSpecificOutput.hookEventName' | tr -d '\r' | tr '\n' ' ')" is "SubagentStart PostToolUse "
else
  echo "skip  JSON checks that need jq"
fi
# a CRLF checkout of the text files (Git for Windows' default) must give the same output
mkdir -p "$TMP/crlf/hooks" "$TMP/crlf/.claude-plugin"
cp "$ROOT/.claude-plugin/plugin.json" "$TMP/crlf/.claude-plugin/"; cp "$ROOT/hooks/session-start.sh" "$TMP/crlf/hooks/"
for f in "$ROOT"/hooks/*.md "$ROOT"/hooks/whats-new.txt; do awk '{ sub(/\r$/, ""); printf "%s\r\n", $0 }' "$f" > "$TMP/crlf/hooks/${f##*/}"; done
crlf() {   # like run and runp, with the hook and its text files from the CRLF copy
  local input="$1"; shift
  printf '%s' "$input" | env -i HOME="$HOME" PATH="$PATH" CLAUDE_CONFIG_DIR="$TMP/cfg" CLAUDE_PROJECT_DIR="$TMP/proj" \
    CLAUDE_PLUGIN_DATA="$TMP/data-oh-my-fable" "$@"
}
expect "CRLF text files: the same SessionStart output" "$(crlf "$CLEAR" CLAUDE_CODE_ENTRYPOINT=sdk-cli bash "$TMP/crlf/hooks/session-start.sh")" is "$json"
expect "CRLF text files: the same SubagentStart output" \
  "$(crlf '{"hook_event_name":"SubagentStart","agent_id":"a1","agent_type":"general-purpose"}' bash "$TMP/crlf/hooks/session-start.sh")" is "$sub"
expect "CRLF text files: the same PostToolUse output" \
  "$(crlf '{"hook_event_name":"PostToolUse","session_id":"j2"}' CLAUDE_EFFORT=max bash "$TMP/crlf/hooks/session-start.sh" --post-tool-use)" is "$tool"

printf '%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
