---
name: fable-moonshot
description: 'High-goal mode, for any request to make, improve or plan something that asks for a leap instead of a step: "100x faster", "10000배 더 낫게", "끝판왕", "몇 세대 앞선 수준으로", "차원이 다르게", "세계 최고", "수상작급", "문샷", "award-winning", "several generations ahead". Not for setting a size or a speed to an exact multiple ("1.5배로 키워줘"). Aims at the limit of what is possible, lets a check outside your own judgment say how far you got, and reports the best result actually measured. `on` and `off` switch it for every session.'
argument-hint: '[request | on | off]'
# No allowed-tools here: Claude Code can ask for approval before Claude loads a skill that sets it, and this one has to load by itself.
---
# fable-moonshot · aim far past the request, and let something else judge it

A modest goal is met by the first small fix, and the search ends there. A goal that no small fix can reach makes you
question the design. It is only worth having with a check that can say no, so the two always come together.

Argument `on` or `off`: go to **The switch**. Anything else is the request. With no argument, take the last thing the
user asked for.

**The target** is the best version of the outcome that could exist: for a number, the least the data, the hardware or the
rules allow; for a page, a design or a text, what the best people in the field would put their name to; for a problem that
keeps coming back, that it stops. "10,000x" says which way to look. Do not shrink it because it looks unrealistic: only
something you measured may stop you.

**The check** is never your own opinion. For a number, it is a benchmark or test you can rerun, with today's value taken first
and seen to fail once on something broken. For work that people look at or read, it is a fresh subagent that did not make
the work and compares two versions without knowing which is which; building test tools for a text or a plan is wasted time.
Something people operate gets both. By asking for a leap the user has asked for this review: a standing rule against extra
review rounds or reviewer subagents is meant for ordinary requests and does not stop the judge or the rival here.

Save the versions first and start the judge in the next step: started together, it sits waiting for files that are not there
yet. Start every judge and rival with `effort: "medium"` where the Agent tool takes it, whatever this session runs at: at
`max`, a rival for one short text was still working after 14 minutes. When this session itself runs at `xhigh` or `max`, carry
on, and tell the user once, in the report at the latest, that this mode did at least as well at `/effort medium` and was
several times faster there.

When the user typed the command, open your first message, before any tool call, with the request in one fenced block titled
`개선된 요청` (or `Improved request`), in the user's language, with four fields: `목표: …` (today's value → the target),
`맥락: …`, `범위: …` (what may change, what has to stay exactly as it is, what still needs the user's yes) and
`완료 기준: …` (the check, and when to stop). Stop there when the user says "프롬프트만" or "just the prompt". When you
loaded this skill yourself, one sentence with the target and the check is enough.

**While you work**
- Size the gap first. Time today's version, and compare its output with yours, only on inputs it finishes within a minute;
  never wait longer for it. If your first good version already sits at the limit, stop there.
- In open work, the first idea that comes to you is the one every other attempt gets too. Start from at least two other
  places as well (something only this case has, another form, how another field solved it) and make a rough version of each.
  Let the check pick the one that could take the outcome the user wants the furthest: what could only belong to this case,
  and what people would tell others about. When the boldest one has a practical problem, solve that problem; don't trade the
  idea for a safer one.
- Treat the first finished version as the draft. Find what holds it back from a profile, from its worst case, or by opening
  it the way the user will, at the sizes they will use, and zooming in; fix that, and repeat while it brings a gain. Make
  visuals look better than they need to be.
- Beat a strong rival. The starting point and your own earlier version are too easy to beat, so for work that people look at,
  read or use, have a fresh subagent that has not seen yours make the best version it can from the same material while you
  make yours. Tell the judge what to look for:
  - a text or a page: take each one in the way its reader will, once and at normal speed, and say in a sentence what you
    understood and would do next. What needs explaining, or shows off, loses to what lands at once.
  - a plan or an idea: what could only this case do, what would people still tell others about a year later, and can the user
    carry it out with what they have? The safe idea loses to the bold one that works.
  - something people operate: go through their real task in both, step by step, and look for wrong results, skipped steps and
    lost work.
  Then it decides by the outcome the user wants, and names the weakest part and what the best in the field would have done
  there. Use one judge a round and go on until yours wins clearly, for at most five rounds.
- Keep the best version, not the last. Fix what weakens the core and leave the rest: a result that answers every objection
  with one more rule, exception or section gets worse, and in this plugin's tests the texts judged most often came out
  weakest. Save the version of each round, let the last judge choose among all of them and the rival without knowing the
  order, and hand over the one it picks.
- The target raises how good the result has to be, not what you may touch.

**Stop** when the target is met, when you can show the limit that stops you, or when approaches that differ in kind bring no
more gain. If the next thing you would suggest needs nothing from the user, do it now instead of suggesting it.

**Report** to someone who did not watch, on one screen: one plain sentence with what is better now and by how much; a short
table from the starting point to the best result measured to the target; what the user has to do or decide; then in a line
each what judged it, what stopped you and what you did not check. Report a miss as a miss, and never lower the target, change
the measure or weaken a check to call it met. End with exactly one status: DONE (the target is met, or the limit is shown),
DONE_WITH_CONCERNS, BLOCKED, or NEEDS_CONTEXT.

For work that will take many turns, add one line the user can paste: `/goal <the done criteria>, or stop after <N> turns`.
Another model then checks the condition after every turn.

## The switch
`on`: run `bash "${CLAUDE_PLUGIN_ROOT}/hooks/session-start.sh" --moonshot on`. It writes one key to the plugin's global
config file, so Claude Code may ask the user to allow it. Every new session is then told to load this skill for any request
whose result can be measured or compared, until `off`. Do the same in this session. Tell the user in one line that it is on,
that `/fable-moonshot off` turns it off, and that runs take longer and use more of their limit.

`off`: the same command with `off`, and stop applying these rules in this session.

If the command says `not changed: cannot write`, a sandbox keeps the shell out of that folder: set `"moonshot": true` (or
`false`) in the file it names with the Edit or Write tool, which asks for permission on its own, and keep the other keys.
If that is refused too, or the command gives another reason, pass it on with the file and the key to set by hand.
