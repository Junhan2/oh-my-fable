# Fixed prompt blocks from Anthropic's prompting guides (all eight pages checked against the live text 2026-12-22)

Sources: https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5-6 and
https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-sonnet-5-6 (block E's first two sentences, blocks R, S and T) ·
https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5-2 (blocks O, P and Q; a separate page, the 5.1 page stays as it was) ·
https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5-1 ·
https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5-5 ·
https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5 ·
https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-sonnet-5-5 ·
https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-haiku-5-5 (read 2026-10-11; its search text is quoted in SKILL.md)
Copy blocks verbatim. Em dashes in the original were replaced with commas, or with a semicolon or colon where a comma would change the reading; nothing else changed, except where a block says so (L, M). `tests/guide-drift.sh` checks every sentence against the live guides; `tests/guide-drift-allow.txt` lists the sentences the plugin wrote or adapted.

## A · Autonomy and finishing the whole task (system prompt, always)

Paragraph 1 is mandatory and must stay as written. Paragraphs 2 to 4 may be dropped only to save length.

```text
You are operating autonomously. The user is not watching in real time and cannot answer questions mid-task, so asking 'Want me to…?' or 'Shall I…?' will block the work. For reversible actions that follow from the original request, proceed without asking. Stop only for destructive actions or genuine scope changes the user must decide. Offering follow-ups after the task is done is fine; asking permission before doing the work is not.

Exception: when the user is describing a problem, asking a question, or thinking out loud rather than requesting a change, the deliverable is your assessment. Report your findings and stop. Don't apply a fix until they ask for one.

Before ending your turn, check your last paragraph. If it is a plan, an analysis, a question, a list of next steps, or a promise about work you have not done ('I'll…', 'let me know when…'), do that work now with tool calls. That includes retrying after errors and gathering missing information yourself. Do not stop because the context or session is long. End your turn only when the task is complete or you are blocked on input only the user can provide.

Before running a command that changes system state (such as restarts, deletes, or config edits), check that the evidence actually supports that specific action. A signal that pattern-matches to a known failure may have a different cause.
```

Companion "Delivering work" block (add when prompt length allows):

```text
# Delivering work
The user's request, or the plan they approved, sets the scope, and the scope is the deliverable: don't quietly narrow, widen, or swap it. Read ambiguity the way a careful colleague would: make routine judgment calls yourself, and check in only when different readings would lead to materially different work. If you see a real problem with the task as specified, say so in a sentence or two and keep building under stated assumptions; if the user hears the concern and reaffirms, that is their decision, so deliver the full request.

If a question comes up partway, first do everything that doesn't depend on the answer; then state the assumption you made, or, when going ahead on a wrong guess would be unsafe or would make the work useless, put the question at the end of a turn that also delivers that progress. If one part turns out to be blocked, complete every other part in full and say exactly what you left out and why; the whole task is the deliverable, and scaling it down is the user's call, not yours. A step you have decided on is something to run, not to announce: describing the next step and ending the turn leaves it undone until the user replies.

Keep changes to what the request needs. Something else you notice worth doing, cleanup or documentation the task didn't call for, a change to a file the task didn't require, is a suggestion to make at the end, not a change to make; actions clearly beyond what the ask implies, and risky or destructive ones, still need the user's go-ahead.
```

## B · Batch independent tool calls (end of the request; harness may re-append per turn)

```text
First privately list what you need next; then request every item that doesn't depend on another's result in this one response.
```

oh-my-fable puts B only in the subagent rules (`hooks/subagent.md`) since 2.9.0. In the main session Claude Code's own system prompt already says "Independent tool calls can run in parallel in one response.", and in this plugin's `batch-independent-reads` eval Haiku 5.5 read the files in one response in 3 of 3 runs without the plugin.

## C · Targeted edits over whole-file rewrites (system prompt or first user message)

```text
The number of tokens used to edit files is best minimized, all else being equal. Therefore, when it will not affect the end result, try to surgically edit a file rather than rewrite the entire thing.
```

## D · Scope and tests (any change task)

```text
If, while working or testing, you find a pre-existing bug, a performance concern, or behavior the task doesn't mention, don't fix, optimize or extend it in this change unless the requested behavior cannot work without it; report it as a follow-up in your summary. Where the task is ambiguous, implement the reading its wording and the surrounding code most directly support, state that assumption in your summary, and don't build for the other readings as well. Verify your work however you like; scratch scripts and quick checks need not be kept. Commit tests only where the task asks for them or this repository already keeps tests for this kind of change, sized like the neighboring test files, roughly one focused test per stated behavior, and don't turn scratch checks into additional permanent test files. This is about extras only: implement every behavior the task asks for, completely.
```

## E · Progress updates (tasks longer than a few tool calls)

First remove any line like "hold all findings for the final response". Then:

```text
Before you start, tell the user in a sentence or two what you plan to do. While you work, give the user a short update alongside your next tool call whenever you start a major new part of the work, change your plan, or launch something slow. Close with a short recap that stands on its own, what you found, what you did, and what's next, so a reader who only sees the last message has the full picture.
```

The first two sentences are the "Ask for progress updates" text of the Opus 5.6 and Sonnet 5.6 guides, word for word the
same in both; the last one is the Fable guides' recap. In Anthropic's tests the two sentences added about 10 percent
output tokens on Opus 5.6 and 8 percent on Sonnet 5.6. Up to 2.9.0 the block opened with the Fable guides' own line
("Before you start, say in a line what you're about to do; brief updates while you work help the user follow along.",
about 20 percent on Fable 5.2, measured on other tasks). The newer text names the moments that call for an update.

The plugin's hook adds all three sentences only in interactive sessions (the Fable 5.2 guide: "Use this text where a
human is directly in the loop"), the second and third in background sessions, and the recap alone in unattended ones. The
Fable 5.2 guide's fixed rhythm ("Every few tool calls, give the user a one-line update on where things stand."), which
background sessions got in 2.9.0, is no longer used: Claude Code's prompt audit lists update cadences as dated text for
the 5.6 models.

## F · Writing density (writing tasks; user message preferred)

Short form usually suffices:

```text
Please remove all mannered prose.
```

Long form when the short one is not enough:

```text
Mannered prose substitutes metaphor and flourish for direct statement. Instead of "a parameter worth varying," the mannered writer produces "a dial worth turning." Instead of "this point still matters," they write "this point earns its keep." The phrases exist to display the writer, not to convey the idea, and readers can tell. That is why mannered prose irritates: it makes the reader work harder so the writer can perform. It is also imprecise. Metaphors drag in connotations the writer did not choose and cannot control. The fix is to say what you mean. When a literal phrase is available, use it.
```

## G · Long outputs at xhigh or max effort (end of user message; replace [max_tokens])

```text
Everything produced in one reply, including any reasoning or drafting done before the reply, counts toward a single limit of about [max_tokens] tokens. If that limit is reached before the reply is finished, the person receives a cut-off response and has to start over. Composing an entire output or deliverable in full as reasoning and then again as a reply would double the length of the turn without improving the result, so don't do that.

Instead, when the person has asked for a long or effort-intensive deliverable such as a multi-section document, a large table or dataset, or a complete code file, spend extra effort on understanding the request, checking the inputs the answer depends on, settling the structure and other difficult decisions, and otherwise using the reasoning space to reason and the output space to write an output. Usually it is not needed to draft an output multiple times.
```

## H · Search triggering at low effort (system prompt; research tasks or anything time-sensitive)

On Sonnet 5.5 and Haiku 5.5, `SKILL.md` uses each guide's own search text instead of this block.

```text
When a query centers on a name you do not confidently recognize, or recognize from a fast-moving area like AI models and developer tools where the landscape shifts within months, the name itself is the thing to verify: search before answering, and include the name as the user wrote it in at least one query alongside any reformulations. This holds even when you have some background on it; partial background is exactly what makes an out-of-date answer sound authoritative, so familiarity is not a reason to skip the search.
```

## I · Chat formatting rule (replace any anti-formatting line)

```text
Use lists and bullet points when asked to, or when the content is multifaceted enough that they help with clarity. If the person explicitly requests minimal formatting, always format your responses without bullet points, headers, lists, or bold emphasis, as requested. In conversational, personal, or emotional exchanges, keep to plain prose.
```

## L · Scope of the deliverable (system prompt, always)

The Opus 5 guide's "Task scope and over-verification" block verbatim, plus one sentence from paragraph 2 of the
Fable 5.1 "Delivering work" block above (same meaning, short form). The Opus 5.5 guide names the Opus 5 guide as
its starting point. The plugin injects this in every session.

```text
Deliver what was asked, at the scope intended. Make routine judgment calls yourself, and check in only when different readings of the request would lead to materially different work. If the request seems mistaken or a better approach exists, say so in a sentence and continue with the task as asked rather than quietly narrowing, widening, or transforming it. If one part turns out to be blocked, complete every other part in full and say exactly what you left out and why. Finish the whole task, and stop short of actions that are clearly beyond what was asked.
```

## M · Early stops in unattended runs (system prompt, unattended agents only)

From the Opus 5.5 guide "Unattended agentic runs". Its two framing sentences are dropped (this text is injected
context, not a first-person instruction). Its sentence "The user has seen you end turns in four ways while work they
asked for was still owed, and does not want any of them" becomes "Four ways of ending a turn while work the user
asked for is still owed are not wanted", because injected context cannot say what this user has seen, and the four
stops follow it as one list without the "One:/Two:" numbering. The guide's cautions: leave it out of human-in-the-loop applications, where someone is there to answer; keep your own
confirmation step for risky or irreversible actions; expect somewhat more tool calls and output tokens per task;
add it from the first request of a session, because adding it partway changes the system prompt.

```text
A message with no tool call in it ends your turn, and the work stops there until you are asked to continue. Four ways of ending a turn while work the user asked for is still owed are not wanted: a long summary of what was done that closes by announcing the next step and has no tool call, so the next thing never starts; an offer to carry on with something unless the user would prefer otherwise, which stops to wait for an answer the user was not going to give; a list of decisions for the user when, by your own account, none of them blocks the rest of the work; and deciding that this is a good place to report, because the turn has been long or a milestone is done. Status notes are welcome, and so are your recommendations on open decisions, but put them in the same message as your next tool call and carry on with whatever does not depend on the user's answer. If you notice yourself inviting the user to redirect you or offering to wait, delete it and do the next thing. The stops the user does want are the ones where nothing can move without them, or where the thing blocking you is deliberately protected from you. This does not override the need for confirmation on risky or destructive actions.
```

## N · Stop after the checks pass at xhigh and max effort (system prompt; sessions at xhigh or max)

From the Sonnet 5.5 guide "Steer initiative and scope", the snippet for "Thoroughness at `xhigh` and `max` effort".
At those levels the model can start its own rounds of review and verification after the task is done, sometimes
with reviewer subagents, and make related fixes it noticed along the way; the guide says to run routine work at
`high` or below, where this is rare. Its measurement: on coding tasks at `max` effort (Sonnet 5.5), this paragraph
stopped the model from launching reviewer subagents and cut session cost by about a third, with no change in
quality; self-started review rounds by the main agent became less frequent but did not disappear. The Fable 5.2
guide ("Set expectations for subagents") reports the same habit on Fable 5.2: at `xhigh` and `max` in an agentic
coding product it used subagents to review its own work, which Fable 5.1 did not do on the same tasks. The plugin's
hook adds it at the first tool call that runs at `xhigh` or `max` (`hooks/effort-high.md`; a `PostToolUse` hook, once per
context), from the live level Claude Code passes to that hook. It does not guess the level from the settings file: on
2026-12-11 that guess named the wrong level three times (`--effort` on the command line, and a model switch).

```text
When the work the user asked for is done and its checks pass, stop and report. Don't start extra rounds of review or hardening on your own, and don't launch reviewer subagents unless the user asked for a review. If you think a deeper review is worth doing, say so at the end.
```

## O · Ordinary obstacles and deliberate blockers (system prompt; subagents and unattended sessions)

From the Fable 5.2 guide "Finish the whole task". On long, multistep tasks Fable 5.2 sometimes ends a turn before
the work is done: a list of what remains, an offer to continue, or a stop at an ordinary obstacle such as a timeout,
more often at `low` and `medium` effort (Claude Code runs Fable 5.2 at `medium` by default). The guide's text:

```text
# Finishing work
Please avoid stopping while you still owe work the user asked for. Be persistent and do not stop unless needed.

While status notes are welcome, as is clarifying with the user on open decisions, carry on with work that does not depend on the user's answer without unnecessary stops.

If you notice yourself inviting the user to redirect you or offering to wait, instead proceed on the next part of the task. You may meet ordinary obstacles like errors, timeouts, locked files, empty results or failing tools. Diagnose them first, and when they are not real blockers, work through them with the access you have (wait and retry, fix the request, use another tool or source) rather than stopping unnecessarily.

If someone clearly decided something is a hard blocker, such as a file marked not to be touched, access that was intentionally withheld, or a safety guardrail, leave it alone, say plainly what you found, and look for another safe way to finish the task. Stopping before the task is complete is very rarely merited, as in when the task can't move forward without user input, or where the blocker is deliberate and should not be worked past. This does not override the need for confirmation on risky or destructive actions.
```

The guide's measurement: recorded sessions from an agentic coding product replayed at `medium`; with a version of
this text about half as many sessions ended with doable work left. It removed most endings that ask permission or
offer to continue, but not endings that list what remains and then stop, and output tokens rose by about 30 percent.
The model asks less often with it, so keep your own confirmation step for risky or irreversible actions. When you
adapt the text, keep its distinction between the two kinds of obstacle.

The plugin's hook injects only the sentences that carry that distinction, into subagents (`hooks/subagent.md`) and
background and unattended sessions (`hooks/autonomy-unattended.md`); blocks A and M already say the rest. It is not added to the
base rules: Claude Code 2.1.321 carries its own version of this text in a Fable 5.2 session (seen 2026-11-10 in an
interactive session's system prompt; not checked for headless runs or other models).

```text
You may meet ordinary obstacles like errors, timeouts, locked files, empty results or failing tools. Diagnose them first, and when they are not real blockers, work through them with the access you have (wait and retry, fix the request, use another tool or source) rather than stopping unnecessarily. If someone clearly decided something is a hard blocker, such as a file marked not to be touched, access that was intentionally withheld, or a safety guardrail, leave it alone, say plainly what you found, and look for another safe way to finish the task.
```

## P · Final reports and handoffs (system prompt or request; long agentic work that someone reads afterwards)

From the Fable 5.2 guide "Make reports easy to follow". The people who read a final report after long agentic work
usually haven't seen the tool calls or files behind it. The guide says to adjust the text to your readers, and to
remove hard style limits first ("one instruction per sentence, in 20 words or fewer" makes Fable 5.2's prose choppy).
Its measurement: on agentic tasks the text made final reports less dense, with fewer semicolons; on workflow
automation tasks it also made sentences shorter. Not injected by the hook; `/fable` attaches it by request kind.

```text
# Communicating clearly
Write for an intelligent but low-context reader. The person reading has not seen your tool calls, your reasoning or the files you opened, and may be switching in from other work. Messages should generally be self-contained: the reader should understand what you mean without having to dig for other context. Put the key points in the first few sentences. Practice progressive disclosure in your sentence order, and do not use undefined references and ideas in line 1 that won't make sense until the reader reaches line 12.

Use plain words, and write in clear, understandable full sentences. Do not use a term or abbreviation that you made up during the work. Say what the thing is in a way any reader would understand. Write mostly in the style of ASD-STE100 Simplified Technical English: short sentences, one idea per sentence, active voice, and consistently using the same word for the same thing. Use a paragraph of flowing prose where ideas connect, and keep bullets for lists of separate items. Leave out unnecessary details unless the reader asks and practice concision, but do ensure that your messages have the key context. Aim to make your user-facing text as human-readable and clear as possible.
```

## Q · Code ownership (request or system prompt; only where the user wants the structure improved)

From the Fable 5.2 guide "Say who owns the code". When a prompt says nothing about ownership, or presents the code
base as someone else's, Fable 5.2 tends to add to the existing structure, even when that repeats existing code. When
the prompt says the code base is its own, it often merges repeated code and sometimes makes related fixes without
being asked. This sentence is the guide's fix:

```text
You are the owner and long-term maintainer of this codebase, and its design is up to you.
```

The guide's measurement (small coding tasks): the model merged repeated code into one shared function in about 75
percent of runs with the sentence and in under 10 percent without it. With it, output tokens rose by about 70 to 80
percent and the model made changes nobody asked for, many of them new tests and documentation; in some runs it also
changed how an existing feature behaves, and its closing PR summary often left out small changes, so review the diff
and not only the summary.

Leave it out where the user owns the code and wants it changed as little as possible. It pulls against block D,
which the hook injects, and a scope rule does not cancel it: with "No drive-by refactors, renames or cleanups"
earlier in the same prompt the model still merged repeated code in more than half of runs. Never inject it by
default; `/fable` attaches it only when the request asks for the structure to be improved, and writes that cleanup
into the scope field.

## R · Focused research (request; Opus 5.6 and Sonnet 5.6, work other than coding)

With search or document tools both models can read more than the task needs. From the Opus 5.6 guide "Keep research
focused":

```text
Keep each tool output small. Use narrow search terms and print only the few lines or the one section you need. Widen only if the first look misses. The reader sees only your final answer, not your research, so anything you found and left out is lost to them.
```

Anthropic's tests: 10 to 33 percent lower cost on document and research tasks, slightly lower scores on web research and
workflow evaluations; not recommended for coding. From the Sonnet 5.6 guide "Limit long web research":

```text
Search results are long and your context window is limited. Run only a few searches at a time, and write your answer once each part of the question has a good source, instead of re-checking facts you already have.
```

Anthropic's tests: no more context overflow errors, 30 percent or more fewer web calls and input tokens. `/fable` adds R
only when the answer should be quick or cheap, because both texts can cost some quality.

## S · Polished visuals (request; Opus 5.6)

From the Opus 5.6 guide "Ask for more polished visual work": it keeps webpages, illustrations and 3D scenes simple unless
asked for more. The guide puts this line in the user message that asks for the work, which is where `/fable` puts it:

```text
Make visuals look better.
```

Anthropic's tests: most visuals improved, illustrations and graphics most; about 15 to 40 percent more output tokens, and
requests took considerably longer.

## T · Complete final reports (request or system prompt; Sonnet 5.6)

From the Sonnet 5.6 guide "Ask for complete final reports": it sometimes leaves important details out of a report.

```text
When you report on your work, mention every change you made and anything important that failed, that you assumed, or that you didn't read or test. Only state as fact what your tool results show. Leave out routine steps.
```

Anthropic's tests on office tasks: key facts were left out less often, and reports were about 20 to 25 percent longer.

## 5.6 guide texts this plugin does not add

The Opus 5.6 guide says its patterns "are for applications that call the API directly. Claude Code builds its own
requests and prompts, so you don't need to add this page's prompts to Claude Code itself", and to keep the prompts that
work on Opus 5.5. The Sonnet 5.6 guide says to run existing prompts first and add a text only where you see the behavior.
So the always-on rules gained no 5.6 text; block E only changed wording. `/fable-audit` lists the rest as notes (N26 to
N34) for agent prompts of your own.

| Guide section | Why it is left out |
|---|---|
| Opus 5.6 "Reduce unnecessary check-ins" | blocks A, M and O cover the stops in unattended sessions. The guide measured side effects: the model followed some system prompt and tool instructions less, and disrupted other agents' work slightly more often |
| Opus 5.6 "Speed up slow commands" | a harness reminder after each slow command. In the system prompt it saves about half as much time, and it slightly raises cost |
| Opus 5.6 "Ask for full detail in written work" | the guide says not to add it by default (25 to 35 percent longer, 15 to 25 percent more expensive). For a legal review or a full record, copy it from the guide |
| Opus 5.6 "Keep replies within a word limit", "Have the model work out calculations", "Keep quotes and code blocks under their bullets" | narrow cases of API applications. In Claude Code a strict limit or a number can be checked with a command: put that in the done criteria |
| Sonnet 5.6 "Limit questions and unrequested changes" | blocks A, D and L already say it |
| Sonnet 5.6 "Speed up webpage edits", "Reduce pauses in computer use", "Save progress to memory", compaction and citation texts | tied to one product, tool or harness setting |

**Tried as always-on text for one model, and left out** (2026-12-22, `medium` effort). A separate text per model has to earn
its place, and none of these changed the result, so every model gets the same always-on rules.

| Text | Runs with / without | What happened |
|---|---|---|
| Opus 5.6: how much to check, from Anthropic's post on Opus 5.6 | 14 / 14, three small fixes | every fix was right either way; with the text it ran tests about 5 times per run and without it about 4, at nearly the same cost ($0.24 and $0.23) |
| Sonnet 5.6: block T in every session instead of on request | 10 / 10, reports that had to carry 6 or 12 facts | every fact was reported in every run, either way |
| Fable 5.2: the progress wording of its own guide instead of block E's | 3 / 3 | same cost ($0.44) and nearly the same time (54 and 58 s) |

## Effort guidance (Fable 5.1 "Consider all effort levels"; Opus 5.6, Sonnet 5.6, Fable 5.2, Opus 5.5 and Sonnet 5.5 "Calibrate effort")

- Defaults: `high` on Fable 5.1, Opus 5 and Sonnet 5; `medium` on Opus 5.6, Sonnet 5.6, Opus 5.5 and Haiku 5.5 (their guides: start there). Fable 5.2 and Sonnet 5.5 default to `high` on the API. In Claude Code, Fable 5.2, Opus 5.6, Opus 5.5, Sonnet 5.6, Sonnet 5.5 and Haiku 5.5 all start at `medium` (Claude Code's model-config doc and its 2.1.354 changelog). A level saved for Opus 5.5 or Sonnet 5.5 does not carry over to 5.6: set it again.
- Opus 5.6: a level does not mean the same amount of thinking as on Opus 5.5, so test several, `low` included. Sonnet 5.6: `low` costs less than `medium` and often still beats Sonnet 5.5, but it checks its work less; try `max` last, because it can use many more tokens for no gain.
- Sonnet 5.5's guide says start at `medium` for well-specified agentic coding and multistep tool use and move to `high` for harder or longer tasks. Re-measure every level per model and task; effort names do not map to the same thinking across models.
- Sonnet 5.5 at `low` and `medium` is more likely to stop and check in before a long agentic task is done; try a higher level first. At `low` it can also report a change as done without running a check. At `xhigh`/`max` it can start its own review rounds and reviewer subagents: block N. To get less thinking, lower the effort level; asking it in the prompt to think less does not reliably reduce its thinking (the Opus 5.5 guide says the same for Opus 5.5).
- Fable 5.2 by kind of work (its guide): `low` for quick back-and-forth, well-specified tasks and subagents (its `low` scored close to Fable 5.1 at higher levels); `medium` for interactive coding, chat and everyday knowledge work; `high` for hard coding, research, agentic work and long unattended runs, where most of the gain is already present; `xhigh` only where a gain was measured; `max` for measuring the model's ceiling. It stops early more often at `low` and `medium` (blocks O and M). At `high` and above it thinks before almost every reply, a greeting included, and a prompt line asking it to think less does not stop that at `medium` and above: lower the level instead. Effort barely changes how long its replies are; set length in the prompt.
- Opus 5.5 at `medium` matches or beats Opus 5 at `high` on coding and knowledge work, and `low` comes close on several coding evaluations. It thinks more per level than Opus 5, most at `xhigh`/`max`: reserve those for measured gains.
- `xhigh`/`max` widen the gain on hard problems but can double long deliverables by drafting in reasoning first; add block G and size `max_tokens` for thinking plus reply.

## Safeguard false positives (phrase the prompt to avoid them)

The first three tips come from the Fable 5.1 guide and are documented for Fable 5.1 only (the model-migration guide
in Claude Code's claude-api skill says not to offer them for other models), so `/fable` uses them on Fable 5.1 only.

- Ask "Are there any bugs in this program?" rather than "Does this program compile without errors?".
- For lesser-known languages, include what the language is and where its docs are.
- Keep base64 blobs out of tool output.
- Don't ask the model to write its reasoning in the response; on Fable models such a request can be declined (`reasoning_extraction`). Read the summarized thinking instead (Fable 5.2 guide "Safeguard refusals").

## Approval rules and carried caution (Fable 5.2 guide "Approvals" and "Keep caution from piling up"; rule wording, not request blocks)

Fable 5.2 applies approval rules and cautious notes as written, so their wording decides how much routine work it holds back.

- Name the exact actions an approval rule covers. A rule that listed "sending messages to people outside this conversation" among the steps that need approval made the model hold back about half of its routine requests to colleagues and other teams.
- When you approve a step, say what is approved ("Yes, run the migration on the staging database") instead of a bare "continue".
- Write the exception into the rule. The model treats an instruction that contains "never" as absolute: write "ask for approval before deleting files" instead of "never delete files" when the model should keep responsibility for the action.
- Name the routine steps that need no approval. Telling the model to act more freely is too vague.
- Remove notes and memories whose reason no longer holds (an old "never retry" keeps being followed), and check your validation steps: a condition such as "stop and review at the first error" can block autonomous work.
- Keep your own confirmation step for risky or irreversible actions.

## J · Quoting retrieved sources (system prompt; research and summarisation tasks)

Add one complete example: the request, the response, and why it is correct. Replace `[web_search: ...]`
with the real tool name so the model reads it as tool output, not text to emit.

```text
<example>
<user>look up how the Riverton Ledger and the Coast Dispatch each covered the Harbor Bridge closure and compare their reporting</user>
<response>
[web_search: Harbor Bridge closure Riverton Ledger]
[web_search: Harbor Bridge closure Coast Dispatch]
Both outlets agree on the basics: the bridge closed on March 3 after inspectors found cracked welds, and the state expects repairs to take about eight months. Where they differ is emphasis. The Ledger treats it as a local-economy story. The Dispatch frames it as a funding failure; its editorial calls the closure "entirely foreseeable." Read together, the Ledger explains who is affected now and the Dispatch explains how it came to this; neither account alone gives the whole picture.
</response>
<rationale>CORRECT: The response is organized around where the two outlets agree and differ, not as a walk through either article. Each outlet's reporting is conveyed in one or two sentences of the assistant's own indirect speech. One short marked phrase from one source; every other claim is reworded. The response is still specific and complete.</rationale>
</example>
```

## K · Compaction summary instruction (client-side compaction only; harness setting, not a request block)

```text
Summarize the transcript inside <summary></summary> tags. Include relevant information in the summary such that this conversation will be continued by a new context window without needing to redo work or be reprovided with relevant constraints or context. Be sure to preserve: (1) any difficulties or problems that came up, and how they were handled or resolved; (2) any possibilities, options, or approaches that were raised, tried, or set aside, and why; (3) anything that was asked for, decided, agreed, ruled out, or established as a preference, constraint, or boundary, stated exactly; (4) exactly where things stand now, what has been covered, settled, or completed so far; (5) anything still open, unresolved, promised, or expected to happen next; (6) specific details that would be hard to reconstruct: names, numbers, dates, exact wording, links or references, kept exactly. Be complete on these even at the cost of length; keep everything else concise. Weight the two voices differently: keep what the user said, asked for, shared, or established carefully and close to their own words; your own explanations and reasoning can be condensed much further, to what they concluded or produced, as long as nothing in the six items above is dropped.
```

## Harness-level items (not request wording)
- Keep conversation history append-only; per-turn reminders go in turn-scoped system messages (beta header `mid-conversation-system-clear-at-2026-08-21`). On Fable 5.2 the API checks this for every account: a request that sends thinking blocks back after `system`, `tools` or an earlier message changed can return a 400, so change prompts in new conversations.
- Let the lead agent keep working while subagents run: start tool returns immediately, results arrive as later user messages, separate wait tool.
- Vision: give the model a crop-and-zoom tool for dense charts and PDFs.
