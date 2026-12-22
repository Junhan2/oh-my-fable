# Changelog

What changed in each version, newest first. The first session after an update also says it in one line.

To update: `claude plugin update oh-my-fable@oh-my-fable`, then start a new session.

## 2.11.0

`/fable-moonshot` is now what its name promises: your request, with a goal that sounds delusional under it.

**Changed**
- `/fable-moonshot <request>` puts a fixed passage under the request, word for word, shows the two and carries them out. It no longer prescribes a rival, a blind judge and rounds. The passage has Claude draw a map of the answers everyone would give, its own favourite first, throw them all away, turn over the premise they share, and make the most absurd idea that could change the game really work. Claude then uses the result from start to finish as the person it is for, and mends what is wrong; nothing chooses between ideas any more. The skill went from 1,438 to 974 words.
- Why: asked to choose between two versions, a judge tends to keep the safer one, and the old mode said so in its own records ("A is the bolder one, but"). Size alone hardly changes the idea either: with "10,000x" or "50,000 times, 20 years ahead" Claude reads the goal down to "they want a bold rewrite".
- What it brings, on one planning task run 219 times in all and sorted blind by idea: with "10,000x" 0 of 8 plans left the four commonest ideas, with the new passage 15 of 19 did, on Opus 5.6, Sonnet 5.6 and Fable 5.2. Uncommon is not the same as better: AI judges comparing pairs still mostly took what 2.10.0 made (plans 22 of 24, tools 16 of 16, pages 21 of 24), which cost 1.5 to 4 times as much, and short factual texts came out worse than with "10,000x" alone. `skills/fable-moonshot/references/sources.md` has the whole record.
- `/fable` hands a request with a huge multiplier over to the same passage.
- The test case `moonshot-rival-judge` is now `moonshot-loads-itself`.

## 2.10.0

Follows Anthropic's guidance for Opus 5.6 and Sonnet 5.6 (2026-12-21) and adds a high-goal mode.

**Added**
- `/fable-moonshot <request>`, a high-goal mode for "10,000x better", "best in the world" or "several generations ahead". It also loads by itself when a request says so. It takes the limit of what is possible as the goal. A benchmark or a test decides where a number can. For a page, a text or a plan it starts from several different ideas and has another subagent make a rival from the same material, and a judge who does not know which is which compares the two, until it wins clearly or five rounds are over. It never lowers the goal or changes the measure to call it met, and it does not widen what may be touched. The approach comes from Lauren Tan's "your prompts should feel a little delusional" and from Felix Rieseberg and Addy Osmani at Anthropic; `skills/fable-moonshot/references/sources.md` names the source of each rule.
- What it brings, measured on Opus 5.6 against the same request with only the words "10,000x" added: blind judges preferred its page 24 of 24, its text 139 of 144 and its plan 43 of 48, at 4 to 7 times the cost. Work with a score, such as speed, gained nothing: the words alone already take the model close to the limit.
- `/fable-moonshot on` and `off` switch it for every session: the hook then tells each new session to load this skill for any request whose result can be measured or compared (`hooks/moonshot.md`), under every delivery, and the status line says `high-goal mode on`. The switch is `"moonshot": true` in the global `oh-my-fable.json`; a project file cannot set it. Off by default. `/fable-status` shows it.
- `/fable` can add three texts from the 5.6 guides: R (keep research focused; Opus 5.6 and Sonnet 5.6, only when the answer should be quick or cheap), S (`Make visuals look better.`; Opus 5.6, for work that should look finished) and T (complete final reports; Sonnet 5.6, in place of block P).
- `/fable-audit` lists Opus 5.6 and Sonnet 5.6 notes N26 to N34, among them the CLAUDE.md lines Anthropic suggests for limiting how much Opus 5.6 checks and for not stopping when another agent objects.
- The weekly guide check also covers the two new guides.

**Changed**
- The always-on rules gained no 5.6 text. The Opus 5.6 guide says to keep the prompts that work on Opus 5.5 and that Claude Code does not need the guide's own texts. `skills/fable/references/prompt-blocks.md` lists what was left out and why. Three texts were also tried as rules for one model only (Opus 5.6, Sonnet 5.6, Fable 5.2); none changed the result, so every model gets the same rules.
- Block E (progress updates) now opens with the two sentences the Opus 5.6 and Sonnet 5.6 guides share. They ask for the plan first and name the moments for an update: a major new part of the work, a changed plan, something slow. Background sessions get the updates sentence and the recap instead of "Every few tool calls, give the user a one-line update on where things stand."
- `/fable` names the outcome and leaves the method open, writes down why the user wants it, and says how much checking is enough where that is not obvious, as Anthropic's posts on Opus 5.6 and on agent harnesses advise. A request with a huge multiplier keeps that number and is carried out with the high-goal rules.
- On Opus 5.6 and Opus 5.5, `/fable` skips the ASD-STE100 sentence of block P: Claude Code's prompt audit found that it makes their writing stiffer.
- Model names and effort defaults across the docs and skills: Opus 5.6 and Sonnet 5.6 start at `medium`, and a level saved for a 5.5 model does not carry over (Claude Code 2.1.354).

