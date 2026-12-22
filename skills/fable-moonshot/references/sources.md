# Where the rules of high-goal mode come from

Read 2026-12-22. The wording in `SKILL.md` and `hooks/moonshot.md` is the plugin's own; these are the ideas behind it.

| Rule | Source | What it says |
|---|---|---|
| Ask for far more than seems reasonable | Lauren Tan (@poteto), [post of 2026-11-28](https://x.com/poteto/status/2126754224843473374) | "your prompts should feel a little delusional", with four examples: "make this 100x faster", "delete half the codebase without breaking anything", "turn every bug we've ever fixed into a property test", "find all implicit invariants, formally prove them or find counterexamples" |
| Treat the target as reachable, and use an outside judge | Felix Rieseberg (Anthropic), [How to be more ambitious](https://felixrieseberg.com/how-to-be-more-ambitious-a-tutorial-for-humans-with-models/), 2026-10-13 | "Pick unreasonable goals and tell the model that they're very reasonable"; "Do not ask the model to judge itself" |
| Work from the raw material with the field's own tools | the same tutorial, "Depth" | experts' methods and instruments, not only their vocabulary |
| Sort what is in the way into real, inherited and missing checks | Addy Osmani (Anthropic), [Your Ambition is your Agent's Bottleneck](https://x.com/addyosmani/status/2128026328871952420), 2026-12-02 | "Start with the hardest version you can check. You can skip rungs, but you can't skip the checks." |
| Write down what could not be done, for a newer model | the same article, "Keep an impossible list" | rerun it when models or checks improve |
| Give the goal and how it is scored, leave the method open | Anthropic, [Getting the most out of Opus 5.6](https://claude.dev/blog/getting-the-most-out-of-opus-5-6/), 2026-12-21, and [Unhobbling agent harnesses](https://claude.dev/blog/unhobbling-agent-harnesses/), 2026-12-08 | "when there's a score, a failing test, or a number to beat, give it that, but keep the rest open-ended" |
| A fresh subagent as the critic, with a limit on rounds | Getting the most out of Opus 5.6, "Use subagents for review" | "two rounds max" for work such as a page or a chart |
| One change, one measurement, keep or undo; a plateau means a new approach; never relax the target | Lauren Tan's [pstack](https://github.com/cursor/plugins/tree/main/pstack) (MIT), hillclimb playbook and the "explain the number" principle | baseline and check fixed before the first change |
| Another model checks the condition after every turn | Claude Code docs, [/goal](https://code.claude.com/docs/en/goal) | completion is decided "by a fresh model rather than the one doing the work" |

## What the evidence does and does not show

- None of the sources measures the effect of the goal's size on its own. A [fact check of Osmani's article](https://semanalia.com/posts/002-osmani/)
  found no measured 10x or 100x case in it.
- The failure to expect is a claim nobody checked. In [one developer's three runs](https://goremy.ai/blog/articles/delusional-prompting-ambitious-agent-goals)
  an agent reported a 13.7x advantage over another app; a fair rerun on production builds gave 2.8x. That is why the
  skill asks for the baseline first, a check that has been seen to fail, and a report of the best measured result.
- This plugin's own test (2026-12-22, Opus 5.6 at `medium`, Claude Code 2.1.354): one slow report script, three plain "make it
  faster" requests against five with the skill. On two files the runs never saw, every skill result was faster than every plain one
  (CPU time 0.9 to 1.2 s against 1.7 to 2.7 s, and 0.5 to 0.7 s against 1.2 to 2.2 s) at 2.3 times the cost. One task, and it
  does not separate the size of the goal from the other rules (measuring first, when to stop).
- It is the wrong tool for small, clear changes, for work whose result cannot be measured or compared, and when usage is tight.
