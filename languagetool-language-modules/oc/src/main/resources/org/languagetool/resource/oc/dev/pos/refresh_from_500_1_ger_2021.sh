#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 /absolute/path/to/500-1-gèr-2021-WEB.pdf"
  exit 1
fi

PDF_PATH="$1"
if [[ ! -f "$PDF_PATH" ]]; then
  echo "PDF not found: $PDF_PATH"
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
LEXICON_TSV="$SCRIPT_DIR/aranes_pos_lexicon.tsv"
GENERATED_TSV="$SCRIPT_DIR/generated_from_500_1_ger_2021.tsv"
TMP_TXT="$(mktemp /tmp/aranes-500-2021-XXXXXX.txt)"

cleanup() {
  rm -f "$TMP_TXT"
}
trap cleanup EXIT

pdftotext -enc UTF-8 "$PDF_PATH" "$TMP_TXT"

python3 - "$TMP_TXT" "$LEXICON_TSV" "$GENERATED_TSV" <<'PY'
import re
import sys
from pathlib import Path

source = Path(sys.argv[1])
lexicon = Path(sys.argv[2])
generated = Path(sys.argv[3])

text = source.read_text(encoding='utf-8', errors='ignore')

pat = re.compile(
    r"(?m)^([a-zàèéíïòóúüç'’ -]+(?:, -[a-zàèéíïòóúüç]+)?)\s*\n\s*\n\s*(nòm|adj|v)\s*\n\s*\n\s*(mf|m|f)?\s*$",
    re.I,
)

rows = []
for m in pat.finditer(text):
  word = m.group(1).strip().replace('’', "'")
  pos = m.group(2)

  if ',' in word or ' -' in word or ' ' in word:
    continue
  if not re.fullmatch(r"[a-zàèéíïòóúüç']+", word, re.I):
    continue

  if pos == 'v':
    tag = 'VMN0000'
  elif pos == 'adj':
    tag = 'AQ0CS0'
  else:
    tag = 'NCCS000'

  rows.append((word, word, tag))

# Additional extraction pass for verb blocks in compact list layout
lines = [ln.strip() for ln in text.splitlines() if ln.strip()]
pos_set = {'nòm', 'adj', 'v'}
gender_set = {'m', 'f', 'mf'}
upper_re = re.compile(r"^[A-ZÀÈÉÍÏÒÓÚÜÇ0-9 .,:;()/+-]+$")
word_re = re.compile(r"^[a-zàèéíïòóúüç'’ -]+(?:, -[a-zàèéíïòóúüç]+)?$", re.I)

def is_word_token(tok: str) -> bool:
  if tok in pos_set or tok in gender_set or tok in {'tr', 'intr', 'adv', 'prep'}:
    return False
  if len(tok) < 2 or upper_re.match(tok) or re.search(r"\d", tok):
    return False
  if not word_re.fullmatch(tok):
    return False
  return tok.count(' ') <= 2

i = 0
while i < len(lines):
  if not is_word_token(lines[i]):
    i += 1
    continue
  j = i
  words = []
  while j < len(lines) and is_word_token(lines[j]):
    words.append(lines[j].replace('’', "'"))
    j += 1
  k = j
  pos_list = []
  while k < len(lines) and lines[k] in pos_set:
    pos_list.append(lines[k])
    k += 1
  if len(pos_list) == len(words):
    for word, pos in zip(words, pos_list):
      if pos != 'v':
        continue
      if ',' in word or ' -' in word or ' ' in word:
        continue
      if not re.fullmatch(r"[a-zàèéíïòóúüç']+", word, re.I):
        continue
      rows.append((word, word, 'VMN0000'))
    i = k
  else:
    i += 1

# dedupe preserving order
seen = set()
uniq = []
for row in rows:
  if row not in seen:
    seen.add(row)
    uniq.append(row)

# keep original curated base block (first 204 rows)
orig = lexicon.read_text(encoding='utf-8').splitlines()
base = orig[:204]
base_words = {ln.split('\t')[0] for ln in base if '\t' in ln}

new_rows = sorted([r for r in uniq if r[0] not in base_words], key=lambda r: r[0])

merged = base + ['\t'.join(r) for r in new_rows]
lexicon.write_text('\n'.join(merged) + '\n', encoding='utf-8')
generated.write_text(''.join('\t'.join(r) + '\n' for r in new_rows), encoding='utf-8')

print(f"generated={len(new_rows)}")
PY

echo "Updated: $LEXICON_TSV"
echo "Updated: $GENERATED_TSV"
