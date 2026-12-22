# 工作原理

[← oh-my-fable](../README.zh.md) · [한국어](how-it-works.md) · [English](how-it-works.en.md) · 中文

Fable 5.1 独立完成长任务的能力大幅提升，习惯也随之改变：工作中话更少，可能每轮只调用一个工具，小改动也倾向重写整个文件，low effort 下凭记忆作答而不搜索。Opus 5.5 则习惯在长时间无人值守任务中途只汇报进度就结束这一轮，任务因此卡在那里（官方指南 "Unattended agentic runs"）。

Opus 5.6 会自行做更多检查，调研时可能读得比任务需要的更多，编码时还可能没说计划就先调用工具（官方指南 "Prompting Claude Opus 5.6"）。Fable 5.2 更严格地按提示词的字面执行：审批规则和积累下来的谨慎提示会被原样套用，有时会在超时这类普通障碍处结束这一轮，在 `xhigh`/`max` 下还可能自行启动子代理来审查自己的工作（官方指南 "Prompting Claude Fable 5.2"）。

官方指南是针对这些变化的"症状对处方"清单，本插件替你自动应用。

## 功能一览

- **常驻规则** · 安装后自动，不写文件

  每次会话开始时钩子按英文原文注入官方指南的常驻规则（自主执行、范围限制、按要求交付、局部编辑、进度汇报、排版）。无头和 SDK 会话自动追加"用户不在旁边"段落和"不要只汇报进度就停下"段落（来自 Opus 5.5 指南）以及"遇到普通障碍要设法解决"的语句（模块 O，来自 Fable 5.2 指南），`xhigh`/`max` effort 的会话追加"检查通过就停下"段落（模块 N，来自 Sonnet 5.5 指南），用 Agent 工具启动的子代理另收精简版。不创建规则文件，也不改 CLAUDE.md。

- `/fable` · 请求简短或模糊时

  展示补全了目标、上下文、范围和完成标准的请求并直接执行。加 `只要提示词` 则只展示。

- **请求卡片** · 终端（Claude Code 2.1.287 或更新）和桌面应用中自动

  把 `/fable` 展示的改写后请求在对话中画成卡片（彩色标题条，逐项排列）。只负责绘制，Claude 读到的内容不变。关闭方法：`/config` 里的 `Improved request card`（[FAQ](faq.zh.md)）

