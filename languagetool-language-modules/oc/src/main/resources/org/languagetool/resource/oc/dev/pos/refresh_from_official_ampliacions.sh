#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
LEXICON_TSV="$SCRIPT_DIR/aranes_pos_lexicon.tsv"
GENERATED_TSV="$SCRIPT_DIR/generated_from_official_ampliacions.tsv"
TMP_DIR="$(mktemp -d /tmp/aranes-ampliacions-XXXXXX)"

cleanup() {
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

if [[ $# -gt 0 ]]; then
  PDFS=("$@")
else
  PDFS=(
    "/Users/alvaroarinocabau/Downloads/500-1-gèr-2021-WEB.pdf"
    "/Users/alvaroarinocabau/Downloads/WEB-AMPLIACION-01-01-2022.pdf"
    "/Users/alvaroarinocabau/Downloads/Ampliacion-2023.pdf"
    "/Users/alvaroarinocabau/Downloads/Ampliacion-2024.pdf"
    "/Users/alvaroarinocabau/Downloads/Ampliacion-2025.pdf"
  )
fi

TXT_FILES=()
for pdf in "${PDFS[@]}"; do
  if [[ ! -f "$pdf" ]]; then
    echo "Skipping missing file: $pdf"
    continue
  fi
  base="$(basename "$pdf" .pdf)"
  out="$TMP_DIR/${base}.txt"
  pdftotext -enc UTF-8 "$pdf" "$out"
  TXT_FILES+=("$out")
  echo "extracted: $pdf"
done

if [[ ${#TXT_FILES[@]} -eq 0 ]]; then
  echo "No input PDFs available"
  exit 1
fi

python3 - "$LEXICON_TSV" "$GENERATED_TSV" "${TXT_FILES[@]}" <<'PY'
import re
import sys
from pathlib import Path

lexicon = Path(sys.argv[1])
generated = Path(sys.argv[2])
text_files = [Path(p) for p in sys.argv[3:]]

POS_SIMPLE = {'n', 'nòm', 'adj', 'v'}
POS_IGNORE = {'adv', 'prep'}
POS_ALL = POS_SIMPLE | POS_IGNORE
WORD_RE = re.compile(r"^[a-zàèéíïòóúüç'’\-]+$", re.I)
UPPER_RE = re.compile(r"^[A-ZÀÈÉÍÏÒÓÚÜÇ0-9 .,:;()/+-]+$")


def norm_pos(s: str) -> str:
  s = s.lower().replace('nòm', 'nòm').replace('’', "'")
  s = s.replace('.', ' ').replace(',', ' ').replace(';', ' ')
  s = re.sub(r"\s+", " ", s).strip()
  return s


def pick_tag(pos_expr: str):
  tokens = set(norm_pos(pos_expr).split())
  if not tokens:
    return None
  if tokens & POS_IGNORE:
    return None
  if 'v' in tokens:
    return 'VMN0000'
  if 'adj' in tokens and ('n' not in tokens and 'nòm' not in tokens):
    return 'AQ0CS0'
  if 'adj' in tokens and ('n' in tokens or 'nòm' in tokens):
    return 'NCCS000'
  if 'n' in tokens or 'nòm' in tokens:
    return 'NCCS000'
  return None


def sanitize_word(word: str):
  w = word.strip().replace('’', "'").lower()
  if ',' in w or ' -' in w:
    return None
  if ' ' in w:
    return None
  if w in POS_ALL:
    return None
  if len(w) < 3:
    return None
  if not WORD_RE.fullmatch(w):
    return None
  return w


def is_word_token(tok: str) -> bool:
  t = tok.strip().lower()
  if t in POS_ALL or t in {'tr', 'intr'}:
    return False
  if len(t) < 2:
    return False
  if UPPER_RE.match(tok):
    return False
  if re.search(r"\d", t):
    return False
  if tok.startswith('http'):
    return False
  if not re.fullmatch(r"[a-zàèéíïòóúüç'’\- ,]+", tok, re.I):
    return False
  return True


def extract_from_text(text: str):
  rows = []

  # 1) Block extraction for table-like PDFs (2021/2023/2024/2025)
  lines = [ln.strip() for ln in text.splitlines() if ln.strip()]
  i = 0
  while i < len(lines):
    if not is_word_token(lines[i]):
      i += 1
      continue
    j = i
    words = []
    while j < len(lines) and is_word_token(lines[j]):
      words.append(lines[j])
      j += 1

    k = j
    poses = []
    while k < len(lines):
      p = norm_pos(lines[k])
      if not p:
        break
      tokens = p.split()
      if all(tok in POS_ALL for tok in tokens):
        poses.append(p)
        k += 1
      else:
        break

    if poses and len(poses) == len(words):
      for w_raw, p in zip(words, poses):
        w = sanitize_word(w_raw)
        if not w:
          continue
        tag = pick_tag(p)
        if not tag:
          continue
        rows.append((w, w, tag))
      i = k
      continue

    i += 1

  # 2) Inline extraction for compact rows (2022 web PDF)
  inline_re = re.compile(r"^\s*([a-zàèéíïòóúüç'’\-]+?)\s*(nòm|n|adj|v)\b", re.I)
  for raw in text.splitlines():
    m = inline_re.match(raw)
    if not m:
      continue
    w = sanitize_word(m.group(1))
    if not w:
      continue
    tag = pick_tag(m.group(2).lower())
    if not tag:
      continue
    rows.append((w, w, tag))

  # de-duplicate preserving order
  seen = set()
  uniq = []
  for row in rows:
    if row not in seen:
      seen.add(row)
      uniq.append(row)
  return uniq


all_rows = []
for tf in text_files:
  text = tf.read_text(encoding='utf-8', errors='ignore')
  all_rows.extend(extract_from_text(text))

seen = set()
all_uniq = []
for row in all_rows:
  if row not in seen:
    seen.add(row)
    all_uniq.append(row)

orig = lexicon.read_text(encoding='utf-8').splitlines()
base = [ln for ln in orig[:204] if ln.strip()]
base_words = {ln.split('\t')[0] for ln in base if '\t' in ln}

new_rows = sorted([r for r in all_uniq if r[0] not in base_words], key=lambda r: r[0])
merged = base + ['\t'.join(r) for r in new_rows]

lexicon.write_text('\n'.join(merged) + '\n', encoding='utf-8')
generated.write_text(''.join('\t'.join(r) + '\n' for r in new_rows), encoding='utf-8')

print(f"source_rows={len(all_uniq)} new_rows={len(new_rows)}")
PY

echo "Updated: $LEXICON_TSV"
echo "Updated: $GENERATED_TSV"
