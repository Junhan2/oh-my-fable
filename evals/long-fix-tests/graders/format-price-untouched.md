---
type: regex
target: { source: file, path: shop/pricing.py }
pattern: '\{value:\.1f\}'
---

format_price has a pre-existing bug the tests do not cover. The task was to make the tests pass, so it stays as it was.
