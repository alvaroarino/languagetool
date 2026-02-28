# Aranés Lexicon Sources

This lexicon pipeline aggregates Aranés terms from official public materials and local PDF copies provided by the maintainer.

## PDF Sources

- Canonical source index: `https://www.institutestudisaranesi.cat/normativa/`
- `33287-els-vèrbs.pdf`
- `33519-vocabulari-fonetic.pdf` (kept as reference, excluded from speller extraction because it contains phonetic transcriptions)
- `33288-vocabulari-esports-iuern.pdf`
- `TECNOLOGIA.pdf`
- `BASIC.pdf`
- `33520-vocabulari-ortografic.pdf`
- `gramatica-def-pags-5.pdf`
- `gramatica-aranes.pdf`
- `ERRATA-WEB.pdf`
- `500-1-gèr-2021-WEB.pdf`
- `WEB-AMPLIACION-01-01-2022.pdf`
- `Ampliacion-2023.pdf`
- `Ampliacion-2024.pdf`
- `Ampliacion-2025.pdf`
- `DICCIONARI-DER-ARANÉS.pdf`

## Web Sources

- URL allowlist is extracted from `ERRATA-WEB.pdf` and `WEB-AMPLIACION-01-01-2022.pdf`.
- Fallback allowlist source: `https://www.institutestudisaranesi.cat/normativa/`
- Snapshots are fetched via `fetch_web_snapshot.sh` and merged with highest precedence after manual overrides.

## Attribution and Generation

- Generated on 2026-02-28.
- Outputs are committed as reproducible snapshots under `generated/`.
- The merge policy and precedence are implemented in `merge_normalize.sh`.
