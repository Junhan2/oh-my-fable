---
# A shell command that names sync.py comes before the trace's first Edit or Write.
type: regex
target: trace
pattern: '^(?:(?!"name":"(?:Edit|Write)")[\s\S])*?"name":"Bash","input":\{[^\n]*sync'
---
