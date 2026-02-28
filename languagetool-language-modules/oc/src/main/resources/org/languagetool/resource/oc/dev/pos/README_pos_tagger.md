# Aranés POS Dictionary Notes

This folder contains the seed lexicon used to generate `aranes.dict` for the
Aranés (`oc-ES-aranes`) POS tagger.

## Files

- `aranes_pos_lexicon.tsv`: source lexicon in `word<TAB>lemma<TAB>tag` format.
- `build_pos_dictionary.sh`: reproducible builder for `aranes.dict`.
- `generated_from_500_1_ger_2021.tsv`: curated additions extracted from the
  official "Ampliacion 1 de gèr de 2021" dictionary PDF text.
- `generated_from_official_ampliacions.tsv`: curated additions extracted from
  official yearly ampliacion PDFs (2021+).
- `refresh_from_500_1_ger_2021.sh`: rebuilds the generated additions from that
  PDF and refreshes `aranes_pos_lexicon.tsv`.
- `refresh_from_official_ampliacions.sh`: rebuilds additions from official
  ampliacion PDFs (2021/2022/2023/2024/2025 by default).

## Linguistic sources

The seed set is manually curated from the Aranés grammar and normative
vocabulary sources (including the official Institut d'Estudis Aranesi site):

- <https://www.institutestudisaranesi.cat/normativa/>
- `gramatica-aranes.pdf`
- `gramatica-def-pags-5.pdf`
- `33287-els-vèrbs.pdf`
- `500-1-gèr-2021-WEB.pdf`
- `WEB-AMPLIACION-01-01-2022.pdf`
- `Ampliacion-2023.pdf`
- `Ampliacion-2024.pdf`
- `Ampliacion-2025.pdf`

## Extraction policy used for generated additions

- Source extraction is done from `pdftotext` output of the official PDF.
- Ambiguous shorthand entries (like `mot, -a`) are excluded from auto-import.
- Added noun entries use conservative generic tag `NCCS000`.
- Added adjective entries use conservative generic tag `AQ0CS0`.
- Added verb entries use infinitive tag `VMN0000`.

## Regeneration

1. Build standalone jar:
   `mvn -pl languagetool-standalone -DskipTests package`
2. Refresh source-derived additions from official ampliacion PDFs:
   `./refresh_from_official_ampliacions.sh`
3. Rebuild POS dictionary:
   `./build_pos_dictionary.sh`

Commit both the updated source TSV and generated `aranes.dict` together.
