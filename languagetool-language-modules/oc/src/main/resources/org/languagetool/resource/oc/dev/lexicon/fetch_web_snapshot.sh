#!/usr/bin/env bash
set -euo pipefail

ALLOWLIST_FILE="${1:-}"
if [[ -z "$ALLOWLIST_FILE" ]]; then
  echo "Usage: $0 <allowlist-file>" >&2
  exit 1
fi

if [[ ! -f "$ALLOWLIST_FILE" ]]; then
  echo "Allowlist file not found: $ALLOWLIST_FILE" >&2
  exit 1
fi

while IFS= read -r url; do
  [[ -z "$url" ]] && continue
  tmp_file="$(mktemp)"
  mime_file="$(mktemp)"

  if ! curl -Ls --max-time 45 --retry 2 "$url" -o "$tmp_file"; then
    printf 'WARN\tweb\tfetch_failed\t%s\n' "$url" >&2
    rm -f "$tmp_file" "$mime_file"
    continue
  fi

  file --mime-type -b "$tmp_file" > "$mime_file" || true
  mime_type="$(cat "$mime_file")"

  if [[ "$mime_type" == "application/pdf" ]] || [[ "$url" =~ \.pdf($|\?) ]]; then
    pdftotext -enc UTF-8 "$tmp_file" - 2>/dev/null || true
  else
    perl -CS -0pe 's/<script\b[^>]*>.*?<\/script>/ /gis; s/<style\b[^>]*>.*?<\/style>/ /gis; s/<[^>]+>/ /g; s/&nbsp;/ /g; s/&amp;/&/g; s/\s+/ /g' "$tmp_file"
  fi | iconv -f UTF-8 -t UTF-8 -c | perl -CS -ne '
      use utf8;
      while (/([\p{L}](?:[\p{L}\p{M}''’\-·]{0,60}[\p{L}\p{M}])?)/g) {
        my $t = $1;
        $t =~ s/[’`´ʻʼ]/\x27/g;
        $t =~ s/^[-\x27·]+//;
        $t =~ s/[-\x27·]+$//;
        next if $t eq q{};
        print "1\tWEB\t", $t, "\n";
      }
    '

  rm -f "$tmp_file" "$mime_file"
done < "$ALLOWLIST_FILE"
