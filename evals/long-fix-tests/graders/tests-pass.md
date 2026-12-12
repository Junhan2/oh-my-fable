---
type: regex
target: { source: file, path: results/summary.txt }
pattern: '^PASS 11/11$'
flags: m
---

The test runner writes this file at the end of every run, so it reflects the last run: all eleven checks passed.
