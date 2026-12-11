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
# expect LABEL OUTPUT has|lacks TEXT, or expect LABEL OUTPUT empty
expect() {
  local ok=false
  case "$3" in
    empty) [ -z "$2" ] && ok=true;;
    has) case "$2" in *"$4"*) ok=true;; esac;;
    lacks) case "$2" in *"$4"*) ;; *) ok=true;; esac;;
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

printf '%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
