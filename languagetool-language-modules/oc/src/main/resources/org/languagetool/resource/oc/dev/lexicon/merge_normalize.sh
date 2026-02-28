#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <pdf_terms.tsv> <web_overrides.tsv> [output_dir]" >&2
  exit 1
fi

PDF_TERMS="$1"
WEB_OVERRIDES="$2"
OUT_DIR="${3:-$(dirname "$1")}" 

if [[ ! -f "$PDF_TERMS" ]]; then
  echo "Missing input: $PDF_TERMS" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MANUAL_WHITELIST="${SCRIPT_DIR}/manual_whitelist.txt"
MANUAL_BLOCKLIST="${SCRIPT_DIR}/manual_blocklist.txt"

mkdir -p "$OUT_DIR"

combined_file="$(mktemp)"
trap 'rm -f "$combined_file"' EXIT

if [[ -f "$MANUAL_WHITELIST" ]]; then
  awk 'NF && $0 !~ /^#/{print "0\tMANUAL_WHITELIST\t"$0}' "$MANUAL_WHITELIST" >> "$combined_file"
fi

if [[ -f "$WEB_OVERRIDES" ]]; then
  awk -F'\t' 'NF>=3{print $1"\t"$2"\t"$3}' "$WEB_OVERRIDES" >> "$combined_file"
fi

awk -F'\t' 'NF>=3{print $1"\t"$2"\t"$3}' "$PDF_TERMS" >> "$combined_file"

BLOCKLIST_PATH="$MANUAL_BLOCKLIST" COMBINED_PATH="$combined_file" OUT_DIR="$OUT_DIR" perl -CS <<'PERL'
use strict;
use warnings;
use utf8;
use Unicode::Normalize qw(NFC);

my $combined_path = $ENV{COMBINED_PATH};
my $blocklist_path = $ENV{BLOCKLIST_PATH};
my $out_dir = $ENV{OUT_DIR};

