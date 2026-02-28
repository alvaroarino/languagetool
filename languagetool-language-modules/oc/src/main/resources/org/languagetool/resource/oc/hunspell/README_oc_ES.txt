Aranés spelling resources for LanguageTool (oc-ES-aranes)

Files:
- oc_ES.dict: Morfologik binary dictionary generated from spelling.txt
- oc_ES.info: Morfologik dictionary metadata
- spelling.txt: canonical Aranés word list, one token per line
- ignore.txt: optional words ignored for suggestion generation
- prohibit.txt: forms that should be flagged by spellchecker tests

Generation:
1) Run dev/lexicon/build_lexicon.sh
2) The script extracts terms from local PDFs and web allowlist snapshots
3) It applies strict normalization (NFC, ASCII apostrophe) and filtering
4) It regenerates spelling.txt, common_words.txt, and oc_ES.dict

Policy:
- Strict orthography (diacritics and apostrophes are preserved)
- Reproducible snapshots are stored under dev/lexicon/generated
