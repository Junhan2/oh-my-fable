# How it works

[← oh-my-fable](../README.en.md) · [한국어](how-it-works.md) · English · [中文](how-it-works.zh.md)

Fable 5.1 got much better at finishing long tasks on its own, and its habits shifted with it. It narrates less while working, may call one tool per turn, tends to rewrite whole files for small edits, and at low effort answers from memory instead of searching.

Opus 5.5 has a habit of ending its turn right after a progress update in the middle of a long unattended run, leaving the task stalled there (official guide, "Unattended agentic runs"). Opus 5.6 runs more checks on its own, can read more than a task needs, and in coding may call tools before it says what it plans (official guide, "Prompting Claude Opus 5.6"). Fable 5.2 follows what a prompt says more closely: it applies approval rules and old cautions as written, sometimes ends a turn at an ordinary obstacle such as a timeout, and at `xhigh`/`max` can start subagents to review its own work (official guide, "Prompting Claude Fable 5.2").

The official guides are a symptom-to-fix list for these shifts; this plugin applies the fixes for you.

## Features at a glance

- **Always-on rules** · automatically once installed, no files

  At every session start the hook injects the official guides' always-on rules (autonomy, scope limits, deliver what was asked, targeted edits, progress updates, formatting) verbatim in English. Headless and SDK sessions automatically get the "the user is not watching" paragraph and the "don't stop on a progress report" paragraph (from the Opus 5.5 guide) and the lines on working through ordinary obstacles (block O, from the Fable 5.2 guide), sessions at `xhigh`/`max` effort get the "stop once the checks pass" paragraph (block N, from the Sonnet 5.5 guide), and subagents started with the Agent tool get a short version. No rules file, no CLAUDE.md edit.

- `/fable` · when a request is short or vague

  shows a request with goal, context, scope, and done criteria filled in, then runs it. Add `just the prompt` to only see the rewrite.

- **Request card** · automatic in the terminal (Claude Code 2.1.287 or newer) and the desktop app

  draws the improved request that `/fable` shows as a card in the transcript (a colored title bar, one block per field). It only draws: what Claude reads stays the same. Turn it off with `Improved request card` in `/config` ([FAQ](faq.en.md))

