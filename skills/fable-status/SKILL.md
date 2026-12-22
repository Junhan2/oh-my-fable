---
name: fable-status
description: 'Show what oh-my-fable is doing right now, in one table, without changing anything. Plugin version, where the rules live, this session''s mode and why, effort and where it comes from, whether the rules file is current, and CLAUDE.md conflicts. Triggers: "/fable-status", "fable 상태", "규칙 적용됐어?", "지금 뭐가 켜져 있어", "is oh-my-fable active", "fable status", "which rules are loaded", "check the fable setup".'
allowed-tools:
  - Bash(bash "${CLAUDE_PLUGIN_ROOT}/hooks/session-start.sh" --status)
  - Bash(claude --version)
disallowed-tools: Edit, Write, NotebookEdit
---
# fable-status · what is in effect (read-only)

This skill writes nothing. It answers "is it working, and how?" in one table so the user never has to
inspect files or hook output by hand. Do not run `/fable-setup` from here; only point to it when a row says so.

## Step 1 · One batch of reads
- `bash "${CLAUDE_PLUGIN_ROOT}/hooks/session-start.sh" --status`, exactly as written, from the project root (the
  hook reads the current folder as the project; written this way it runs without a permission prompt). It computes
  everything: version, config dir, entrypoint, mode, delivery, rules file version, effort and its source, subagent
  delivery, notices.
- `claude --version`.
- The frontmatter of `./.claude/agents/*.md` and `~/.claude/agents/*.md` (or under `$CLAUDE_CONFIG_DIR`), only
  whether each file sets `effort:`.
- The CLAUDE.md files the hook checks (`~/.claude/CLAUDE.md` or `$CLAUDE_CONFIG_DIR/CLAUDE.md`, `./CLAUDE.md`,
  `./.claude/CLAUDE.md`) for conflicting rules: narration suppression ("hold findings for the final response",
  "no closing recap"), anti-formatting rules ("no bullets", "no headers"), "ask before every step".

## Step 2 · One table, in the user's language
| Row | Value | Note when it matters |
|---|---|---|
| Plugin | version from `--status`, Claude Code version | below 2.1.258: say the hook needs a newer Claude Code |
| Rules | `rules_source` in plain words: "rules file + hook", "hook only", "CLAUDE.md section", "your own rules file (hook silent)", "disabled" | show `base_file` when there is one |
| Subagents | the `subagents` line | |
| Mode | `mode` and `mode_reason`: with `(auto)`, entrypoint `sdk-*` → unattended, else `CLAUDE_JOB_DIR` set → background, else interactive | pinned modes: say "pinned in `oh-my-fable.json`". `session_attended` is shown for reference only: Claude Code sets it, but it is not documented, so the mode does not use it |
| High-goal mode | the `moonshot` line: `on` = every new session is told to load `/fable-moonshot` for any request whose result can be measured or compared (`hooks/moonshot.md`), `off` = only when the user types it or a request asks for a leap ("10,000x better") | `/fable-moonshot on` / `off` switches it |
| Effort | `effort` and `effort_source` (live = this session's level, read from the session itself, exact; env = `CLAUDE_CODE_EFFORT_LEVEL`, shown only when the live level is not available). The hook no longer guesses the level from the settings file | Opus 5.6, Sonnet 5.6, Fable 5.2, Opus 5.5, Sonnet 5.5 and Haiku 5.5 default to `medium` in Claude Code and ignore a top-level `effortLevel` in user settings; a level saved for a 5.5 model does not carry over to 5.6. Raise per session with `/effort high` then `s`, or Shift+Up (2.1.354). Fable 5.1 and the other models default to `high`. At `xhigh`/`max` the hook adds block N (stop once the checks pass, no self-started review rounds) at the first tool call at that level, once per context |
| Subagents' effort | note only: an agent file's `effort:` wins; without it, a subagent on this session's model inherits this session's effort, one on a different model uses that model's saved level or its default (Claude Code 2.1.317+), and `CLAUDE_CODE_SUBAGENT_EFFORT` (2.1.316+) sets the level when nothing else names one | show when an agent file from Step 1 has no `effort:`, with the file names |
| CLAUDE.md section | only when `rules_source` is `claude-md`: current, or older than the plugin's text (the `notice` line says so) | older → "run `/fable-setup claude-md`" |
| Rules file | `rules_file_version` vs `plugin_rules_version` | lower → "run `/fable-setup refresh`"; higher → "this session runs an older plugin; start a new session, after updating the plugin if needed (no refresh)" |
| CLAUDE.md conflicts | count, then one line per conflict with the file and the suggested replacement | none → "none" |
| Notice | the `notice` line when it is not `(none)` | |

Then close with exactly one line, translated: "Nothing was changed. `/fable-setup` changes settings,
`/fable <request>` improves a single request."

One status line: DONE (or DONE_WITH_CONCERNS when a row needs action).