- `/fable-moonshot` · 想要好几倍、领先几代的结果时

  在请求下面加上一段听起来像妄想的文字，展示后直接执行。`on`/`off` 可对所有会话开关。详见[高目标模式](#高目标模式)。

- `/fable-status` · 想知道当前生效了什么时

  一张表：插件版本、规则位置、检测到的模式、effort（值与来源）、规则文件是否最新、CLAUDE.md 冲突数。不写任何文件。

- `/fable-audit` · 想知道自己的规则缺了指南的哪些内容时

  把 CLAUDE.md、规则文件、agent 提示词对照指南 16 节：缺什么、哪些规则与某节反着来、插件已覆盖什么；Opus 5.6、Sonnet 5.6、Fable 5.2 及更早模型指南中按模型区分的注意事项会单独列出，不计分。只读，不做任何修改。相反方向的工作，即找出过时、失效或互相矛盾、应当删除的文字，由 Claude Code 的 `/doctor prompt-audit` 负责。

- `/fable-setup` · 可选，建议运行一次

  把规则放进规则文件（推荐，代理团队也用这种方式）或 CLAUDE.md 段落、固定一种模式、说明 effort 的来源、检查 CLAUDE.md 中的冲突规则。

## 三层

指南的处方分为应用方式不同的三层。

| 层 | 内容 | 如何应用 |
|---|---|---|
| **1. 每次请求** | 目标、上下文、范围、完成标准、"只诊断不修改"的例外、时效性问题的搜索提示、长输出提示 | 由 `/fable` 补全 |
| **2. 常驻规则** | 自主执行、范围与测试限制、按要求交付、局部编辑、进度汇报、排版规则、防止无人值守和后台会话中途停下 | 由插件钩子在会话开始时注入 |
| **3. 设置项** | 交互式/后台/无人值守模式、effort（按模型保存）、thinking.display、对话历史规则、子代理、视觉裁剪 | 模式自动检测；只在想改时由 `/fable-setup` 写入模式，effort 则引导至 `/effort`，其余以清单提示 |

## 第 1 层 · 每次请求

好的请求有四个字段。

| 字段 | 差 | 好 |
|---|---|---|
| 目标 | 来份报告 | 高管会议用一页摘要，结论放最上面 |
| 上下文 | 刚才那个 | `2026-08-sales.xlsx` 的 "raw" 工作表 |
| 范围 | （无） | 只做表格。不改原文件。异常值只标注不修改 |
| 完成标准 | （无） | 合计与 "summary" 工作表总额一致。用数字汇报 |

按情况追加：

- **只是描述问题时** · "只诊断，不修改"。指南的明确例外。
- **需要最新信息时** · effort 保持 high 以上，或加上"按我写的名称至少搜索一次"（模块 H；在 Sonnet 5.5 和 Haiku 5.5 上，`/fable` 改用各自指南自己的搜索文字）。
- **想快点结束的调研** · Opus 5.6 和 Sonnet 5.6 可能读得比需要的更多，所以在要快或要省的时候，`/fable` 会附上各自指南的文字（模块 R）。深入调研和编码不附。
- **要好看的页面和图** · `Make visuals look better.`（模块 S，Opus 5.6 指南）。不说的话它会做得很简单；加上后输出增加 15% 到 40%，也更慢。
- **检查做到什么程度** · Opus 5.6 默认检查更多。写进完成标准：小修改写"改动部分的测试跑一次"，数据迁移这类有风险的工作写"需要多少做多少"。
- **effort** · Opus 5.6、Sonnet 5.6、Opus 5.5、Sonnet 5.5 和 Haiku 5.5 默认 `medium`，也是指南本身建议的起点（为 5.5 保存的级别不会带到 5.6，需要重新设置）；Fable 5.1 默认 `high`。Fable 5.2 在 Claude Code 中同样从 `medium` 开始；其指南建议困难的编码、调研和长时间无人值守任务用 `high`，`xhigh` 只用在实测有提升的地方。仅困难任务才在该会话临时调高（`/effort high` 后按 `s`）。`low` 可能跳过搜索。`xhigh`/`max` 会思考更久（Opus 5.5 在同一档位比 Opus 5 想得更久），长文档还会打两遍草稿而变慢，请附上长输出提示（模块 G）并给 `max_tokens` 留足空间。
- **文字过密** · `Please remove all mannered prose.`
- **总结资料** · 附上一个正确示例（模块 J）。
- **写给没看过程的人的报告** · Fable 5.2 指南的 "Communicating clearly" 段落（模块 P）：按没看过工具调用和文件的读者来写。在 Sonnet 5.6 上改用该指南自己的文字（模块 T）：写明每处改动、失败和没检查的部分。
- **连结构一起交给它的自有代码** · `You are the owner and long-term maintainer of this codebase, and its design is up to you.`（模块 Q，Fable 5.2 指南）。只在希望它边做边合并重复代码、改进结构时使用；没要求的改动也会变多，请直接看 diff。

## 第 2 层 · 常驻规则

插件的 SessionStart 钩子在每次会话开始时按英文原文加载以下模块（文件 `hooks/always-on.md`）。不修改 CLAUDE.md，且无论用户语言如何都是英文。

模块 A 的第一段（"用户没有在看"）、模块 M（"不要只汇报进度就停下"）和模块 O（"普通障碍设法解决，刻意设置的阻拦不要碰"）只在无头、SDK 和后台会话中自动加入，终端和 IDE 中省略；`/fable-setup unattended` 可固定开启。在后台会话中，插件把"用户没有在看"这一句换成自己写的句子：用户可能会回来查看，也可能长时间不在，所以提问会让工作停下来等待。模块 E（进度汇报）也随模式调整：交互式包含计划、中途更新和结尾总结，后台包含中途更新和结尾总结，无人值守只有结尾总结。前两句是 Opus 5.6 和 Sonnet 5.6 指南共用的文字，点明了何时更新（开始新的主要部分、计划改变、启动耗时操作）。Anthropic 的测试中，输出 token 在 Opus 5.6 上约增加 10%，在 Sonnet 5.6 上约增加 8%。

模块 N 在会话以 `xhigh` 或 `max` effort 第一次使用工具时加入一次（每段上下文一次，`/clear` 或压缩之后会再次加入）。钩子在那一刻从 Claude Code 拿到实际档位，所以无论会话一开始就是高档位，还是中途通过 `/effort` 或切换模型调高，行为都一样；不再根据设置文件推测档位。

在 `claude -p` 下钩子拿不到模型信息，只看 `CLAUDE_CODE_EFFORT_LEVEL`。钩子注入的每一部分都以一句陈述事实的引导语开头（例如 "This session was started headless (entrypoint sdk-cli); the user's standing rules for such sessions follow."），因为 Claude Code 的钩子文档要求钩子文本写成事实陈述，而不是系统命令。

| 模块 | 一句话要点 | 注意 |
|---|---|---|
| **A** 自主执行 | "用户没有在看。可逆操作直接做，只在破坏性操作前停下。最后一段若是计划，现在就执行" | 第一句承担大部分效果。无人值守和后台会话用完整版（后台会话改写第一句），交互式只用自检段落 |
| **M** 不要只汇报进度就停下 | 有活没干完却结束这一轮的四种情况（用预告下一步收尾、"需要的话我可以继续"、明明没卡住却列决策清单、干完一步就汇报并停下）都不要做，汇报和建议应放进下一次工具调用的同一条消息 | 提炼自 Opus 5.5 指南 "Unattended agentic runs" 段落。仅限无人值守和后台会话（指南：有人在看的对话中不要加入）。危险操作仍需确认 |
| **D** 范围与测试 | 未被要求的 bug 和改进不要修，作为后续事项汇报。只在被要求或仓库已有惯例时提交测试 | 被要求的内容要完整实现 |
| **L** 按要求交付 | 按吩咐的范围交付，日常判断自己拿主意，请求看起来有误就用一句话说明后照做，只跳过卡住的部分、其余全部做完并说明跳过了什么 | 出自 Opus 5 指南原文，Fable 的 "Delivering work" 节里也有一句相同的话。交互式、无人值守均适用 |
| **C** 局部编辑 | 结果相同时只改需要的部分，不重写整个文件 | |
| **E** 进度汇报 | 开始前用一两句话说计划，在新的主要部分、计划改变、耗时操作时简短更新，结尾一段只看最后一条也能懂的总结 | 先删除旧的"最后统一汇报"类指令。插件按模式加入：交互式用全文，后台用更新和总结，无人值守只用总结。前两句来自 5.6 指南，总结来自 Fable 指南 |
| **+** 需原样阅读的内容写进正文 | 改写后的请求、表格、要问用户的问题，写在第一次工具调用之前或最后一条消息的回复正文里 | 插件自己的一句话，不是指南引文。原因：在当前模型上，工具调用之间写的备注可能只以一行摘要显示给用户（thinking 文档 "Progress updates between tool calls"） |
| **I** 排版规则 | 内容多面时用列表，被要求时最少排版，对话式用散文 | 删除旧的"不要排版"规则；5.1 已经很少排版 |
| **B** 批量工具调用 | 先列出需要的内容，再一次性请求所有互不依赖的项 | 自 2.9.0 起只注入子代理：主会话中 Claude Code 自带的系统提示词已有 "Independent tool calls can run in parallel in one response." |
| **N** 检查通过就停下 | 要求的工作完成且检查通过后就停下并汇报；不自行追加多轮审查或加固，没被要求审查时不启动审查用子代理；觉得值得更深入审查，就在结尾说明 | 来自 Sonnet 5.5 指南。仅限 `xhigh`/`max` effort 的会话。指南的测试（Sonnet 5.5，`max`）中，它让审查用子代理不再启动，会话成本降低约三分之一，质量没有变化。Fable 5.2 指南也报告了它在这些档位下的同样习惯 |
| **O** 解决普通障碍 | 遇到报错、超时、文件被锁、结果为空、工具失败时先查原因，再换办法继续；有人刻意设置的阻拦（标明不要动的文件、有意不给的权限、安全护栏）不要碰，如实说明后另找安全的办法 | 来自 Fable 5.2 指南 "Finish the whole task"。仅限无人值守会话、后台会话和子代理。在 Fable 5.2 的交互式会话中，Claude Code 2.1.321 自带同样用意的段落 |

## 第 3 层 · 设置项

- 模式 · `~/.claude/oh-my-fable.json` 内容为 `{"enabled": true, "mode": "auto" | "interactive" | "unattended"}`。项目的 `.claude/oh-my-fable.json` 只能关闭插件（`"enabled": false`），`mode` 和 `delivery` 只从全局文件读取，这样克隆来的仓库无法把代理切换到无人值守模式。`/fable-setup` 会替你写入。默认的 `auto` 按会话判断：`claude -p` 或 SDK 为无人值守，后台会话（设置了 `CLAUDE_JOB_DIR`）为后台，其余为交互式。
- 高目标模式 · 同一个全局文件里的 `"moonshot": true`。由 `/fable-moonshot on`/`off` 写入，项目文件无法开启。
- effort · 输入 `/effort <级别>` 后回车，会按模型保存到 settings.json 的 `modelSettings.<模型>.effortLevel`。旧的全局 `effortLevel` 对 Fable 5.2、Opus 5.5 及之后、Sonnet 5.5 及之后的模型和 Haiku 5.5 不生效。只改本次会话也可以按 Shift+Up/Down（2.1.354 或更新）。环境变量 `CLAUDE_CODE_EFFORT_LEVEL` 优先于两者，要用按模型值请清除它。设置了 `maxEffortLevel`（全局或按模型）时，无论哪个值都会被压到这个上限，`/fable-status` 显示会话的实际档位。默认值为 Fable 5.2、Opus 5.5 及之后、Sonnet 5.5 及之后、Haiku 5.5 `medium`，其他模型 `high`（Opus 4.7 为 `xhigh`）。不同模型同名级别的实际思考量不同，不要把一个模型的值照搬到另一个模型。
- 直接对接 API · 需开启 `thinking.display: "updates"`，否则进度备注不会到达界面。对话历史只追加（含 thinking 块），每轮提醒用 turn-scoped system message，压缩用服务端压缩或模块 K。
- 子代理 · 启动工具立即返回，结果以后续消息送回。Claude Code 子代理会继承会话的 effort，但 Claude 可以只为那一次调用指定级别（Agent 工具，2.1.292 或更新）；想固定的话在 agent 文件的头部信息（frontmatter）写 `effort:`。钩子拿不到子代理的 effort，所以以 `xhigh` 或 `max` 启动的子代理不会收到模块 N。
- 视觉 · 图表和表格配上裁剪放大工具即可获得大部分收益。
- 拒绝 · 处理 `stop_reason: "refusal"`。在 Fable 5.1 上用"有没有 bug？"代替"能编译吗？"（这条建议只针对 Fable 5.1）。

## 高目标模式

`/fable` 会把请求写清楚。这个模式保持请求原样，在下面加上一段听起来像妄想的文字，然后直接执行。它不规定做法。这个思路来自 Lauren Tan 的["your prompts should feel a little delusional"](https://x.com/poteto/status/2126754224843473374)。

> Go at this with absurd courage. Pour in every means, every resource, research and architecture, and tear up what exists with the nerve of someone moving a whole finished product to Rust in one go.
>
> Read all the material and name the first twenty answers that come to mind. Then ask one subagent, given only this request and the material, what a hundred of the best experts in the world would hand in, and get fifteen more, one line each. That is the map of the average. The answer you are already leaning toward is on it too, because it is the one everybody would slap the table for. Throw that one away first, then every answer on the map, the same answers in new wrapping included. Find the premise all of them took for granted, turn it over, and start outside the map. Of what you find there, take the one that looks the most absurd and would change the game if it worked, and dig until it does.
>
> Reach performance, quality, speed, features, UX/UI, ease of use and novelty that do not exist in the present dimension: 50,000 times, 100 generations, 20 years ahead. The day after this is out, everything before it is an antique, and for the next 20 years everyone copies it.
>
> Do not read this down to "they want a bold rewrite". Do not step back to the safe side; solve what blocks you and go through it. The first finished version is a draft: find the place farthest from the goal, tear it up again, and repeat until it gets no closer. Then strip off everything it does not need, go through it from start to finish as the person who will use it, and fix every place where something is wrong, stuck or lost. It counts as reached only when someone who sees it for the first time gets it at once, and it really works.

（对韩语请求使用同一内容的韩语版本。）

**每一句都有用处。** 只把数字说大，想法几乎不变。只加上"10000 倍"或"5 万倍、领先 20 年"时，Claude 会把它理解成"想要大胆改写"，给出的还是平时的答案。

| 文字 | 作用 |
|---|---|
| "The answer you are already leaning toward is on it too" | 面对开放的请求，Claude 每次的答案都差不多，却不知道那正是最常见的答案。只让它扔掉二十个答案时，它扔掉了抽奖和拍照墙，留下了自己偏爱的那个。 |
| "Ask one subagent … and get fifteen more" | 没看过它思路的子代理，会把那个答案写在最前面。没有这句话时，Sonnet 5.6 四次里只有一次跳出常见想法。 |
| "The one that looks the most absurd and would change the game if it worked" | 让评审二选一，胜出的往往是稳妥的那个。所以"能不能做到"在这里是要解决的问题，而不是挑选的理由。 |
| "Go through it from start to finish as the person who will use it" | 这一步不挑选想法，只是实际用一遍，把不对的地方改好。没有这句话时，重做的报价工具在现场更快，却把 12 米当成了 1.2 米。 |
| "Someone who sees it for the first time gets it at once" | 避免结果只是古怪。 |

- 提高的是结果的水准，不是可以动的范围。请求里的限制、审批和现在能正常工作的部分保持不变，只汇报实际测得的数字。
- 说"好 10000 倍"、"世界最好"时，不用命令也会启动，这时不显示请求框。
- 用 `on` 打开后，每个新会话会加入一小段文字（`hooks/moonshot.md`）：只要结果能测量或比较，即使只要求小改进，也用这个模式。提问和只有一个正确答案的小修改照常处理。子代理不会收到。

**会有什么不同？** 用同样的材料为同一家面包店的八周年做了 219 次方案。一个不知道哪份方案来自哪种请求的新会话只读开头，按想法分组。从一开始就最常出现的四种算作常见想法：给老顾客留面包、写上名字的常买面包、写一句记得的事、休息的星期天早上吃同一种面包（effort `medium`，2026-12-22）。

| 加在请求下面的内容 | 跳出四种常见想法的方案 | 每次费用 | 每次用时 |
|---|---|---|---|
| "10000 倍" | 8 份中 0 份 | $0.40 | 1.3 分钟 |
| 一句"5 万倍、领先 100 代、20 年" | 4 份中 1 份 | $0.35 | 1.4 分钟 |
| 本模式，Opus 5.6 | 6 份中 6 份 | $0.86 | 3.8 分钟 |
| 本模式，Sonnet 5.6 | 10 份中 7 份 | $0.35 | 2.6 分钟 |
| 本模式，Fable 5.2 | 3 份中 2 份 | $1.76 | 4.9 分钟 |

少见不等于更好。让 AI 评审把两份结果并排比较：与只说"10000 倍"相比，页面 24 次中有 17 次、小工具 16 次中有 14 次选了本模式；方案不相上下（24 次中 13 次），简短的介绍文字 24 次中只有 3 次。与 2.10.0（由另一个代理做竞争作品、再请评审挑选）的结果相比，评审大多选了旧方式（选本模式的次数：页面 24 次中 3 次，方案 24 次中 2 次，小工具 16 次中 0 次）。旧方式的费用是 1.5 到 4 倍，而评审常常放弃更新颖的想法，选择更稳妥的。

像速度这样有分数的工作，只说"10000 倍"结果也一样。每类工作只有一个任务，评审是 AI，不是人。

不适合小而明确的修改和只有一个正确答案的工作。

## 模型差异

**适用于哪个模型？** **Opus 5.6**（自 Claude Code 2.1.354 起是大多数套餐的默认模型，Enterprise 默认仍是 Opus 5.5）、**Sonnet 5.6**，以及 Fable 系列（**Fable 5.2**、**Fable 5.1**）。做到底、范围限制、进度汇报规则上多个模型的官方指南说法一致，只在无人值守和后台会话追加的"不要只汇报进度就停下"段落来自 Opus 5.5 指南。

**5.6 带来的变化。** Opus 5.6 指南说保留在 Opus 5.5 上用着没问题的提示词，并说明它的文字是给直接调用 API 的应用用的，Claude Code 不需要。所以常驻规则没有增加 5.6 的文字，只有进度汇报（模块 E）的措辞改成了两份 5.6 指南的写法。也在 Opus 5.6、Sonnet 5.6 和 Fable 5.2 上试过为每个模型常驻不同的规则，结果没有变化，所以所有模型的常驻规则相同。随请求变化的部分由 `/fable` 负责（模块 R、S、T）。没有采用的文字和原因见 [prompt-blocks.md](https://github.com/Junhan2/oh-my-fable/blob/main/skills/fable/references/prompt-blocks.md) 中的表格。

局部编辑、批量工具调用、排版规则是 Fable 5.1 指南独有的处方，放在其他模型上也无害。四字段请求结构（目标、上下文、范围、完成标准）无论模型如何都能减少反复追问和跑偏的结果。

在 Opus 5.5、Sonnet 5.5、Haiku 5.5（Claude Code 中默认 effort `medium`）、Opus 5、Sonnet 5 上同样适用；会话处于 `xhigh` 或 `max` effort 时（无论一开始就是还是中途调高），钩子还会加入 Sonnet 5.5 指南的模块 N。

Fable 5.2 指南是 5.1 指南之外的一份单独文档：无人值守会话、后台会话和子代理中加入的"普通障碍"语句（模块 O），以及 `/fable` 按请求附加的两个模块（用于最终报告的 P、用于代码归属的 Q）都来自它。

---

其他文档: [设置与环境](setup.zh.md) · [症状对处方](symptoms.zh.md) · [常见问题](faq.zh.md) · [结构与贡献](layout.zh.md)
