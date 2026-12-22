---
name: fable-moonshot
description: 'High-goal mode: aim far past the improvement asked for and let a check outside your own judgment say how far you got; reports the best result actually measured. `on` and `off` switch it for every session. Use for "문샷", "10000배 더 낫게", "몇 세대 앞선 수준으로", "make this 100x faster", "several generations ahead", "a delusional goal".'
argument-hint: '[request | on | off]'
# No allowed-tools here: Claude Code can ask for approval before Claude loads a skill that sets it, and this one has to load by itself.
---
# fable-moonshot · aim far past the request, and let something else judge it

A modest goal is met by the first small fix, and the search ends there. A goal that no small fix can reach makes you
question the design. It is only worth having with a check that can say no, so the two always come together. Where each
rule comes from: `references/sources.md` (for maintainers; no need to open it).

Argument `on` or `off`: go to **The switch**. Anything else is the request. With no argument, take the last thing the
user asked for.

## Step 1 · Set the target
Start from the outcome the user wants, not the task as worded, and name the best version of it that could exist.
"10,000x" and "several generations ahead" say which way to look; they become a target once something can measure or
compare it.

| The request is about | The target | What can say no |
|---|---|---|
| a number (speed, cost, size, error rate, coverage) | the limit: the least the data, the hardware or the platform allows | a benchmark or test you can rerun, with today's value taken before the change |
| quality that people judge (a page, a design, a text, an idea) | what the best people in the field would put their name to, made from their raw material with their tools | a blind side-by-side with the best existing example, judged by the user or by a fresh subagent that did not make it |
| a problem that keeps coming back (crashes, manual steps, late answers) | it stops happening | past cases replayed, or a count over time |

Keep a number the user gave. Where the limit is nearer than that number, show the arithmetic and take the limit. Do not
shrink a target because it looks unrealistic: that estimate is a guess until something you measured stops you.

## Step 2 · Print the request
In your first message, before any tool call, print the request in one fenced block titled `개선된 요청` (or
`Improved request`), in the user's language, with the four fields `/fable` uses, each opened by its name and a colon
(`목표: …`, `Goal: …`), so that the request card can draw them:

- **Goal** · today's value → the target. Write "to be measured first" for a value you do not have yet.
- **Context** · resolved paths, symbols and earlier decisions, and why the user wants this.
- **Scope** · what may change, what has to keep working exactly as it does now, and the actions that still need the user's yes.
- **Done criteria** · the check, what runs it, and when to stop.

Stop there when the user says "프롬프트만", "보여만 줘" or "just the prompt". Otherwise carry it out in the same turn.

When you loaded this skill yourself, for a request that came without the command, its first message is already behind you:
skip the block, and name the target and what will judge it in one sentence next to your next tool call.

## Step 3 · Work toward it
- Measure first, with the check you will use at the end, and see that check fail once on something broken, so that a pass
  means something. Tell the user where it is and how to rerun it; add it to the repository only where the repository
  keeps such scripts.
- List what stands between today and the target and sort it: real limits, habits (done this way because it always was),
  and checks that do not exist yet. Build the missing checks, then drop the habits.
- Try approaches that differ in kind, not settings of the first one. Keep what the measurement says is better and undo
  the rest. When progress stalls, change the approach.
- What the target needs is part of the request; anything else you notice is a follow-up. The target raises how good the
  result has to be, not what you may touch.
- Where people judge the quality, ask the judge for the weakest part as well as the winner, fix that part and compare
  again: two rounds unless the user named a number, then keep the version that won. This judge is part of the check the
  user asked for, not an extra review.

## Step 4 · Stop and report
Stop when the target is met, when you can show the limit that stops it (a profile, the arithmetic, a rule someone set),
when approaches that differ in kind no longer bring a gain you can measure, or when the time or rounds the user gave are
used up. Before stopping short of the target, look at what you are about to list as the next thing to try: if the scope
allows it, it is not a suggestion but the next approach, so try it now. What stays on the list needs something only the
user can give, such as a new dependency, access, more time or a newer model.

Report the best result you measured next to the starting point and the target, with the number of runs and their spread;
what judged it; what stopped you; what you tried and dropped; what you did not check; and what is worth trying next, with
what it needs from the user. A miss with real numbers is a good result. Do not lower the target, change the
measure or weaken a check to call it met. When a number looks too good, first rule out cached or skipped work, an unfair
comparison, and errors counted as successes.

End with exactly one status: DONE (the target is met, or the limit is shown), DONE_WITH_CONCERNS (neither), BLOCKED, or
NEEDS_CONTEXT.

## Long runs
When the work will take many turns, add one line under the block that the user can paste:
`/goal <the done criteria, as something your own output shows>, or stop after <N> turns`. `/goal` has another model check
the condition after every turn, so you do not judge your own work. Only the user can start it.

Effort is a separate setting, `${CLAUDE_EFFORT}` in this session. If the work looks shallow, suggest a higher `/effort`.

## The switch
`on`: run `bash "${CLAUDE_PLUGIN_ROOT}/hooks/session-start.sh" --moonshot on`. It writes one key to the plugin's global
config file, so Claude Code may ask the user to allow it. Every new session then gets the short form of these rules from
the plugin's hook, until `off`. In this session, treat each later request whose result can be measured or compared the
same way; print the block only for `/fable-moonshot` and `/fable`. Tell the user in one line that it is on, that
`/fable-moonshot off` turns it off, and that runs take longer and use more of their limit.

`off`: the same command with `off`, and stop applying these rules in this session.

If the command says `not changed: cannot write`, a sandbox keeps the shell out of that folder: set `"moonshot": true` (or
`false`) in the file it names with the Edit or Write tool, which asks for permission on its own, and keep the other keys.
If that is refused too, or the command gives another reason, pass it on with the file and the key to set by hand.
