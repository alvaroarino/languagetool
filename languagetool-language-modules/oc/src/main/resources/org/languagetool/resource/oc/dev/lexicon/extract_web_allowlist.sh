#!/usr/bin/env bash
set -euo pipefail

PDF_DIR="${PDF_DIR:-/Users/alvaroarinocabau/Downloads}"

seed_pdfs=(
  "ERRATA-WEB.pdf"
  "WEB-AMPLIACION-01-01-2022.pdf"
)

tmp_urls="$(mktemp)"
trap 'rm -f "$tmp_urls"' EXIT

for filename in "${seed_pdfs[@]}"; do
  pdf_path="${PDF_DIR}/${filename}"
  if [[ ! -f "$pdf_path" ]]; then
    printf 'WARN\tmissing\t%s\n' "$pdf_path" >&2
    continue
  fi

  text_file="$(mktemp)"
  pdftotext -enc UTF-8 "$pdf_path" "$text_file" 2>/dev/null || true

  {
    rg -No --pcre2 '(https?://[^\s)\]"<>]+)' "$text_file" || true
    rg -No --pcre2 '\bwww\.[^\s)\]"<>]+' "$text_file" | sed 's#^#https://#I' || true
    # Best-effort reconstruction of URLs split by OCR into spaces/newlines.
    tr '\n' ' ' < "$text_file" | rg -No --pcre2 '(https?\s*:\s*/\s*/\s*[A-Za-z0-9./_:%?=&-]{8,})' | \
      sed -E 's/[[:space:]]+//g' || true
  } >> "$tmp_urls"

  rm -f "$text_file"
done

if [[ -s "$tmp_urls" ]]; then
  sed -E 's/[),.;:]+$//' "$tmp_urls" | awk 'length($0) > 10' | sort -u
  exit 0
fi

# Fallback allowlist when source PDFs do not expose machine-readable URLs.
printf 'WARN\tweb\tno_urls_found_in_seed_pdfs\tusing_curated_official_allowlist\n' >&2
cat <<'LIST'
https://www.institutestudisaranesi.cat/normativa/
LIST
