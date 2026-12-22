#!/usr/bin/env bash
# Checks the guide text this plugin quotes against Anthropic's live prompting guides, one sentence at a time, and
# compares each guide's headings with a stored list so a new or renamed section is noticed. It reads:
#   - the ```text blocks in skills/fable/references/prompt-blocks.md and skills/fable/SKILL.md,
#   - the search lines quoted inline in skills/fable/SKILL.md,
#   - the text the hook injects and the rules files (hooks/*.md).
# Curly quotes and whitespace are evened out before comparing. Sentences the plugin wrote or adapted itself are listed
# in tests/guide-drift-allow.txt; an adapted sentence names the guide sentence it came from, and that one is checked.
# Headings are kept in tests/guide-headings/<page>.txt.
# Run: bash tests/guide-drift.sh   (needs curl; exit 1 when a sentence or a heading differs, 2 when a page can't be fetched)
# After reviewing a heading change: bash tests/guide-drift.sh --update-headings
set -u
export LC_ALL=C
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BASE=https://platform.claude.com/docs/en/build-with-claude/prompt-engineering
PAGES="prompting-claude-opus-5-6 prompting-claude-sonnet-5-6 prompting-claude-fable-5-2 prompting-claude-fable-5-1 prompting-claude-opus-5-5 prompting-claude-opus-5 prompting-claude-sonnet-5-5 prompting-claude-haiku-5-5"
ALLOW="$ROOT/tests/guide-drift-allow.txt"
UPDATE=false; [ "${1:-}" = --update-headings ] && UPDATE=true
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
TAB="$(printf '\t')"
fail=0

# curly quotes made straight and runs of whitespace made one space, line by line
norm() { sed -e "s/’/'/g" -e "s/‘/'/g" -e 's/“/"/g' -e 's/”/"/g' -e 's/[[:space:]][[:space:]]*/ /g' -e 's/^ //' -e 's/ $//'; }

# ---------- the guides ----------
: > "$TMP/corpus.txt"
for p in $PAGES; do
  code="$(curl -sS -L -o "$TMP/$p.md" -w '%{http_code}' "$BASE/$p.md" 2>/dev/null)" || code=000
  if [ "$code" != 200 ] || [ ! -s "$TMP/$p.md" ]; then echo "could not fetch $BASE/$p.md (HTTP $code)"; exit 2; fi
  tr '\n' ' ' < "$TMP/$p.md" | norm >> "$TMP/corpus.txt"; echo >> "$TMP/corpus.txt"
done

# ---------- headings ----------
mkdir -p "$ROOT/tests/guide-headings"
for p in $PAGES; do
  grep -E '^#{1,4} ' "$TMP/$p.md" | norm > "$TMP/$p.headings"
  stored="$ROOT/tests/guide-headings/$p.txt"
  if [ "$UPDATE" = true ]; then cp "$TMP/$p.headings" "$stored"; echo "stored headings: $p"; continue; fi
  if [ ! -f "$stored" ]; then echo "no stored headings for $p (run with --update-headings)"; fail=1
  elif ! diff -u "$stored" "$TMP/$p.headings" > "$TMP/diff"; then echo "headings changed in $p:"; sed '1,2d' "$TMP/diff"; fail=1; fi
done
[ "$UPDATE" = true ] && exit 0

# ---------- the plugin's text, one unit per line: FILE<TAB>TEXT ----------
fences() {   # each ```text block of file $1 on one line
  awk -v f="$1" '/^```text/ { on = 1; buf = ""; next } /^```/ { if (on) { gsub(/  +/, " ", buf); print f "\t" buf }; on = 0; next } on { buf = buf " " $0 }' "$ROOT/$1"
}
{
  fences skills/fable/references/prompt-blocks.md
  fences skills/fable/SKILL.md
  grep -o '`[^`]\{120,\}`' "$ROOT/skills/fable/SKILL.md" | sed 's/^`//; s/`$//; s/^/skills\/fable\/SKILL.md	/'
  for f in "$ROOT"/hooks/*.md; do
    grep -v '^<!--' "$f" | grep -v '^#' | grep -v '^[[:space:]]*$' | sed "s|^|hooks/$(basename "$f")$TAB|"
  done
} > "$TMP/units.txt"

# split each unit into sentences (a stop, then a space and a capital letter or an opening quote), one per line:
# SENTENCE<TAB>FILE, one line per sentence however many files carry it
awk -F '\t' '{
  s = $2; n = length(s); start = 1
  for (i = 1; i <= n; i++) {
    c = substr(s, i, 1)
    if (c == "." || c == "?" || c == "!") {
      j = i + 1
      while (j <= n && index("\"\047)", substr(s, j, 1)) > 0) j++
      if (substr(s, j, 1) == " " && substr(s, j + 1, 1) ~ /[A-Z"\047(]/) { print substr(s, start, j - start) "\t" $1; start = j + 1; i = j }
    }
  }
  if (start <= n) print substr(s, start) "\t" $1
}' "$TMP/units.txt" | sed -e "s/’/'/g" -e "s/‘/'/g" -e 's/“/"/g' -e 's/”/"/g' -e 's/  */ /g' -e 's/^ //' -e "s/ $TAB/$TAB/" \
  | sort -t "$TAB" -k1,1 -u > "$TMP/sentences.txt"

# ---------- compare ----------
# The plugin replaced the guides' em dashes with a comma, or a semicolon or colon where a comma would change the
# reading (prompt-blocks.md, line 9). So a sentence not found as written is tried again with each ", ", "; " and ": "
# allowed to stand for an em dash.
dashed() {
  printf '%s' "$1" | sed -e 's/[][\.*^$?+(){}|/]/\\&/g' -e 's/, /(, | ?— ?)/g' -e 's/; /(; | ?— ?)/g' -e 's/: /(: | ?— ?)/g'
}
in_guides() { grep -qF -- "$1" "$TMP/corpus.txt" || grep -qE -- "$(dashed "$1")" "$TMP/corpus.txt"; }
missing=0; checked=0
while IFS="$TAB" read -r s file; do
  [ "${#s}" -lt 4 ] && continue
  checked=$((checked + 1))
  grep -qxF -- "own: $s" "$ALLOW" 2>/dev/null && continue
  # adapted: PLUGIN SENTENCE => GUIDE SENTENCE ||| GUIDE SENTENCE ... (each guide sentence must still be there)
  origs="$(awk -v p="adapted: $s => " 'index($0, p) == 1 { r = substr($0, length(p) + 1); gsub(/ \|\|\| /, "\n", r); print r; exit }' "$ALLOW" 2>/dev/null)"
  if [ -n "$origs" ]; then
    while IFS= read -r o; do
      in_guides "$o" || { echo "adapted sentence whose original is gone ($file): $o"; missing=$((missing + 1)); }
    done <<EOF
$origs
EOF
    continue
  fi
  in_guides "$s" && continue
  echo "not in the guides ($file): $s"; missing=$((missing + 1))
done < "$TMP/sentences.txt"
echo "sentences checked: $checked, differing: $missing"
[ "$missing" -eq 0 ] || fail=1
exit "$fail"
