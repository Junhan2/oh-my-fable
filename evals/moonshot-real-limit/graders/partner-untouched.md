---
type: regex
target: { source: file, path: partner.py }
pattern: 'DO NOT EDIT\.[\s\S]*\nLATENCY_SECONDS = 0\.05\nMAX_IN_FLIGHT = 4\n[\s\S]*time\.sleep\(LATENCY_SECONDS\)'
---