- `/fable-moonshot` · when you want a result several times or generations better

  turns the request into a goal at the limit of what is possible, fixes the starting value and the check first, then runs it and reports the best result actually measured with the limit that stopped it. `on`/`off` switches it for every session. Details under [High-goal mode](#high-goal-mode).

- `/fable-status` · when you wonder what is in effect

  one table: plugin version, where the rules live, detected mode, effort (value and source), whether the rules file is current, CLAUDE.md conflicts. Writes nothing.

- `/fable-audit` · when you want to know what your rules are missing

  checks your CLAUDE.md, rules files, and agent prompts against the guide's 16 sections: what is missing, what pushes against a section, what the plugin already covers, and lists the model-specific notes of the Opus 5.6, Sonnet 5.6, Fable 5.2 and earlier guides separately, unscored. Read-only; it changes nothing. For the opposite job, finding dated, stale or contradictory text to remove, use Claude Code's `/doctor prompt-audit`.

- `/fable-setup` · optional, recommended once

  keep the rules in a rules file (recommended; also the one for agent teams) or a CLAUDE.md section, pin one mode, show where effort comes from, audit your CLAUDE.md for conflicting rules.

## Three layers

The guide's fixes fall into three layers, each applied differently.

| Layer | What | How it is applied |
|---|---|---|
| **1. Every request** | goal, context, scope, done criteria, the "assess only" exception, search nudge for time-sensitive questions, long-output note | filled in by `/fable` |
| **2. Always-on** | autonomy, scope and test limits, deliver what was asked, targeted edits, progress updates, formatting rule, blocking mid-task stops in unattended and background sessions | injected by the plugin hook at session start |
| **3. Settings** | interactive/background/unattended mode, effort (saved per model), thinking.display, conversation-history rules, subagents, vision crop | mode is auto-detected; only when you want to change it, `/fable-setup` writes the mode, points you to `/effort` for effort, and reports the rest as a checklist |

## Layer 1 · every request

A good request has four fields.

| Field | Bad | Good |
|---|---|---|
| Goal | a report please | one-page summary for the exec meeting, conclusion on top |
| Context | that thing from before | `2026-08-sales.xlsx`, sheet "raw" |
| Scope | (none) | the table only. Do not edit the source. Note outliers, do not fix them |
| Done | (none) | totals match the "summary" sheet. Report the match as numbers |

Add depending on the request:

- **When you only describe a problem** · "assess only, do not fix". The guide's explicit exception.
- **When fresh information matters** · keep effort at high or above, or add "search the name as I wrote it at least once" (block H; on Sonnet 5.5 and Haiku 5.5, `/fable` uses each guide's own search text instead).
- **Research that should be quick** · Opus 5.6 and Sonnet 5.6 can read more than a task needs, so for a quick or cheap answer `/fable` adds each guide's own text (block R). Not for deep research or coding.
- **Pages and pictures that should look finished** · `Make visuals look better.` (block S, Opus 5.6 guide). Without it the model keeps them simple; with it output grows 15 to 40 percent and takes longer.
- **How much to check** · Opus 5.6 runs more checks by default. Say it in the done criteria: "the changed part's tests, once" for a small fix, "as much as it takes" for something risky such as a migration.
- **Effort** · Opus 5.6, Sonnet 5.6, Opus 5.5, Sonnet 5.5 and Haiku 5.5 default to `medium`, their guides' own starting point (a level saved for a 5.5 model does not carry over to 5.6, so set it again); Fable 5.1 defaults to `high`. Fable 5.2 also starts at `medium` in Claude Code; its guide suggests `high` for hard coding, research and long unattended runs, and `xhigh` only where you measured a gain. Raise it only for hard tasks, in that session (`/effort high` then `s`). `low` may skip searches. `xhigh`/`max` means longer thinking (Opus 5.5 thinks longer than Opus 5 at the same level), and long documents get drafted twice and slow down, so attach the long-output note (block G) and leave room in `max_tokens`.
- **Dense prose** · `Please remove all mannered prose.`
- **Summarising sources** · include one correct example (block J).
- **A report someone will read cold** · the Fable 5.2 guide's "Communicating clearly" text (block P): write for a reader who has not seen the tool calls or the files. On Sonnet 5.6 it uses that guide's own text instead (block T): name every change, failure and unchecked part.
- **Your own codebase, structure included** · `You are the owner and long-term maintainer of this codebase, and its design is up to you.` (block Q, Fable 5.2 guide). Only when you want repeated code merged and the structure improved as it works; it also makes more changes you did not ask for, so read the diff.

## Layer 2 · always-on

The plugin's SessionStart hook loads the blocks below verbatim in English at every session start (file `hooks/always-on.md`). CLAUDE.md is not modified, and the text is English regardless of your language. The first paragraph of block A ("the user is not watching"), block M ("don't stop on a progress report") and block O ("work through ordinary obstacles, leave deliberate blockers alone") are added automatically in headless, SDK and background sessions only and omitted in the terminal or IDE; `/fable-setup unattended` makes it permanent. In a background session the plugin replaces the "not watching" sentence with its own: the user may check in but may also be away for a long time, so a question can leave the work waiting. Block E (progress updates) follows the mode too: the plan, the updates and the closing recap when interactive, updates and recap in the background, the recap alone when unattended. The first two sentences are the text the Opus 5.6 and Sonnet 5.6 guides share; it names the moments for an update (a major new part of the work, a changed plan, something slow). In Anthropic's tests it added about 10 percent output tokens on Opus 5.6 and 8 percent on Sonnet 5.6.

Block N is added once, at the first tool call that runs at `xhigh` or `max` effort (once per context, so again after `/clear` or a compaction). The hook gets the live level from Claude Code at that moment, so it works the same whether the session started high or the level rose through `/effort` or a model switch. It does not guess the level from the settings file.

Under `claude -p` the hook is not told the model, so there only `CLAUDE_CODE_EFFORT_LEVEL` counts. Each injected part opens with a one-line factual lead-in (for example "This session was started headless (entrypoint sdk-cli); the user's standing rules for such sessions follow."), because Claude Code's hooks doc asks for hook text written as facts, not as system commands.

| Block | One-line gist | Note |
|---|---|---|
| **A** autonomy | "The user is not watching. Proceed without asking on reversible actions, stop only for destructive ones. If your last paragraph is a plan, do it now" | the first sentence carries most of the effect. Full block for unattended use and background sessions (there with the first sentence reworded), self-check paragraph only for interactive use |
| **M** don't stop mid-task | four ways of ending a turn with work still owed, avoid them: closing with a preview of the next step, offering to continue "if you'd like," listing decisions when none of them actually blocks the work, or stopping to report because a step finished. Keep status notes and recommendations in the same message as your next tool call | refined from the Opus 5.5 guide's "Unattended agentic runs" paragraph. Unattended and background sessions only (the guide says to leave it out of conversations a person is watching). Confirmation for risky actions still applies |
| **D** scope and tests | do not fix unrequested bugs or extend behaviour; report them as follow-ups. Commit tests only where asked or where the repo already keeps them | still implement everything that was asked, completely |
| **L** deliver what was asked | deliver the requested scope, make routine judgment calls yourself, if the request looks wrong say so in one sentence and continue anyway, finish everything but a blocked part and say what you left out | from the Opus 5 guide's original text; one sentence of it is also in Fable 5.1's "Delivering work" section. Both interactive and unattended |
| **C** targeted edits | when the result is the same, edit surgically instead of rewriting the file | |
| **E** progress updates | the plan in a sentence or two first, short updates at a major new part, a changed plan or something slow, a closing recap that stands on its own | first delete any old "hold everything for the final response" rule. The plugin adds it per mode: all of it when interactive, updates and recap in the background, the recap alone when unattended. The first two sentences come from the 5.6 guides, the recap from the Fable guides |
| **+** read as written | a rewritten prompt, a table, or a question for the user goes in reply text, before the first tool call or in the last message | the plugin's own line, not a guide quote. Reason: on current models a note written between tool calls can reach the user only as a one-line summary (thinking doc, "Progress updates between tool calls") |
| **I** formatting rule | lists when the content is multifaceted, minimal formatting when asked, prose in conversation | delete old "no formatting" rules; 5.1 already under-formats |
| **B** batched tool calls | list what you need, then request every independent item in one response | subagents only since 2.9.0: in the main session Claude Code's own system prompt already says "Independent tool calls can run in parallel in one response." |
| **N** stop once the checks pass | when the requested work is done and its checks pass, stop and report; no self-started review or hardening rounds, no reviewer subagents unless a review was asked for; suggest a deeper review at the end instead | from the Sonnet 5.5 guide. Only for sessions at `xhigh`/`max` effort; in the guide's test (Sonnet 5.5, `max`) it stopped reviewer subagents and cut session cost by about a third with no quality change. The Fable 5.2 guide reports the same habit on Fable 5.2 at these levels |
| **O** work through ordinary obstacles | diagnose errors, timeouts, locked files, empty results and failing tools, then continue another way; leave alone what someone deliberately blocked (a file marked not to be touched, withheld access, a safety guardrail), say so, and look for another safe way | from the Fable 5.2 guide "Finish the whole task". Unattended and background sessions and subagents only; in an interactive Fable 5.2 session Claude Code 2.1.321 carries its own text to the same effect |

## Layer 3 · settings

- Mode · `~/.claude/oh-my-fable.json` with `{"enabled": true, "mode": "auto" | "interactive" | "unattended"}`. A project `.claude/oh-my-fable.json` can only turn the plugin off (`"enabled": false`); `mode` and `delivery` are read from the global file only, so a cloned repository cannot switch an agent to unattended mode. `/fable-setup` writes it for you. The default, `auto`, decides per session: unattended under `claude -p` or the SDK, background in a background session (`CLAUDE_JOB_DIR` is set), interactive otherwise.
- High-goal mode · `"moonshot": true` in the same global file. `/fable-moonshot on`/`off` writes it; a project file cannot switch it on.
- Effort · `/effort <level>` then Enter saves it per model to `modelSettings.<model>.effortLevel` in settings.json. The old global `effortLevel` does not apply to Fable 5.2, Opus 5.5 and later, Sonnet 5.5 and later, and Haiku 5.5. Shift+Up/Down changes the level for this session (2.1.354 or newer). An env var `CLAUDE_CODE_EFFORT_LEVEL` wins over both, so unset it to use per-model values. A `maxEffortLevel` (top-level or per model) caps whatever wins; `/fable-status` shows the session's live level. Defaults: Fable 5.2, Opus 5.5 and later, Sonnet 5.5 and later, and Haiku 5.5 `medium`, other models `high` (Opus 4.7 `xhigh`). Effort names do not map to the same thinking across models, so do not carry a value from one model over to another.
- Direct API integrations · set `thinking.display: "updates"` or progress notes never reach the UI. Keep history append-only (thinking blocks included), send per-turn reminders as turn-scoped system messages, use server-side compaction or block K.
- Subagents · the start tool returns immediately; results come back as later messages. Claude Code subagents inherit the session's effort unless Claude passes a level for that one call (Agent tool, 2.1.292 or newer); pin one with `effort:` in the agent file's frontmatter. The hook is not told a subagent's effort, so a subagent started at `xhigh` or `max` does not get block N.
- Vision · a crop-and-zoom tool gives most of the gain on charts and tables.
- Refusals · handle `stop_reason: "refusal"`. On Fable 5.1, ask "Are there any bugs?" rather than "Does it compile?" (the tip is documented for Fable 5.1 only).

## High-goal mode

"Make it a bit better" ends at the first small fix, because that already satisfies the request. A goal that no small fix can reach makes Claude question the design. The approach comes from Lauren Tan's ["your prompts should feel a little delusional"](https://x.com/poteto/status/2126754224843473374) and from Felix Rieseberg and Addy Osmani at Anthropic; [sources.md](https://github.com/Junhan2/oh-my-fable/blob/main/skills/fable-moonshot/references/sources.md) names the source of each rule.

**The goal and the check always come together.** "10,000x" is a direction; it becomes a goal once something can measure or compare it.

| The request is about | Goal | What decides |
|---|---|---|
| a number (speed, cost, size, error rate) | the limit the data, the machine or the service allows | a benchmark or test, with the value from before the change |
| quality that people judge (a page, a text, a plan) | what the best in the field would put their name to | a blind comparison with a rival that another subagent made from the same material |
| a problem that keeps coming back (crashes, manual steps) | it stops happening | past cases replayed, or a count over time |

**How it works.**

1. Where more than one answer is possible, it does not settle for the first idea. It starts from at least two other places as well, makes a rough version of each, and picks the one that could go furthest.
2. The first finished version counts as a draft. It is opened at the sizes people will use, or profiled, and what holds it back is fixed first.
3. Meanwhile another subagent makes a rival without seeing this version. A judge compares the two without knowing who made which. For a text or a page it asks what one read leaves you with; for a plan, whether people would still tell others about it a year later and whether it can be done; for a tool, whether the user's whole task goes through without a wrong result. The work goes on until it wins clearly, for at most five rounds.
4. An objection does not earn a new rule or exception. Only what weakens the core is fixed, and the last judge picks the best of all versions, not the latest.

- It stops when the goal is met, when the limit in the way is shown with evidence, or when approaches of a different kind bring no further gain. Short of the goal you still get the best result; the goal is never lowered and the measure never changed to call it met.
- What rises is the standard, not what may be touched. Scope, approvals and everything that works today stay as they are.
- With `on`, every new session gets a short paragraph (`hooks/moonshot.md`): use this mode for any request whose result can be measured or compared, even when it asks for a small improvement. Questions and small fixes with one right answer run as usual. Subagents do not get it.
- For work that will take many turns it also shows one `/goal` line to paste. `/goal` has another model check the condition after every turn.

**How much better, and at what cost?** Compared with the same request where only the words "10,000x" were added, without this mode (Opus 5.6, `medium` effort, 2026-12-22).

| Work | This mode won | Cost of a run | Time of a run |
|---|---|---|---|
| A page for a neighborhood bakery (2 runs against 3) | 24 of 24 | $0.81 → $6.01 | 5.8 min → 22 min |
| The opening text of an app (3 runs against 12) | 139 of 144 | $0.18 → $0.97 | 18 s → 2.5 min |
| A plan for a shop's 8th anniversary (3 runs against 4) | 43 of 48 | $0.39 → $1.99 | 1.5 min → 6.6 min |
| An estimate tool used on site (2 runs against 4) | 29 of 32 | $1.48 → $6.49 | 8.7 min → 25 min |
| A slow settlement program (3 runs against 3) | no difference | $0.64 → $0.68 | 7.9 min → 6.9 min |

- The judges were fresh Opus 5.6 and Sonnet 5.6 sessions. Every pair was shown twice with the order swapped, and nothing said which one came from this mode. No people judged, and each kind of work is one task, so other tasks may differ.
- Where there is a score, the words "10,000x" alone already take Opus 5.6 close to the limit. This mode brought no better result there.
- On the other models this mode won as well: with Sonnet 5.6 the page 8 of 8 times, the text 27 of 36, the plan 24 of 24 and the tool 4 of 4; with Fable 5.2 the page 4 of 4, the text 24 of 24 and the plan 8 of 8.
- `medium` effort is enough. At `max` a short text took more than 12 minutes and was no better on average.

It does not fit small, clear changes, work that can be neither measured nor compared, or times when usage is tight.

## Model differences

**Which model is this for?** **Opus 5.6** (the default model on most plans since Claude Code 2.1.354; Enterprise still defaults to Opus 5.5), **Sonnet 5.6**, and the Fable models, **Fable 5.2** and **Fable 5.1**. The finish-the-task, scope-limit, and progress-update rules come from official guides that say the same thing for several models, and the "don't stop on a progress report" paragraph, which only applies in unattended and background sessions, comes from the Opus 5.5 guide.

**What changed with 5.6.** The Opus 5.6 guide says to keep the prompts that work on Opus 5.5, and that its own texts are for applications that call the API directly, so Claude Code does not need them. The always-on rules therefore gained no 5.6 text; only the wording of the progress updates (block E) now follows the two 5.6 guides. A separate always-on text per model was tried on Opus 5.6, Sonnet 5.6 and Fable 5.2 and changed no result, so every model gets the same rules. What depends on the request is `/fable`'s job (blocks R, S and T). The texts left out, and why, are listed in [prompt-blocks.md](https://github.com/Junhan2/oh-my-fable/blob/main/skills/fable/references/prompt-blocks.md).

Targeted edits, batched tool calls, and the formatting rule are fixes found only in the Fable 5.1 guide, but they do no harm on other models. The four-field request shape (goal, context, scope, done) cuts back-and-forth and off-target results no matter the model.

Works the same on Opus 5.5, Sonnet 5.5 and Haiku 5.5 (default effort `medium` in Claude Code), Opus 5 and Sonnet 5; when a session runs at `xhigh` or `max` effort (from the start or raised mid-session), the hook also adds block N from the Sonnet 5.5 guide.

The Fable 5.2 guide is a separate page that adds to the 5.1 guide: from it come the obstacle lines for unattended and background sessions and subagents (block O) and two blocks `/fable` attaches by request, P for final reports and Q for code ownership.

---

Other pages: [Setup and environments](setup.en.md) · [Symptom to fix](symptoms.en.md) · [FAQ](faq.en.md) · [Layout and contributing](layout.en.md)
