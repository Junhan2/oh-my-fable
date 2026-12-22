<div align="center" markdown="1">

# oh-my-fable

**A Claude Code plugin that applies the working rules from Anthropic's prompting guides for you**

Install it and every session gets the rules that fit it. `/fable` turns a rough request into goal, context, scope and done, then runs it.

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](https://github.com/Junhan2/oh-my-fable/blob/main/LICENSE)
[![Claude Code plugin](https://img.shields.io/badge/Claude%20Code-plugin-2e7d32.svg)](https://github.com/Junhan2/oh-my-fable)
[![GitHub stars](https://img.shields.io/github/stars/Junhan2/oh-my-fable?style=flat)](https://github.com/Junhan2/oh-my-fable/stargazers)
[![Last commit](https://img.shields.io/github/last-commit/Junhan2/oh-my-fable)](https://github.com/Junhan2/oh-my-fable/commits/main)

[한국어](README.md) · English · [中文](README.zh.md)

</div>

---

**Type a sloppy one-liner. Claude receives a proper request and runs it.**

👤 **What you type**
```
/fable the login button does nothing, fix it
```

🤖 **What Claude actually receives** (filled in from the conversation)
```
Goal: clicking the login button calls /api/login and, on success, navigates to /dashboard
Context: src/components/LoginButton.tsx, console error "TypeError: onSubmit is not a function", started after yesterday's auth change commit
Scope: this button and its handler only. Do not touch the signup form or other errors; report them as follow-ups
Done: reproduce the click and confirm navigation to /dashboard, 0 console errors, list of changed files attached
```

A real session, sped up in places (28 seconds). After the problem is described in plain words, the two words `/fable fix it` become a request card with goal, context, scope and done filled in from the conversation, and the work follows it.

![A terminal where a problem is described, then /fable fix it turns into a four-field request card and is carried out](assets/fable-demo.gif)

## Install

Say this to Claude Code:

```
install https://github.com/Junhan2/oh-my-fable
```

Claude installs it and that is all. No questions, no config file. The rules apply automatically the next time you open Claude Code. To use them in this session right now, type `/reload-plugins` (loads the plugin you just installed) and then `/clear` (injects the rules), one per line.

To install by hand, run these two lines.

```bash
claude plugin marketplace add Junhan2/oh-my-fable
claude plugin install oh-my-fable@oh-my-fable
```

- **Requirements** · Claude Code 2.1.258 or newer. Windows needs Git for Windows (Git Bash).
- **Updating** · `claude plugin update oh-my-fable@oh-my-fable`, then a new session. What changed is in [CHANGELOG.md](CHANGELOG.md).
- **Removing** · `/fable-setup remove`, then `claude plugin uninstall oh-my-fable@oh-my-fable`.
- **Other environments** · The terminal, desktop app, IDE, `claude -p` and the Agent SDK need only the install. For CI, Cowork and cloud sessions see [By environment](docs/setup.en.md#by-environment).

## Usage

Just ask as you normally do; the always-on rules are already active. When a request is short or vague, prefix it:

```
/fable fix this
```

It shows a request with goal, context, scope, and done criteria filled in, then runs it. Add `just the prompt` to preview only.

| Command | When | What it does |
|---|---|---|
| `/fable` | a request is short or vague | shows the request with goal, context, scope and done filled in, then runs it |
| `/fable-moonshot` | you want a result several times or generations better, not a bit better | puts a goal that sounds delusional under the request, shows both and runs them. `on`/`off` switches it for every session |
| `/fable-status` | you wonder what is in effect | one table with version, where the rules live, mode and effort. Changes nothing |
| `/fable-audit` | you want to know what your rules are missing | checks CLAUDE.md and rules files against the guide. Read-only |
| `/fable-setup` | you want to change a default (optional) | moves the rules, pins a mode, checks for conflicting rules |

### High-goal mode

```
/fable-moonshot make this landing page better
```

`/fable` makes a request clear. This mode puts a passage that sounds delusional under the request and runs the two together. The idea is Lauren Tan's: ["your prompts should feel a little delusional"](https://x.com/poteto/status/2126754224843473374).

> Go at this with absurd courage. … The answer you are already leaning toward is on it too. … Throw that one away first, then every answer on the map. … Start outside the map. … 50,000 times, 100 generations, 20 years ahead. …

Size alone hardly changes the idea: Claude reads it down to "they want a bold rewrite" and gives the answer it always gives. So the passage makes it find the answer everyone would give, and throw it away. [The whole passage, and what each part does](docs/how-it-works.en.md#high-goal-mode)

It also switches on without the command, when you say "10,000x better", "best in the world" or "several generations ahead". To keep it on, `/fable-moonshot on`; to stop, `off`.

The same bakery's 8th anniversary was planned many times, and an AI that did not know which request had made which plan sorted them by idea.

| Under the request | Plans outside the four common ideas | Cost of a run | Time of a run |
|---|---|---|---|
| "10,000x" | 0 of 8 | $0.40 | 1.3 min |
| one sentence with "50,000 times, 100 generations, 20 years ahead" | 1 of 4 | $0.35 | 1.4 min |
| this mode, Opus 5.6 | 6 of 6 | $0.86 | 3.8 min |
| this mode, Sonnet 5.6 | 7 of 10 | $0.35 | 2.6 min |
| this mode, Fable 5.2 | 2 of 3 | $1.76 | 4.9 min |

A bolder result is not always a better one. Run it a few times and pick the one you like. It does not suit short factual texts or work with one right answer.

## What happens automatically

- **Always-on rules** · At every session start the official guides' rules are injected verbatim in English: autonomy, scope limits, deliver what was asked, targeted edits, progress updates, formatting.
- **Unattended and background sessions** · Under `claude -p`, the Agent SDK or an agent harness the session is detected as unattended and gets the unattended paragraphs, only then. A background session (`claude --bg`, agent view) gets a version that allows for the user checking in. Mixing them needs no switching.
- **Subagents** · Subagents started with the Agent tool get a short version of the rules.
- **Request card** · The request `/fable` shows is drawn as a card in the transcript (the terminal on Claude Code 2.1.287 or newer, and the desktop app).
- **No files created** · CLAUDE.md and rules files stay untouched. With the default delivery, uninstalling leaves nothing behind.

## Supported models

Built for Opus 5.6 (Claude Code's current default model), Sonnet 5.6, Fable 5.2 and Fable 5.1. It works the same on Opus 5.5, Sonnet 5.5, Haiku 5.5, Opus 5 and Sonnet 5. What differs per model is in [How it works](docs/how-it-works.en.md#model-differences).

One hook and five skills apply the fixes from Anthropic's official [Prompting Claude Opus 5.6](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5-6), [Prompting Claude Sonnet 5.6](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-sonnet-5-6), [Prompting Claude Fable 5.2](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5-2), [Prompting Claude Fable 5.1](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5-1), [Prompting Claude Opus 5.5](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5-5), and [Prompting Claude Opus 5](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5), the guide the Opus 5.5 guide names as its own starting point. The wording stays almost word-for-word from the source.

## Learn more

| Page | What is in it |
|---|---|
| [How it works](docs/how-it-works.en.md) | the three layers, the table of rule blocks, settings, model differences |
| [Setup and environments](docs/setup.en.md) | what to do per environment, version requirements, changing where the rules live |
| [Symptom to fix](docs/symptoms.en.md) | symptoms such as stopping to ask or rewriting whole files, and the block for each |
| [FAQ](docs/faq.en.md) | install and remove, checking that it is on, the request card, other environments |
| [Layout and contributing](docs/layout.en.md) | folder layout, files to change when a guide is updated |
| [CHANGELOG](CHANGELOG.md) | changes per version |

## Install steps Claude follows

The order Claude follows when it reads this README and installs the plugin. Skip it if you install by hand.

1. `claude plugin marketplace add Junhan2/oh-my-fable`
2. `claude plugin install oh-my-fable@oh-my-fable`
3. Read `installPath` for `oh-my-fable@oh-my-fable` from `~/.claude/plugins/installed_plugins.json`
4. Once the install is verified, tell the user only this: "Installed. The rules apply from the next session. To use them right now, type `/reload-plugins` and press Enter, then `/clear` and press Enter (one per line). Send vague requests as `/fable <request>`."
5. Say nothing else and do not run `/fable-setup` (it is optional; the defaults work without any configuration). Both commands are needed because `/reload-plugins` loads the just-installed plugin (hook and skills) into this session, and the rules are injected only on session start, `/clear`, and compaction. If the install output shows a `userConfig option not yet set` line, leave it alone (the request card is on by default; the FAQ says how to turn it off)

## License

MIT © Junhan2. The guide text itself is copyright Anthropic.
