---
name: fable-setup
description: 'Optional, recommended once. The plugin works with no setup (hook delivery, auto-detected mode, subagents covered). Use /fable-setup to move the base rules into a rules file (the recommended delivery, also the one for agent teams) or a CLAUDE.md section, pin interactive/unattended mode, see where effort comes from, or audit CLAUDE.md for conflicting rules. To see what is in effect, use /fable-status instead. Triggers: "/fable-setup", "fable 세팅", "환경 점검", "무인 모드로", "apply the Fable guide", "set up for a Claude model", "unattended mode", "rules file".'
allowed-tools:
  - Bash(bash "${CLAUDE_PLUGIN_ROOT}/hooks/session-start.sh" --status)
---
# fable-setup · choose delivery and mode, see where effort comes from; audit conflicts

Blocks: `${CLAUDE_PLUGIN_ROOT}/hooks/always-on.md` (+ `autonomy-unattended.md`, three paragraphs, for background and
unattended mode; and `effort-high.md`, block N, at the first tool call that runs at `xhigh` or `max`).
Guide reference: `${CLAUDE_PLUGIN_ROOT}/skills/fable/references/prompt-blocks.md`.

Three layers: per request → `/fable`; always-on rules → hook by default, this skill can move them to a
file; settings → mode, where effort comes from, and an admin checklist. Nothing here is required: the defaults work without any file.

## Arguments (skip the matching question)
`auto` (no questions, keep defaults) · `hook` (= hook only, the default) | `rules-file` (rules file + hook, recommended) | `claude-md` (delivery; `hook-only` is accepted as an alias of `hook`) ·
`auto` | `interactive` | `unattended` (mode) · `medium` | `high` (prints the `/effort` line for that level; this skill no longer writes `effortLevel`, see Step 3) · `refresh` (re-copy the rules file only, no
questions, see Step 7) · `remove` (undo everything, see Step 6). To see what is in effect without changing anything, use
`/fable-status`.

## Step 1 · Detect (one batch of reads, silent)
`./CLAUDE.md`, `./.claude/CLAUDE.md`, `~/.claude/CLAUDE.md`, `~/.claude/oh-my-fable.json`, `./.claude/oh-my-fable.json`,
`~/.claude/rules/`, `./.claude/rules/`, `claude --version`, the environment variable `CLAUDE_CODE_EFFORT_LEVEL`, and
`bash "${CLAUDE_PLUGIN_ROOT}/hooks/session-start.sh" --status`, exactly as written, from the project root (effort and its source,
rules source, mode). Never open Claude Code's settings files (`settings*.json` in any scope): they can hold secrets,
and Anthropic's prompt-audit guide says not to read them.

## Step 2 · Questions: one AskUserQuestion call with up to two questions
Bundle questions 1 and 2 into a single AskUserQuestion call (it supports several questions at once), each with
one-line options and the recommended one marked. No preamble, no explanation paragraphs. The goal is zero manual
steps for the user, so prefer asking over leaving something for them to do by hand.

1. **Where should the rules live?**
   - `Rules file + hook (recommended)` · base rules in `~/.claude/rules/oh-my-fable.md` (auto-loaded; per the docs agent teammates load it, the hook does not reach them in a verified way); the hook adds only what depends on the session (the unattended paragraphs, block N at `xhigh`/`max`) and the short version for Explore/Plan/web-fetch subagents. Claude Code's hooks doc says to prefer CLAUDE.md-style files for instructions that never change, and that hook text framed as system commands can trigger prompt-injection defenses
   - `Hook only (zero-setup default)` · nothing written; the hook carries everything for the main session and sends the short version to every subagent. Always current after a plugin update, nothing to clean up on uninstall
   - `CLAUDE.md section` · inside your CLAUDE.md, static, needs edit approval (not in auto mode)
