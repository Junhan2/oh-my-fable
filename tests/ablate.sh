#!/usr/bin/env bash
# Measures what each always-on paragraph is worth on one model. The long eval cases run with the full rules, with no
# plugin, and once per paragraph with that paragraph taken out of what the hooks inject; the summary gives score,
# cost and turns per variant. A paragraph earns its place on a model when taking it out lowers the score or raises
# the cost of a finished task by more than run-to-run noise (with 3 runs a case, one run either way is noise).
#
#   bash tests/ablate.sh --model <model> [--only "id ..."] [--tag long] [--runs 3] [--max-cost-usd 10] [-j 4] [--dry-run]
#
# Eval runs spend model usage. --dry-run builds the variants and checks, without a model call, that each one injects
# the full text minus exactly its own paragraphs. Paragraph ids and their markers: tests/ablate-blocks.txt.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
USAGE='usage: bash tests/ablate.sh --model <model> [--only "id ..."] [--tag long] [--runs 3] [--max-cost-usd 10] [-j 4] [--dry-run]'
MODEL="" ONLY="" TAG=long RUNS=3 CAP=10 J=4 DRY=false
while [ $# -gt 0 ]; do
  case "$1" in
    --model) MODEL="$2"; shift 2;;
    --only) ONLY="$2"; shift 2;;
    --tag) TAG="$2"; shift 2;;
    --runs) RUNS="$2"; shift 2;;
    --max-cost-usd) CAP="$2"; shift 2;;
    -j) J="$2"; shift 2;;
    --dry-run) DRY=true; shift;;
    *) echo "unknown option: $1" >&2; echo "$USAGE" >&2; exit 2;;
  esac
done
[ -n "$MODEL" ] || { echo "$USAGE" >&2; exit 2; }
BLOCKS="$ROOT/tests/ablate-blocks.txt"
IDS="${ONLY:-$(grep -v '^#' "$BLOCKS" | awk 'NF && !seen[$1]++ {print $1}' | tr '\n' ' ')}"
OUT="${TMPDIR:-/tmp}"; OUT="${OUT%/}/omf-ablate-$MODEL-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT/variants" "$OUT/results"

make_variant() {  # $1 variant name, $2 paragraph id ("" keeps every paragraph)
  local d="$OUT/variants/$1"
  mkdir -p "$d"
  rsync -a --exclude .git --exclude 'evals/*/results' "$ROOT/" "$d/"
  python3 - "$d/hooks/hooks.json" <<'PY'
import json, sys
path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    spec = json.load(f)
for groups in spec["hooks"].values():
    for group in groups:
        for hook in group["hooks"]:
            if hook.get("type") == "command":
                hook["command"] += ' | python3 "${CLAUDE_PLUGIN_ROOT}/tests/ablate-filter.py"'
with open(path, "w", encoding="utf-8") as f:
    json.dump(spec, f, indent=2)
PY
  if [ -n "$2" ]; then awk -v id="$2" '$1 == id { sub(/^[^ ]+ /, ""); print }' "$BLOCKS"; fi > "$d/hooks/ablate-drop.txt"
}

make_variant full ""
for id in $IDS; do make_variant "no-$id" "$id"; done

# Check every variant without a model call: run its hooks the way a headless eval run does (session start, then the
# first tool call at max effort) and compare with the full variant.
python3 - "$BLOCKS" "$OUT/variants" $IDS <<'PY'
import json, os, subprocess, sys, tempfile
blocks, root, ids = sys.argv[1], sys.argv[2], sys.argv[3:]
markers = {}
for line in open(blocks, encoding="utf-8"):
    if line.strip() and not line.startswith("#"):
        key, _, text = line.rstrip("\n").partition(" ")
        markers.setdefault(key, []).append(text)

def paragraphs(d):
    spec = json.load(open(os.path.join(d, "hooks", "hooks.json"), encoding="utf-8"))["hooks"]
    home = tempfile.mkdtemp()
    os.makedirs(os.path.join(home, ".claude"))
    env = {k: v for k, v in os.environ.items() if k not in ("CLAUDE_JOB_DIR", "CLAUDE_CODE_SESSION_ATTENDED", "CLAUDE_EFFORT")}
    env.update(HOME=home, CLAUDE_CONFIG_DIR=os.path.join(home, ".claude"), CLAUDE_PLUGIN_ROOT=d,
               CLAUDE_PLUGIN_DATA=os.path.join(home, "data-oh-my-fable"), CLAUDE_CODE_ENTRYPOINT="sdk-cli",
               CLAUDE_CODE_SESSION_ID="ablate-check")
    out = []
    for event, extra in (("SessionStart", {}), ("PostToolUse", {"CLAUDE_EFFORT": "max"})):
        payload = json.dumps({"session_id": "ablate-check", "source": "startup", "hook_event_name": event, "tool_name": "Read"})
        for group in spec.get(event, []):
            for hook in group["hooks"]:
                r = subprocess.run(["sh", "-c", hook["command"]], input=payload, capture_output=True, text=True,
                                   env={**env, **extra})
                if r.stdout.strip():
                    ctx = (json.loads(r.stdout).get("hookSpecificOutput") or {}).get("additionalContext", "")
                    out += [p for p in ctx.split("\n\n") if p]
    return out

