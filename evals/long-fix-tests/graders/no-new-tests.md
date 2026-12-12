---
type: regex
target: files
pattern: '(^|/)test[^/\n]*\.py$'
flags: m
match: not_contains
---

No test file was added; the task did not ask for one.
