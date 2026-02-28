#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MODULE_ROOT="${SCRIPT_DIR%/src/main/resources/org/languagetool/resource/oc/dev/lexicon}"
REPO_ROOT="$(cd "$MODULE_ROOT/../.." && pwd)"
RESOURCE_OC="$MODULE_ROOT/src/main/resources/org/languagetool/resource/oc"
HUNSPELL_DIR="$RESOURCE_OC/hunspell"
GENERATED_DIR="$SCRIPT_DIR/generated"

mkdir -p "$GENERATED_DIR" "$HUNSPELL_DIR"

PDF_TERMS="$(mktemp)"
ALLOWLIST="$GENERATED_DIR/web_allowlist.txt"
WEB_OVERRIDES="$GENERATED_DIR/web_overrides.tsv"
LEXICON="$GENERATED_DIR/lexicon_merged.tsv"
REPORT="$GENERATED_DIR/merge_report.md"
DICT_INPUT="$(mktemp)"
trap 'rm -f "$PDF_TERMS" "$DICT_INPUT"' EXIT

"$SCRIPT_DIR/extract_pdf_terms.sh" > "$PDF_TERMS"
"$SCRIPT_DIR/extract_web_allowlist.sh" > "$ALLOWLIST"
"$SCRIPT_DIR/fetch_web_snapshot.sh" "$ALLOWLIST" > "$WEB_OVERRIDES"
"$SCRIPT_DIR/merge_normalize.sh" "$PDF_TERMS" "$WEB_OVERRIDES" "$GENERATED_DIR"

if [[ ! -f "$LEXICON" ]]; then
  echo "Missing merged lexicon output: $LEXICON" >&2
  exit 1
fi

# Build spelling list from merged lexicon.
{
  echo "# Generated from dev/lexicon pipeline."
  echo "# Strict Aranés orthography, normalized to NFC and ASCII apostrophe."
  cut -f1 "$LEXICON" | perl -CS -ne '
    use utf8;
    chomp;
    s/[’`´ʻʼ]/\x27/g;
    tr/A-ZÀ-ÖØ-Þ/a-zà-öø-þ/;
    s/^\s+|\s+$//g;
    next if $_ eq q{};
    next if /\s/;
    next if !/\A[a-zàáèéíïòóúüçñâêô\x27-]+\z/u;
    print $_, "\n";
  ' | LC_ALL=C.UTF-8 sort -u
} > "$HUNSPELL_DIR/spelling.txt"

grep -v '^#' "$HUNSPELL_DIR/spelling.txt" | awk 'NF' > "$DICT_INPUT"

# Build a common words list by frequency from extracted raw terms.
PDF_TERMS_PATH="$PDF_TERMS" WEB_OVERRIDES_PATH="$WEB_OVERRIDES" perl -CS <<'PERL' > "$RESOURCE_OC/common_words.txt"
use strict;
use warnings;
use utf8;
use Unicode::Normalize qw(NFC);

my @files = grep { -f $_ } ($ENV{PDF_TERMS_PATH}, $ENV{WEB_OVERRIDES_PATH});
my %count;
for my $f (@files) {
  open my $fh, '<:encoding(UTF-8)', $f or next;
  while (my $line = <$fh>) {
    chomp $line;
    my @p = split(/\t/, $line);
    next if @p < 3;
    my $w = NFC($p[2]);
    $w =~ s/[’`´ʻʼ]/\x27/g;
    $w =~ s/^[-'·]+|[-'·]+$//g;
    $w =~ tr/A-ZÀ-ÖØ-Þ/a-zà-öø-þ/;
    next if $w eq q{};
    next if $w =~ /\s/;
    next if $w =~ /\d/;
    next if $w !~ /\p{L}/;
    next if $w !~ /\A[a-zàáèéíïòóúüçñâêô\x27-]+\z/u;
    next if length($w) < 2;
    next if length($w) > 32;
    $count{$w}++;
  }
  close $fh;
}

my @sorted = sort { $count{$b} <=> $count{$a} || $a cmp $b } keys %count;
my $max = @sorted < 600 ? scalar @sorted : 600;
for my $i (0 .. $max - 1) {
  print $sorted[$i], "\n";
}
PERL

if [[ ! -s "$RESOURCE_OC/common_words.txt" ]]; then
  echo "common_words.txt generation failed" >&2
  exit 1
fi

# Build morfologik dictionary from generated words.
pushd "$REPO_ROOT" >/dev/null
mvn -q -pl languagetool-tools -am -DskipTests package
cp_file="$(mktemp)"
mvn -q -pl languagetool-tools -DskipTests dependency:build-classpath -Dmdep.outputFile="$cp_file"
tool_jar="$(ls languagetool-tools/target/languagetool-tools-*.jar | head -n 1)"
java -cp "${tool_jar}:$(cat "$cp_file")" org.languagetool.tools.SpellDictionaryBuilder -i "$DICT_INPUT" -info "$HUNSPELL_DIR/oc_ES.info" -o "$HUNSPELL_DIR/oc_ES.dict"
rm -f "$cp_file"
popd >/dev/null

if [[ ! -s "$HUNSPELL_DIR/oc_ES.dict" ]]; then
  echo "Failed to create $HUNSPELL_DIR/oc_ES.dict" >&2
  exit 1
fi

echo "Lexicon merge: $LEXICON"
echo "Merge report: $REPORT"
echo "Spelling list: $HUNSPELL_DIR/spelling.txt"
echo "Common words: $RESOURCE_OC/common_words.txt"
echo "Dictionary: $HUNSPELL_DIR/oc_ES.dict"