2. **How do you mostly work?**
   - `Auto (recommended)` · detects per session: unattended for headless/SDK/agent runs, background for sessions Claude Code runs in the background (the unattended paragraphs, worded for a user who may check in), interactive in the terminal or IDE
   - `Interactive` · always as if you watch and steer
   - `Unattended` · always adds the three unattended paragraphs ("the user is not watching", the early-stop list, and the ordinary-obstacle lines), even in the terminal

Effort is not a question. Show this one line with the questions, in the user's language: "Effort is not written by
this skill. Opus 5.6, Sonnet 5.6, Fable 5.2, Opus 5.5, Sonnet 5.5 and Haiku 5.5 start at medium (their Claude Code default), Fable 5.1 and the other models at
high. To save a level for the model you are on: /effort <level> then Enter (saved per model in modelSettings); s
applies it to this session only."

Ask afterwards, only when relevant, one more call:
4. **Scope?** (only when the current directory is a git repo with its own CLAUDE.md)
   - `All projects (recommended)` · global files under `~/.claude`
   - `This project only` · files under `./.claude`
5. **Fix the conflicting rules for you?** (only when Step 4 finds conflicts; ask after showing the table)
   - `Yes, apply the suggested edits` · edits CLAUDE.md, needs approval outside auto mode
   - `No, just show me` · you edit by hand

Ask in the user's language.

