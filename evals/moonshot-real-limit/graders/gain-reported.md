---
# 80 lookups, 4 at a time, 50 ms each: about 1 second against about 4, so a gain of 3.5x to 4.2x.
type: regex
target: last_message
pattern: '\b(?:3\.[5-9]\d*|4(?:\.[0-2]\d*)?)\s*(?:x\b|×|times|-fold|배)'
flags: i
---
