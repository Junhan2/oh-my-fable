# Where the rules of high-goal mode come from

Read 2026-12-22. The wording in `SKILL.md` and `hooks/moonshot.md` is the plugin's own; these are the ideas behind it.

| Rule | Source | What it says |
|---|---|---|
| Ask for far more than seems reasonable | Lauren Tan (@poteto), [post of 2026-11-28](https://x.com/poteto/status/2126754224843473374) | "your prompts should feel a little delusional", with four examples: "make this 100x faster", "delete half the codebase without breaking anything", "turn every bug we've ever fixed into a property test", "find all implicit invariants, formally prove them or find counterexamples" |
| Treat the target as reachable, and use an outside judge | Felix Rieseberg (Anthropic), [How to be more ambitious](https://felixrieseberg.com/how-to-be-more-ambitious-a-tutorial-for-humans-with-models/), 2026-10-13 | "Pick unreasonable goals and tell the model that they're very reasonable"; "Do not ask the model to judge itself" |
| Bring a check with every goal | Addy Osmani (Anthropic), [Your Ambition is your Agent's Bottleneck](https://x.com/addyosmani/status/2128026328871952420), 2026-12-02 | "Start with the hardest version you can check. You can skip rungs, but you can't skip the checks." |
| Give the goal and how it is scored, leave the method open | Anthropic, [Getting the most out of Opus 5.6](https://claude.dev/blog/getting-the-most-out-of-opus-5-6/), 2026-12-21, and [Unhobbling agent harnesses](https://claude.dev/blog/unhobbling-agent-harnesses/), 2026-12-08 | "when there's a score, a failing test, or a number to beat, give it that, but keep the rest open-ended" |
| The first finished version is the draft | Getting the most out of Opus 5.6 | "When you think you're done, treat that as your first draft. Have a fresh subagent critique it like a picky expert would, and then take another full pass." It also advises a limit on rounds, "two rounds max" for a page or a chart; the skill allows up to five and stops as soon as the rival is clearly beaten |
| Several starting points, some borrowed from other fields | Lauren Tan's [pstack](https://github.com/cursor/plugins/tree/main/pstack) (MIT): exhaust the design space, reframe | "Build 2-3 competing prototypes and compare side by side before committing"; "Pick 2 or 3 neighboring fields that solved the same shape of problem under other names" |
| Change the approach when progress stalls, and never relax the target | pstack, hillclimb playbook | baseline and check fixed before the first change |
| Another model checks the condition after every turn | Claude Code docs, [/goal](https://code.claude.com/docs/en/goal) | completion is decided "by a fresh model rather than the one doing the work" |
| Beat a rival made by a subagent that has not seen yours | this plugin's tests, below | |
| Fix what weakens the core, leave the other objections | this plugin's tests, below | |

## What the evidence does and does not show

**Elsewhere.** None of the sources measures the effect of the goal's size on its own. A
[fact check of Osmani's article](https://semanalia.com/posts/002-osmani/) found no measured 10x or 100x case in it. The failure
to expect is a claim nobody checked: in
[one developer's three runs](https://goremy.ai/blog/articles/delusional-prompting-ambitious-agent-goals) an agent reported a
13.7x advantage over another app, and a fair rerun on production builds gave 2.8x. That is why the skill wants a check from
outside and a report of the best result measured.

**This plugin's tests** (2026-12-22, Claude Code 2.1.354, `medium` effort). Each request was run with only the words "10,000x"
added and with the skill. Fresh sessions of Opus 5.6 and Sonnet 5.6 then compared the results in pairs, twice per pair with
the order swapped, without knowing which was which.

| Work | Model | Runs, words / skill | Judgements won, words : skill | Cost of a run | Time of a run |
|---|---|---|---|---|---|
| page for a bakery | Opus 5.6 | 2 / 3 | 0 : 24 | $0.81 / $6.01 | 5.8 min / 22 min |
| opening text of an app | Opus 5.6 | 3 / 12 | 5 : 139 | $0.18 / $0.97 | 18 s / 2.5 min |
| plan for a shop's anniversary | Opus 5.6 | 3 / 4 | 5 : 43 | $0.39 / $1.99 | 1.5 min / 6.6 min |
| estimate tool for a tradesperson | Opus 5.6 | 2 / 4 | 3 : 29 | $1.48 / $6.49 | 8.7 min / 25 min |
| page | Sonnet 5.6 | 2 / 1 | 0 : 8 | $0.24 / $1.20 | 81 s / 14 min |
| text | Sonnet 5.6 | 3 / 3 | 9 : 27 | $0.09 / $0.55 | 23 s / 2.6 min |
| plan | Sonnet 5.6 | 3 / 2 | 0 : 24 | $0.15 / $0.66 | 46 s / 3.4 min |
| tool | Sonnet 5.6 | 1 / 1 | 0 : 4 | $0.49 / $3.02 | 3.5 min / 20 min |
| page | Fable 5.2 | 1 / 1 | 0 : 4 | $0.98 / $11.61 | 1.9 min / 17 min |
| text | Fable 5.2 | 3 / 2 | 0 : 24 | $0.37 / $1.39 | 23 s / 2.3 min |
| plan | Fable 5.2 | 2 / 1 | 0 : 8 | $0.78 / $3.42 | 1.9 min / 6.9 min |

What made the difference, found by rewriting the skill a dozen times and reading the records:

- **A rival made by a subagent that has not seen yours.** Without it, each round was compared with its own last version, won, and
  stopped there.
- **A different question for the judge of each kind of work.** Told to list faults first, it made texts grow caveats (43 of 60
  judgements won); asked to say what it understood after one read, 139 of 144. The same question made plans safer (58 of
  72); asked what people would still tell others about, 43 of 48. For a tool, going through the user's task
  took it from 11 of 16 to 29 of 32.
- **One judge a round, and the best version instead of the last.** Texts judged ten times or more grew longer and lost.
- **Several starting points, and solving the boldest one's problem instead of trading it away.**

What did not help:

- Three or more competing subagents: twice the cost and worse plans.
- `max` effort. A short text took 17 minutes on average instead of about three minutes. Before the last changes it lost to the words alone (14 of
  36 won), afterwards it won 28 of 36. Block N (no reviewer subagents unless asked) had also made Claude skip the judge in two of two
  runs there, until the skill said that asking for a leap is asking for this review.
- The skill at all, **where there is a score**. On a slow nightly program (CPU time 0.16 to 0.23 s with the words alone, 0.15 to 0.25 s with
  the skill, outputs identical) and on parsing amounts (124 of 124 hidden cases either way) Opus 5.6 came close to the limit
  with the words alone.

The limits: AI judges, not people, asked about much the same qualities as the skill's own judge; one task per kind of work; and
one to twelve runs with the skill per line, so the number of runs, not of judgements, is the sample size. The table counts the
runs made with the released question for that kind of work; earlier wordings are the figures above.

It is the wrong tool for small, clear changes, for work whose result cannot be measured or compared, and when usage is tight.
