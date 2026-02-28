#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../../../../../../../../../../.." && pwd)"
LEXICON_TSV="$ROOT_DIR/languagetool-language-modules/oc/src/main/resources/org/languagetool/resource/oc/dev/pos/aranes_pos_lexicon.tsv"
INFO_FILE="$ROOT_DIR/languagetool-language-modules/oc/src/main/resources/org/languagetool/resource/oc/aranes.info"
OUT_DICT="$ROOT_DIR/languagetool-language-modules/oc/src/main/resources/org/languagetool/resource/oc/aranes.dict"

LT_DIST_DIR="$(find "$ROOT_DIR/languagetool-standalone/target" -maxdepth 2 -type d -name 'LanguageTool-*' | sort | tail -n 1)"
LT_JAR="$LT_DIST_DIR/languagetool.jar"

if [[ -z "${LT_DIST_DIR}" || ! -f "$LT_JAR" ]]; then
  echo "Standalone jar not found. Build it first:"
  echo "  mvn -pl languagetool-standalone -DskipTests package"
  exit 1
fi

java -cp "$LT_JAR" org.languagetool.tools.POSDictionaryBuilder \
  -i "$LEXICON_TSV" \
  -info "$INFO_FILE" \
  -o "$OUT_DICT"

echo "POS dictionary generated at: $OUT_DICT"
