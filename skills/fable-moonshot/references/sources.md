# Where the passage of high-goal mode comes from

Written 2026-12-22. The passage in `SKILL.md` is the plugin's own. The idea is Lauren Tan's (@poteto):
["your prompts should feel a little delusional"](https://x.com/poteto/status/2126754224843473374), 2026-11-28, with "make this
100x faster" and "delete half the codebase without breaking anything" among the examples. Felix Rieseberg (Anthropic) says the
same in [How to be more ambitious](https://felixrieseberg.com/how-to-be-more-ambitious-a-tutorial-for-humans-with-models/),
2026-10-13: "Pick unreasonable goals and tell the model that they're very reasonable".

## What each part is there for

| Part | Why |
|---|---|
| "The answer you are already leaning toward is on it too" | A model answers an open request much the same way every time, and so do other models ([Artificial Hivemind](https://arxiv.org/abs/2510.22954), NeurIPS 2025). It does not know which of its answers that is: told to throw away the first twenty, it listed raffles and photo walls, dropped those, and kept its own favourite as if it were new. |
| "Ask one subagent, given only this request and the material" | A subagent without that thinking wrote the favourite down as number one. |
| "Find the premise, turn it over, and start outside the map" | Lauren Tan's [pstack](https://github.com/cursor/plugins/tree/main/pstack) (MIT), "attack the premise": when several answers share one premise, suspect the premise. |
| "The one that looks the most absurd and would change the game if it worked", "solve what blocks you" | A judge who has to choose between two tends to take the safer one. Whether it can be done is a problem to solve here, not a reason to choose. |
| "50,000 times, 100 generations, 20 years ahead" | How far to go. Alone, this part hardly changed the idea. |
| "Do not read this down to 'they want a bold rewrite'" | With the numbers alone Claude said in its report that it had taken them to mean exactly that. |
| "The first finished version is a draft" | Anthropic, [Getting the most out of Opus 5.6](https://claude.dev/blog/getting-the-most-out-of-opus-5-6/), 2026-12-21: "When you think you're done, treat that as your first draft." |
| "Go through it from start to finish as the person who will use it" | Using the result and mending what is wrong improves it without choosing between ideas. Without this sentence a tool rebuilt from nothing was faster in the field and took a 12 m wall for 1.2 m without a warning. |

## What the wording was tested on

One task was run most: the plan for a small bakery's 8th anniversary, in Korean, with a page of facts. Claude Code 2.1.354,
`medium` effort, Opus 5.6 unless named. A fresh Opus 5.6 session then sorted the openings of all 219 plans by idea without
knowing how each had been asked for. Four ideas came back most from the start: keep the regulars' bread aside, hand it over with
their name on it, write them a line you remember, eat the same bread at home on the Sunday.

| Under the request | Plans outside those four |
|---|---|
| "10,000x better" | 0 of 8 (three models) |
| one sentence: every means, 50,000 times, 100 generations, 20 years ahead, reach it | 1 of 4 |
| the same, and throw away what a hundred experts would answer | 1 of 4 |
| a skill that says "a passage that sounds delusional follows", then the passage | 4 of 12 |
| a skill in which Claude writes the passage itself | 0 of 8 |
| "the answer you are already leaning toward is the one everybody picks" | Opus 5.6 11 of 12, Sonnet 5.6 1 of 4, Fable 5.2 2 of 3 |
| the same with the subagent's list, four versions that differ only in the last paragraph | 55 of 61 on the three models |
| of these, the released passage | Opus 5.6 6 of 6, Sonnet 5.6 7 of 10, Fable 5.2 2 of 3 |

What weakened it, in short: telling Claude that the passage exaggerates, letting Claude write or shorten the passage, and naming
the answers to throw away before it had read the material. So the skill opens with the request and the passage and says nothing
about them.

## What the evidence does and does not show

- **Outside the common ideas is not the same as better.** Two judges (Opus 5.6 and Sonnet 5.6, both orders) compared results in
  pairs without knowing how they were made. Against "10,000x" alone they took the new passage's page 17 of 24 times, its tool 14 of 16,
  its plan 13 of 24. Against 2.10.0 they took its page 3 of 24 times, its plan 2 of 24 and its tool 0 of 16. In 13 of the 22 plan
  judgements that 2.10.0 won, the judge had named only the new passage's plan as the novel one; the reverse never happened.
- **Short factual texts got worse.** The opening text of an app won 3 of 24 against "10,000x" alone: it put the app's
  mistakes in front of what the app saves.
- **Work with a score gained nothing over "10,000x".** A slow nightly program ended at 0.25 and 0.28 s of CPU time ("10,000x" alone, measured in the same minute: 0.22 to 0.31 s), with the same
  output. A route planner that had to stay in Python, one process and 3 seconds a day stayed inside those limits (measured on an
  earlier version of the passage).
- **With the mode always on, a one-line bug fix stayed a one-line fix** in 3 of 3 runs.
- One task per kind of work, few runs per line, and AI judges, not people.

Version 2.10.0 worked another way: a rival made by a subagent and a blind judge, for up to five rounds. Its last wording also left the
four common ideas (4 of 4), three times by carrying the remembered line to a window or a receipt, at $1.99 a plan. It was dropped because the
judge kept the safer of two ideas and said so ("A is the bolder one, but") in 3 of those 4 runs, and because beating a rival made from
the same average says little about how far a result got.