my %block;
if (-f $blocklist_path) {
  open my $bl, '<:encoding(UTF-8)', $blocklist_path or die "Cannot read $blocklist_path: $!";
  while (my $line = <$bl>) {
    chomp $line;
    $line =~ s/#.*$//;
    $line =~ s/^\s+|\s+$//g;
    next if $line eq q{};
    $line = NFC($line);
    $line =~ s/[’`´ʻʼ]/\x27/g;
    $block{lc $line} = 1;
  }
  close $bl;
}

my %best;
my %source_raw;
my %source_kept;
my @conflicts;
my $order = 0;

open my $in, '<:encoding(UTF-8)', $combined_path or die "Cannot read $combined_path: $!";
while (my $line = <$in>) {
  chomp $line;
  next if $line eq q{};
  my ($priority, $source, $token) = split(/\t/, $line, 3);
  next if !defined $token;

  $source_raw{$source}++;
  $order++;

  $token = NFC($token);
  $token =~ s/[’`´ʻʼ]/\x27/g;
  $token =~ s/[\x{00A0}\x{2007}\x{202F}]/ /g;
  $token =~ s/^\s+|\s+$//g;
  $token =~ s/^[-'·]+//;
  $token =~ s/[-'·]+$//;
  next if $token eq q{};

  # strict cleanup against OCR noise
  next if $token =~ /\d/;
  next if length($token) > 48;
  next if $token !~ /\p{L}/;
  next if $token =~ /_{2,}/;
  next if $token =~ /(.)\1\1\1\1/;
  next if $token =~ /\p{Cc}/;
  next if $token =~ /[ÃÂ¤]/;
  next if $token =~ /^[^\p{L}]+$/;
  next if $token =~ /^[-'·]+$/;
  next if $token =~ /--/;
  next if $token =~ /\s/;
  next if $token !~ /\A[A-Za-zÀÁÈÉÍÏÒÓÚÜÇÑÂÊÔàáèéíïòóúüçñâêô'-]+\z/u;
  my $hyphen_count = ($token =~ tr/-//);
  next if $hyphen_count > 1;
  my $apostrophe_count = ($token =~ tr/'//);
  next if $apostrophe_count > 1;
  if ($apostrophe_count == 1 && $token !~ /\A[A-Za-zÀÁÈÉÍÏÒÓÚÜÇÑÂÊÔàáèéíïòóúüçñâêô-]+'[aàáâeèéêiíïoòóôuúühH][A-Za-zÀÁÈÉÍÏÒÓÚÜÇÑÂÊÔàáèéíïòóúüçñâêô-]*\z/u) {
    next;
  }
  if ($token =~ /[A-ZÀ-ÖØ-Þ]/) {
    my $all_upper = ($token =~ /\A[A-ZÀÁÈÉÍÏÒÓÚÜÇÑÂÊÔ'-]+\z/u) ? 1 : 0;
    my $title_case = ($token =~ /\A[A-ZÀÁÈÉÍÏÒÓÚÜÇÑÂÊÔ][a-zàáèéíïòóúüçñâêô'-]+\z/u) ? 1 : 0;
    if ($all_upper) {
      next if length($token) > 5;
    } elsif (!$title_case) {
      next;
    }
  }

  my $key = lc($token);
  next if $block{$key};

  if (!exists $best{$key}) {
    $best{$key} = {
      token => $token,
      source => $source,
      priority => int($priority),
      order => $order,
    };
    next;
  }

  my $old = $best{$key};
  my $new_priority = int($priority);

  if ($new_priority < $old->{priority}) {
    push @conflicts, "$key\t$old->{token}\t$old->{source}\t$old->{priority}\t$token\t$source\t$new_priority";
    $best{$key} = {
      token => $token,
      source => $source,
      priority => $new_priority,
      order => $order,
    };
  } elsif ($new_priority == $old->{priority} && $token ne $old->{token}) {
    # Keep first deterministic token, but log casing/apostrophe conflicts.
    push @conflicts, "$key\t$old->{token}\t$old->{source}\t$old->{priority}\t$token\t$source\t$new_priority";
  }
}
close $in;

my $merged_path = "$out_dir/lexicon_merged.tsv";
open my $merged, '>:encoding(UTF-8)', $merged_path or die "Cannot write $merged_path: $!";

for my $key (sort keys %best) {
  my $e = $best{$key};
  print {$merged} $e->{token}, "\t", $e->{source}, "\t", $e->{priority}, "\n";
  $source_kept{$e->{source}}++;
}
close $merged;

my $report_path = "$out_dir/merge_report.md";
open my $report, '>:encoding(UTF-8)', $report_path or die "Cannot write $report_path: $!";

my $total = scalar keys %best;
print {$report} "# Aranes Lexicon Merge Report\n\n";
print {$report} "Generated from PDF + web + manual sources with strict normalization.\n\n";
print {$report} "## Totals\n\n";
print {$report} "- Unique merged terms: $total\n";
print {$report} "- Conflict events: ", scalar(@conflicts), "\n\n";
print {$report} "## Kept Terms By Source\n\n";
for my $source (sort keys %source_kept) {
  print {$report} "- $source: $source_kept{$source}\n";
}
print {$report} "\n## Raw Candidates By Source\n\n";
for my $source (sort keys %source_raw) {
  print {$report} "- $source: $source_raw{$source}\n";
}
print {$report} "\n## Conflict Samples\n\n";
my $max = @conflicts < 50 ? scalar @conflicts : 50;
if ($max == 0) {
  print {$report} "No conflicts detected.\n";
} else {
  print {$report} "| key | old_token | old_source | old_p | new_token | new_source | new_p |\n";
  print {$report} "|---|---|---|---:|---|---|---:|\n";
  for my $i (0 .. $max - 1) {
    my ($k,$ot,$os,$op,$nt,$ns,$np) = split(/\t/, $conflicts[$i]);
    for ($k,$ot,$os,$nt,$ns) {
      s/\|/\\|/g;
    }
    print {$report} "| $k | $ot | $os | $op | $nt | $ns | $np |\n";
  }
}
close $report;
PERL
