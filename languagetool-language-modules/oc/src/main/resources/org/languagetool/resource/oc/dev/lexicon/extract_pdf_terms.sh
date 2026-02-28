#!/usr/bin/env bash
set -euo pipefail

PDF_DIR="${PDF_DIR:-/Users/alvaroarinocabau/Downloads}"

entries=(
  "2|ERRATA-WEB|ERRATA-WEB.pdf"
  "3|Ampliacion-2025|Ampliacion-2025.pdf"
  "4|Ampliacion-2024|Ampliacion-2024.pdf"
  "5|Ampliacion-2023|Ampliacion-2023.pdf"
  "6|WEB-AMPLIACION-01-01-2022|WEB-AMPLIACION-01-01-2022.pdf"
  "7|500-1-ger-2021-WEB|500-1-gèr-2021-WEB.pdf"
  "8|DICCIONARI-DER-ARANES|DICCIONARI-DER-ARANÉS.pdf"
  "9|33520-vocabulari-ortografic|33520-vocabulari-ortografic.pdf"
  # 33519-vocabulari-fonetic is intentionally excluded from speller input:
  # it contains phonetic transcriptions that produce false dictionary entries.
  "11|33288-vocabulari-esports-iuern|33288-vocabulari-esports-iuern.pdf"
  "12|TECNOLOGIA|TECNOLOGIA.pdf"
  "13|BASIC|BASIC.pdf"
  "14|33287-els-verbs|33287-els-vèrbs.pdf"
  "15|gramatica-def-pags-5|gramatica-def-pags-5.pdf"
  "16|gramatica-aranes|gramatica-aranes.pdf"
)

for entry in "${entries[@]}"; do
  IFS='|' read -r priority source filename <<<"$entry"
  pdf_path="${PDF_DIR}/${filename}"
  if [[ ! -f "$pdf_path" ]]; then
    printf 'WARN\t%s\tmissing\t%s\n' "$source" "$pdf_path" >&2
    continue
  fi

  pdftotext -enc UTF-8 "$pdf_path" - 2>/dev/null | \
    perl -CS -ne '
      use utf8;
      while (/([\p{L}](?:[\p{L}\p{M}''’\-·]{0,60}[\p{L}\p{M}])?)/g) {
        my $t = $1;
        $t =~ s/[’`´ʻʼ]/\x27/g;
        $t =~ s/^[-\x27·]+//;
        $t =~ s/[-\x27·]+$//;
        next if $t eq q{};
        print $t, "\n";
      }
    ' | awk -v p="$priority" -v s="$source" '{print p"\t"s"\t"$0}'
done
