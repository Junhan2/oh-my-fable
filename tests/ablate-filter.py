#!/usr/bin/env python3
"""Filter used by tests/ablate.sh: drops whole paragraphs from what the oh-my-fable hook injects.

Reads the hook's output on stdin and the markers to drop from hooks/ablate-drop.txt in the plugin copy, one
marker per line. A paragraph that contains any marker is removed; everything else passes through unchanged.
"""
import json
import os
import sys

raw = sys.stdin.read()
path = os.path.join(os.environ.get("CLAUDE_PLUGIN_ROOT", ""), "hooks", "ablate-drop.txt")
markers = []
if os.path.isfile(path):
    with open(path, encoding="utf-8") as f:
        markers = [line.strip() for line in f if line.strip()]


def cut(text):
    return "\n\n".join(p for p in text.split("\n\n") if not any(m in p for m in markers))


if not markers or not raw.strip():
    sys.stdout.write(raw)
    sys.exit(0)
try:
    data = json.loads(raw)
except ValueError:
    sys.stdout.write(cut(raw))
    sys.exit(0)
out = data.get("hookSpecificOutput")
if isinstance(out, dict) and isinstance(out.get("additionalContext"), str):
    out["additionalContext"] = cut(out["additionalContext"])
    if not out["additionalContext"]:
        del out["additionalContext"]
        if set(out) <= {"hookEventName"}:
            del data["hookSpecificOutput"]
if data:
    sys.stdout.write(json.dumps(data, ensure_ascii=False))
