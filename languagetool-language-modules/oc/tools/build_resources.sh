#!/usr/bin/env bash
set -euo pipefail

# Usage:
#   JAVA_HOME=/path/to/jdk tools/build_resources.sh <tools-classpath>
#
# Build the classpath with Maven, for example:
#   mvn -pl languagetool-tools dependency:build-classpath \
#     -Dmdep.outputFile=/tmp/lt-tools.classpath -Dmdep.pathSeparator=:
#   tools/build_resources.sh "languagetool-tools/target/classes:$(cat /tmp/lt-tools.classpath)"
# The committed source snapshot is compiled by default. Regenerate it only with
# explicit, authorized source arguments:
#   tools/build_resources.sh <tools-classpath> --regenerate \
#     --dictionary /path/to/dictionary.json --verbs /path/to/verbs.json \
#     [--apertium-tsv /path/to/oci-aran.tsv]

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <languagetool-tools-classpath> [--regenerate <generator args>]" >&2
  exit 2
fi

TOOLS_CLASSPATH=$1
shift
MODULE_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
RESOURCE_DIR="$MODULE_DIR/src/main/resources/org/languagetool/resource/oc"

if [[ ${1:-} == "--regenerate" ]]; then
  shift
  python3 "$MODULE_DIR/tools/generate_aranese_resources.py" "$@"
elif [[ $# -ne 0 ]]; then
  echo "Unknown argument: $1 (use --regenerate before generator arguments)" >&2
  exit 2
fi
java -cp "$TOOLS_CLASSPATH" org.languagetool.tools.POSDictionaryBuilder \
  -i "$RESOURCE_DIR/source/aranese.tsv" \
  -info "$RESOURCE_DIR/aranese.info" \
  -o "$RESOURCE_DIR/aranese.dict"
java -cp "$TOOLS_CLASSPATH" org.languagetool.tools.SpellDictionaryBuilder \
  -i "$RESOURCE_DIR/source/oc_ES_aranes.txt" \
  -info "$RESOURCE_DIR/oc_ES_aranes.info" \
  -o "$RESOURCE_DIR/oc_ES_aranes.dict"
