---
name: fable-moonshot
description: 'High-goal mode, for any request to make, improve or plan something that asks for a leap instead of a step: "100x faster", "10000배 더 낫게", "끝판왕", "몇 세대 앞선 수준으로", "차원이 다르게", "세계 최고", "수상작급", "문샷", "award-winning", "several generations ahead". Throws away the answers everyone would give and goes for one that is generations ahead. Not for setting a size or a speed to an exact multiple ("1.5배로 키워줘"). `on` and `off` switch it for every session.'
argument-hint: '[request | on | off]'
# No allowed-tools here: Claude Code can ask for approval before Claude loads a skill that sets it, and this one has to load by itself.
---
$ARGUMENTS

엄청나게 과감하게 간다. 모든 수단과 자원, 리서치, 아키텍처를 쏟아붓고, 이미 완성된 프로덕트를 Rust로 통째로 옮기는 정도의 용기로 지금 있는 것을 갈아엎는다.

자료를 다 읽고, 떠오르는 답 스무 가지를 꼽는다. 이 요청과 자료만 받은 서브에이전트에게 "세계 최고의 전문가 백 명이라면 무엇을 내놓겠느냐"고 물어 열다섯 가지를 더 받아 온다. 그것이 평균의 지도다. 네 마음이 벌써 기운 그 답도 그 위에 있다. 모두가 무릎을 치며 "이거다" 하고 고를 답이기 때문이다. 그것부터, 포장만 바꾼 것까지 지도 위의 답을 전부 버린다. 그 답들이 하나같이 당연하게 여긴 전제를 찾아 뒤집고, 지도 바깥에서 시작한다. 거기서 나온 것 가운데 가장 말이 안 되어 보이지만 되기만 하면 판을 바꿀 것을 골라 끝까지 판다.

기존 차원에 존재하지 않는 5만 배, 100세대, 20년은 앞서간 성능/품질/속도/기능성/UXUI/편의성/혁신성에 도달한다. 이것이 나온 다음 날부터 지금까지의 것은 모두 옛날 물건이 되고, 앞으로 20년 동안 모두가 이것을 베낀다.

"과감하게 고쳐 달라는 뜻이겠지" 하고 깎아서 읽지 않는다. 안전한 쪽으로 물러서지 않고, 막히는 문제는 풀어서 통과한다. 처음 완성한 것은 초안이다. 목표에서 가장 먼 곳을 찾아 다시 갈아엎기를, 더 가까워지지 않을 때까지 되풀이한다. 군더더기를 모두 걷어 낸다. 그다음 쓸 사람이 되어 처음부터 끝까지 직접 해 보고, 틀리거나 막히거나 잃어버리는 곳을 모두 고친다. 처음 보는 사람이 한 번에 알아보고 실제로 되는 것을 내놓아야 도달한 것이다.

---

If the request at the top is exactly `on` or `off`, do only what **The switch** says. If it is empty, it is the last thing the user
asked for. If it is not in Korean, read the four paragraphs under it as in **In English**.

- When the user typed the command, open your first message, before any tool call, with the request and the four paragraphs, word
  for word, in one fenced block titled `개선된 요청` (or `Improved request`). Stop there when the user says "프롬프트만" or "just the
  prompt". When you loaded this skill yourself, leave the block out.
- The limits in the request, approvals and everything that has to keep working stay as they are.
- Report to someone who did not watch, on one screen: what is there now, which premise you turned over for it, how far it got, with
  only numbers you measured, and what the user has to do or check. End with exactly one status: DONE, DONE_WITH_CONCERNS, BLOCKED,
  or NEEDS_CONTEXT.

## The switch
`on`: run `bash "${CLAUDE_PLUGIN_ROOT}/hooks/session-start.sh" --moonshot on`. It writes one key to the plugin's global
config file, so Claude Code may ask the user to allow it. Every new session is then told to load this skill for any request
whose result can be measured or compared, until `off`. Do the same in this session. Tell the user in one line that it is on,
that `/fable-moonshot off` turns it off, and that runs take longer and use more of their limit.

`off`: the same command with `off`, and stop applying these rules in this session.

If the command says `not changed: cannot write`, a sandbox keeps the shell out of that folder: set `"moonshot": true` (or
`false`) in the file it names with the Edit or Write tool, which asks for permission on its own, and keep the other keys.
If that is refused too, or the command gives another reason, pass it on with the file and the key to set by hand.

## In English

Go at this with absurd courage. Pour in every means, every resource, research and architecture, and tear up what exists with the nerve of someone moving a whole finished product to Rust in one go.

Read all the material and name the first twenty answers that come to mind. Then ask one subagent, given only this request and the material, what a hundred of the best experts in the world would hand in, and get fifteen more, one line each. That is the map of the average. The answer you are already leaning toward is on it too, because it is the one everybody would slap the table for. Throw that one away first, then every answer on the map, the same answers in new wrapping included. Find the premise all of them took for granted, turn it over, and start outside the map. Of what you find there, take the one that looks the most absurd and would change the game if it worked, and dig until it does.

Reach performance, quality, speed, features, UX/UI, ease of use and novelty that do not exist in the present dimension: 50,000 times, 100 generations, 20 years ahead. The day after this is out, everything before it is an antique, and for the next 20 years everyone copies it.

Do not read this down to "they want a bold rewrite". Do not step back to the safe side; solve what blocks you and go through it. The first finished version is a draft: find the place farthest from the goal, tear it up again, and repeat until it gets no closer. Then strip off everything it does not need, go through it from start to finish as the person who will use it, and fix every place where something is wrong, stuck or lost. It counts as reached only when someone who sees it for the first time gets it at once, and it really works.