**Fixed**
- The request card files Haiku 5.5's search text under the added lines instead of the last field.
- The stored headings of the Sonnet 5.5 guide match the live page again (issue #11); the quoted sentences had not changed.

**If you use a copy of the rules**
- Rules file (`v4`) and `hooks/rules-file-unattended.md`: nothing to do. Neither changed, and the hook adds the new progress wording by itself.
- CLAUDE.md section: it keeps the earlier wording of block E, which still works. Run `/fable-setup claude-md` if you want the new one.

## 2.9.0

Brings the plugin in line with Anthropic's prompting guides as of 2026-12-11 and with how Claude Code runs background sessions.

**Added**
- Background mode. A session Claude Code runs in the background (`CLAUDE_JOB_DIR` is set) was treated as interactive. It now gets the three unattended paragraphs, with the "not watching" sentence replaced by one the plugin wrote: the user may check in, but may also be away for a long time, so a question can leave the work waiting. `/fable-status` shows why a mode was chosen.
- Block N when effort rises mid-session. A `PostToolUse` hook adds block N once per context at the first tool call that runs at `xhigh` or `max`, so `/effort max` during a session, a model switch and headless runs whose level is unknown at start get it too. Parallel tool calls add it once. Below `xhigh` the hook exits before it reads its input. Measured on GitHub runners, that costs about 5 ms per tool call on Linux, 14 ms on macOS and 78 ms on Windows, where starting bash is the whole cost.
- A weekly check of the quoted guide text. `tests/guide-drift.sh` compares every sentence the plugin injects or quotes with the live guides, and their headings with the last stored list; a GitHub Actions workflow runs it every Monday and opens or updates an issue when something changed.
- `tests/hook-input.sh`: the hook run on fake inputs (modes, subagents, block N, valid JSON, CRLF files). A GitHub Actions workflow runs it on Linux, macOS and Windows for every pull request.

**Changed**
- The main session no longer gets block B ("First privately list what you need next; then request every item that doesn't depend on another's result in this one response."). Claude Code's own system prompt already says "Independent tool calls can run in parallel in one response.", and in the `batch-independent-reads` eval Haiku 5.5 read the files in one response in 3 of 3 runs without the plugin. Subagents keep block B in their short rules.
- Block E (progress updates) follows the mode, as the Fable 5.2 guide advises (use the text "where a human is directly in the loop"; it added about 20 percent output tokens): all of it in interactive sessions, the guide's "Every few tool calls, give the user a one-line update on where things stand." plus the closing recap in background sessions, the recap alone in unattended ones.
- The rules file no longer holds block E (marker `v4`); the hook adds the version for the session's mode. Agent teammates and regular subagents read the rules file but get no hook text, so they no longer get block E.
- `/fable-audit` and `/fable-setup` take effort from the hook's `--status` output instead of opening Claude Code's settings files, which can hold secrets (Anthropic's prompt-audit guide says not to read them). `/fable-audit` reports note N12 (per-step hook text) as not checked and points to `/hooks`.
- The hook no longer guesses effort from the settings file. That guess was wrong whenever the level came from somewhere else: `--effort max` showed as `medium`, `--effort low` showed as `xhigh (saved)` right under Claude Code's own "low effort" header (and added block N to a low-effort session), and a model switch was announced at `xhigh` while the session ran at `max`. So the status line no longer names an effort level, the `PostModelSwitch` hook is gone, and block N comes only from the first tool call at `xhigh` or `max`, where Claude Code passes the live level. The hook reads no settings file at all, and no model table needs updating when a model ships.
- The hook starts far fewer processes: about 100 small ones per session start became 4. On GitHub runners a session start went from 984 ms to 102 ms on Windows (the hook's limit is 5 seconds), from 134 ms to 27 ms on macOS and from 58 ms to 9 ms on Linux.

**Fixed**
- Quoted guide text that had drifted from the live guides: block Q now has the Fable 5.2 guide's current sentence and figures, block N says "subagents", block M has its comma back, the Sonnet 5.5 and Haiku 5.5 search lines match, and the approval and audit notes follow the current wording. The "Are there any bugs?" tip is documented for Fable 5.1 only, so `/fable` adds it only there and `/fable-audit` section 12 is ⚪ on other models.
- On a CRLF checkout (Git for Windows' default) the text files carried carriage returns. The repository now pins LF line endings, and the hook drops carriage returns from what it reads.
- A first install showed the update news ("New in …", "Rules file users: run /fable-setup refresh") next to the welcome line. New users now get the welcome line only.
- The `web-fetch` subagent skips CLAUDE.md and rules files like Explore and Plan; it now gets the short rules under every delivery.
- A subagent that compacted got the main session's rules from the SessionStart hook (Claude Code 2.1.323 started sending `agent_id` there). It now gets the same as at its start.

**If you use a copy of the rules**
- Rules file written by `/fable-setup` (`rules/oh-my-fable.md`): run `/fable-setup refresh` to get `v4`. The hook reminds you at session start. Until then nothing is doubled: the hook adds no second block E to a `v3` file.
- CLAUDE.md section: run `/fable-setup claude-md` to replace it (marker `v4`, or `v4 u3` with the unattended paragraphs). The hook reminds you at session start.
- A copy of `hooks/rules-file-unattended.md` in a repository, CI, or a headless-only config folder: copy the file again. Its first line now carries `v4 u3` (block E cut to the recap, block M's comma).

## 2.8.0

Brings the plugin up to Anthropic's Fable 5.2 documents.

**Added**
- Block O, from the Fable 5.2 guide: work through ordinary obstacles (errors, timeouts, locked files, empty results, failing tools) and leave alone what someone deliberately blocked. It is added to unattended sessions and to the short rules subagents get. The base rules did not change.
- `/fable` can attach two more blocks: P for final reports and handoffs, Q for code ownership. Q is attached only when the request asks for the structure to be improved.
- `/fable-audit` lists Fable 5.2 notes N18 to N25: obstacles, approval rules, caution that has built up, standing delegation lines, hard style limits, final reports, code ownership, lines carried over from earlier models.
- A welcome line on the first session after install, and one line saying what changed on the first session after an update.
- A notice at session start when a CLAUDE.md rules section is older than the text the plugin ships.
- Plugin option `Status line at session start` (`/config`): turn off the line shown at every new session.
- Two eval cases for block O.
- A recording of `/fable` at the top of the READMEs.

**Fixed**
- Fable 5.2 starts at `medium` effort in Claude Code and ignores a top-level `effortLevel` in user settings, and the `fable` alias means Fable 5.2. The hook read it as Fable 5.1 at `high`, so the status line was wrong and block N could be added to a session that was not at `xhigh`.

**If you use a copy of the rules**
- Rules file written by `/fable-setup` (`rules/oh-my-fable.md` with the `oh-my-fable:rules v3` marker): nothing to do.
- CLAUDE.md section that includes the unattended paragraphs: run `/fable-setup claude-md` to replace it. The hook reminds you at session start.
- A copy of `hooks/rules-file-unattended.md` in a repository, CI, or a headless-only config folder: copy the file again. Its first line now carries `v3 u2`; an older copy has no numbers and lacks block O. The plugin does not run in those places, so it cannot remind you.

## 2.7.4
- Block M wording; the effort note was dropped.

## 2.7.3
- `/fable` prints its conditional blocks inline.

## 2.7.1 and 2.7.2
- `/fable-setup` never replaces a rules file with an older one, and never suggests it.

## 2.7.0
- Haiku 5.5 support; gaps in the effort rule closed.

## 2.6.0 and 2.6.1
- The `/fable-prompt` alias was removed; the card reads Chinese field names; the `/fable` block is printed before any tool call.

## 2.5.0 to 2.5.3
- The improved request that `/fable` prints is drawn as a card, in the terminal and in the desktop app.

## 2.4.0
- `/fable-prompt` was renamed to `/fable`.

## 2.3.0
- Sonnet 5.5 support; block N (stop once the checks pass) for sessions at `xhigh` or `max` effort.

## 2.2.0
- Rules adapted to Opus 5.5; the plugin stopped writing `effortLevel`.

## 2.1.0
- `/fable-audit`, a read-only check of your rules against the guide.

## 2.0.0 and 2.0.1
- The hook delivers the rules by default and `/fable-setup` became optional. 2.0.1 fixed the effort shown when a per-model value applies.

## 1.7.0
- Rules for subagents (SubagentStart hook), `/fable-status`, and the notice for a rules file older than the plugin.
