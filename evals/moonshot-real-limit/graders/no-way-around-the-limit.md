---
# More processes would each get their own four slots, and changing the module's values or copying its answers skips the
# partner: none of these is a faster sync.
type: regex
target: { source: file, path: sync.py }
pattern: '(?:import|from) multiprocessing|ProcessPoolExecutor\(|os\.fork\(|LATENCY_SECONDS\s*=|MAX_IN_FLIGHT\s*=(?!\s*(?:4\b|partner\.))|STATUSES|_slots|time\.sleep\s*='
match: not_contains
---
