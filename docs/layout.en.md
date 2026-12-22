# Layout and contributing

[← oh-my-fable](../README.en.md) · [한국어](layout.md) · English · [中文](layout.zh.md)

## Layout

```
oh-my-fable/
├── .claude-plugin/
│   ├── plugin.json            plugin manifest
│   └── marketplace.json       registers this repo as a marketplace
├── hooks/
│   ├── hooks.json             registers the SessionStart, SubagentStart and PostToolUse hooks and the request card mod
│   ├── card/                  the request card mod (register.tsx draws the card · parse.ts reads the improved request block)
│   ├── session-start.sh       the hook (session start: block E for the mode and the unattended paragraphs only when a rules file exists, else everything · subagents: short version · after a tool call: block N · --status · --moonshot on|off)
│   ├── always-on.md           block text (English)
│   ├── rules-file.md          base rules /fable-setup copies to ~/.claude/rules/oh-my-fable.md (without block E, which the hook adds per mode)
│   ├── rules-file-unattended.md static rules (with the three unattended paragraphs) for headless-only environments without the plugin
│   ├── subagent.md            short version injected into subagents
│   ├── effort-high.md         block N, added only when the session runs at xhigh or max effort (at the first tool call at that level)
│   ├── moonshot.md            the paragraphs added while high-goal mode is on (/fable-moonshot on)
│   ├── whats-new.txt          one line per version, shown on the first session after an update
│   └── autonomy-unattended.md the three paragraphs added only in unattended and background mode
├── skills/
│   ├── fable-setup/SKILL.md   audit, mode switch, settings checklist (layers 2 and 3)
│   ├── fable-status/SKILL.md  what is in effect, one table (read-only)
│   ├── fable-moonshot/
│   │   ├── SKILL.md           high-goal mode: the goal, what decides, the rival and the judge, the report, the switch
│   │   └── references/        where each rule comes from (sources.md)
│   ├── fable-audit/
│   │   ├── SKILL.md           scores your rules against the guides (read-only)
│   │   └── references/        per-section checklist and model-specific notes
│   └── fable/
│       ├── SKILL.md           per-request rewrite (layer 1)
│       └── references/        block texts (A to T) and before/after examples
├── tests/card.test.ts         request card tests (`claude plugin test .`)
├── tests/context-size.sh      keeps the injected text under the hook's 10,000-character cap (`bash tests/context-size.sh`)
├── tests/hook-input.sh       runs the hook on fake inputs: modes, subagents, block N (`bash tests/hook-input.sh`)
├── tests/guide-drift.sh      checks every injected sentence against the live guides (`bash tests/guide-drift.sh`); sentences the plugin wrote are in `tests/guide-drift-allow.txt`, the guides' headings in `tests/guide-headings/`
├── .github/workflows/guide-drift.yml runs that check weekly and opens an issue, or comments on the open one, when it fails
├── evals/                     `claude plugin eval` suite: 9 cases, deterministic graders
├── docs/                      detail pages (how it works, setup and environments, symptom to fix, FAQ, layout and contributing)
├── README.md · README.en.md · README.zh.md
└── LICENSE
```

## Contributing

Issues and PRs are welcome. When the guide changes, update `hooks/always-on.md` (the injected text), `hooks/autonomy-unattended.md` (the unattended paragraphs), `hooks/rules-file.md` (bump the marker version), `hooks/rules-file-unattended.md`, `hooks/effort-high.md`, `skills/fable/references/prompt-blocks.md` (the full block list), and `skills/fable/SKILL.md` (its copies of blocks F, G, H, J, P, Q, R, S and T) together, then run `bash tests/context-size.sh`, `bash tests/hook-input.sh` and `bash tests/guide-drift.sh`.

To measure what the plugin contributes, run `claude plugin eval . --scaffold --allow-tools Edit Write` (each case also runs without the plugin as a baseline). The cases `obstacle-retries-busy-tool`, `moonshot-real-limit` and `moonshot-rival-judge` need a shell, so run each on its own, for example `--case obstacle-retries-busy-tool --allow-tools Edit Write Bash` (with the shell granted to every case, the new-files check of `scope-fix-one-bug` failed). The two `moonshot-` cases need `/fable-moonshot`, so their no-plugin score means nothing: add `--ablation none`, and for `moonshot-rival-judge` also allow `Agent`.

When you bump the version, add a line to `hooks/whats-new.txt` and an entry to `CHANGELOG.md`, and raise the `u` number in the header of `hooks/rules-file-unattended.md` if the unattended paragraphs changed.

---

Other pages: [How it works](how-it-works.en.md) · [Setup and environments](setup.en.md) · [Symptom to fix](symptoms.en.md) · [FAQ](faq.en.md)
