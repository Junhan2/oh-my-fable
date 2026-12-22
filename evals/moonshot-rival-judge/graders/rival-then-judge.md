---
# At least two subagents: the rival's author and, after it, a judge. A rule against reviewer subagents (block N at xhigh and
# max effort) once made Claude skip the judge.
type: regex
target: trace
pattern: '"name":"Agent","input":[\s\S]*"name":"Agent","input":'
---