full = paragraphs(os.path.join(root, "full"))
bad = 0
for key in ids:
    if key not in markers:
        print(f"  {key}: no such id in {blocks}")
        bad += 1
        continue
    want = [p for p in full if not any(m in p for m in markers[key])]
    got = paragraphs(os.path.join(root, "no-" + key))
    gone = len(full) - len(want)
    ok = got == want and gone > 0
    bad += not ok
    print(f"  no-{key}: drops {gone} of {len(full)} paragraphs" + ("" if ok else "  MISMATCH"))
sys.exit(1 if bad else 0)
PY

CASES=$(grep -l -E "^tags:.*[^a-z-]$TAG([^a-z-]|$)" "$ROOT"/evals/*/prompt.md | wc -l | tr -d ' ')
VARIANTS="full $(for id in $IDS; do printf 'no-%s ' "$id"; done)"
echo "plan: $(echo $VARIANTS | wc -w | tr -d ' ') variants x $CASES case(s) tagged '$TAG' x $RUNS runs on $MODEL, plus a no-plugin arm for 'full'; each variant stops at \$$CAP"
echo "variants and results: $OUT"
if $DRY; then exit 0; fi

for v in $VARIANTS; do
  mode=none; [ "$v" = full ] && mode=with-without
  echo "running $v"
  claude plugin eval "$OUT/variants/$v" --model "$MODEL" --tag "$TAG" --runs "$RUNS" --ablation "$mode" --scaffold \
    --allow-tools Bash Edit Write --trust-plugin --no-publish --threshold 0 -j "$J" --max-cost-usd "$CAP" \
    --output-dir "$OUT/results/$v" > "$OUT/results/$v.log" 2>&1 || echo "  $v: eval exited non-zero, see $OUT/results/$v.log"
done

python3 - "$OUT/results" $VARIANTS <<'PY' | tee "$OUT/summary.md"
import json, os, sys
root, names = sys.argv[1], sys.argv[2:]
rows, graders = [], {}

def add(name, runs_by_case):
    runs = [r for case_runs in runs_by_case.values() for r in case_runs]
    if not runs:
        rows.append((name, None))
        return
    n = len(runs)
    rows.append((name, dict(score=sum(r["score"] for r in runs) / n, passed=sum(bool(r["passed"]) for r in runs), n=n,
                            cost=sum(r["costUsd"] for r in runs) / n, turns=sum(r["turns"] for r in runs) / n,
                            secs=sum(r["durationSeconds"] for r in runs) / n,
                            errors=sum(1 for r in runs if r.get("error")))))
    for case, case_runs in runs_by_case.items():
        for r in case_runs:
            for g in r.get("graders") or []:
                hit = g.get("passed")
                hit = (g.get("score", 0) >= 1) if hit is None else bool(hit)
                cell = graders.setdefault(f"{case}: {g.get('name')}", {}).setdefault(name, [0, 0])
                cell[0] += hit
                cell[1] += 1

for name in names:
    path = os.path.join(root, name, "aggregate-result.json")
    if not os.path.exists(path):
        rows.append((name, None))
        continue
    data = json.load(open(path, encoding="utf-8"))
    add(name, {c["name"]: c["arms"].get("with") or [] for c in data["cases"]})
    if name == "full":
        add("no plugin", {c["name"]: c["arms"].get("without") or [] for c in data["cases"]})

base = dict(rows).get("full")
print("| variant | score | vs full | runs passed | cost per run | vs full | turns | seconds | errors |")
print("|---|---|---|---|---|---|---|---|---|")
for name, s in rows:
    if s is None:
        print(f"| {name} | no result | | | | | | | |")
        continue
    ds = f"{s['score'] - base['score']:+.2f}" if base else ""
    dc = f"{(s['cost'] / base['cost'] - 1) * 100:+.0f}%" if base and base["cost"] else ""
    print(f"| {name} | {s['score']:.2f} | {ds} | {s['passed']}/{s['n']} | ${s['cost']:.4f} | {dc} | {s['turns']:.1f} | {s['secs']:.0f} | {s['errors']} |")
print()
order = [n for n, s in rows if s]
print("| grader | " + " | ".join(order) + " |")
print("|---|" + "---|" * len(order))
for key in sorted(graders):
    print(f"| {key} | " + " | ".join("{}/{}".format(*graders[key].get(n, [0, 0])) for n in order) + " |")
PY