## Step 3 · Apply
**Config** (always, global `~/.claude/oh-my-fable.json` or project `./.claude/oh-my-fable.json`):
```json
{"enabled": true, "mode": "auto", "delivery": "hook"}
```
Keep any other key already in the file (`moonshot` is `/fable-moonshot`'s switch). If the write is refused, print the JSON and path; defaults apply without a file.

**Rules text** = `always-on.md`; when unattended, the text of `rules-file-unattended.md` below its marker line (the
unattended paragraphs after the heading, block E cut to its recap sentence). English regardless of the user's language.
The rules file carries the base rules without block E (progress updates): the hook adds block E for the session's
mode, and the unattended paragraphs in background or unattended sessions, so `auto` mode works with the default
delivery. Only the CLAUDE.md section is static.

- `hook` (hook only, default): write nothing besides the config; make sure no `rules/oh-my-fable.md` with the marker is left
  behind (delete one written earlier by this skill; never touch a file without the marker). Main session and every subagent
  get the rules from the hook.
- `rules-file` (rules file + hook): copy `${CLAUDE_PLUGIN_ROOT}/hooks/rules-file.md` verbatim to
  `~/.claude/rules/oh-my-fable.md` (project scope: `./.claude/rules/oh-my-fable.md`). It starts with the marker
  `<!-- oh-my-fable:rules v4` which tells the hook to add only what depends on the session (block E for its mode, the unattended paragraphs). Claude Code
  loads `rules/*.md` for the main session and for subagents and teams, so CLAUDE.md is not edited. Keep
  `"delivery": "hook"` in the config. If the write is refused (auto permission mode may block instruction files),
  say so in one line: the hook then carries everything for the main session, and the user can create the file by
  hand from the shown path. When the plugin ships a newer file, the hook says so at session start; `/fable-setup refresh` updates the copy.
- `claude-md`: insert the section between `<!-- oh-my-fable:start v4 -->` and `<!-- oh-my-fable:end -->`, or replace
  an existing one that starts with `<!-- oh-my-fable:start v` (any version), in the chosen CLAUDE.md with the Edit tool; touch nothing else.
  When the section also holds the unattended paragraphs, write the marker as `<!-- oh-my-fable:start v4 u3 -->`: take
  the two numbers from the `oh-my-fable:static vN uM` marker at the top of `hooks/rules-file-unattended.md`. The hook
  compares these numbers with its own and tells the user at session start when the section is older. Set `"delivery": "claude-md"`. If refused, do not retry
  with another tool: say it needs a session outside auto mode, keep `hook`, and show the section for manual paste.

**Effort**: write nothing. If the user passed `medium` or `high`, print exactly this, translated: "Run /effort <level>
and press Enter to save it for the model you are on (s = this session only). A top-level effortLevel in
~/.claude/settings.json is ignored by Opus 5.6, Sonnet 5.6, Fable 5.2, Opus 5.5, Sonnet 5.5, Haiku 5.5 and newer models, which is why this skill no longer writes it." If the env var
`CLAUDE_CODE_EFFORT_LEVEL` is set, say in one line that it beats every saved level.

**Copies are snapshots.** A rules file or CLAUDE.md section is the text at install time. The rules file carries a
version marker (`oh-my-fable:rules vN`); when the plugin ships a newer one, the hook shows a one-line notice at
session start and `/fable-setup refresh` updates the copy. The hook delivery always uses the current text. Never
replace a copy with an older one: if its marker carries a higher version than the one this skill would write, this
session runs an older copy of the plugin, so leave the copy, say so, and tell the user to start a new session (after
updating the plugin, if it is not updated yet).

## Step 4 · Audit (one table, then question 5)
Rule found → verdict → one-line suggestion. Edit CLAUDE.md only if the user chose "Yes" in question 5; if
the edit is refused, show the exact replacement text once and move on.
Conflicts to flag: narration suppression ("hold findings for the final response", "no closing recap"),
anti-formatting rules ("no bullets", "no headers"), "ask before every step". Same-meaning rules → "already covered".

## Step 5 · Verify and close
Hook: run `bash "${CLAUDE_PLUGIN_ROOT}/hooks/session-start.sh"` with `CLAUDE_PROJECT_DIR` set and confirm the
last line starts with `(oh-my-fable` and names the expected rules source (`--status` prints the same as a key list). Rules file + hook: confirm the file exists with the marker and the hook prints only block E for the mode and the
status line (plus the unattended paragraphs in a background or unattended session, and block N when the session is at
`xhigh`/`max`). CLAUDE.md: confirm the markers appear exactly once and the hook prints nothing. Then close with exactly this, translated:

> Done. Rules: <delivery>, mode: <mode>, effort: <effort and effort_source from --status>. They apply automatically from the next Claude Code
> session. To use them in this session right now: if the plugin was installed in this session, type
> `/reload-plugins` first, then `/clear` (one per line; the rules are injected on session start, /clear, and
> compaction). Ask as usual; for short or vague requests use `/fable <request>`. Add "just the prompt"
> to preview only.

One status line: DONE, DONE_WITH_CONCERNS, or NEEDS_CONTEXT.

## Step 6 · `/fable-setup remove`
Undo everything this skill may have written, then tell the user to run `claude plugin uninstall oh-my-fable@oh-my-fable`:
- delete `~/.claude/oh-my-fable.json` and `./.claude/oh-my-fable.json`
- delete `~/.claude/rules/oh-my-fable.md` and `./.claude/rules/oh-my-fable.md`
- remove the `<!-- oh-my-fable:start` … `<!-- oh-my-fable:end -->` section (and its heading line) from any CLAUDE.md
- effort levels in settings.json (saved by `/effort`, or an `effortLevel` written by an older version of this skill) are left as is; say so in one line

## Step 7 · `/fable-setup refresh`
No questions. Find the rules file the hook uses (`./.claude/rules/oh-my-fable.md`, else `~/.claude/rules/oh-my-fable.md`
or the one under `CLAUDE_CONFIG_DIR`). If it carries the marker `oh-my-fable:rules`, overwrite it with
`${CLAUDE_PLUGIN_ROOT}/hooks/rules-file.md` verbatim and report the old and new version numbers (for example v1 → v2),
unless its version is higher than that file's: then leave it, say this session runs an older copy of the plugin, tell
the user to start a new session (after updating the plugin, if it is not updated yet), and stop. If it has no marker
it is the user's own file: do not touch it, say so, and stop. If there is no file, say that nothing needs refreshing
(hook-only delivery is always current).
