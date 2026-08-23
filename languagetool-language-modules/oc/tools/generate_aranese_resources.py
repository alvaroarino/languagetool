#!/usr/bin/env python3
"""Build reproducible Aranese source dictionaries for LanguageTool.

The generator has two inputs:

* a public Apertium ``lt-expand`` export for the pinned ``oci@aran`` variant;
* authorized dictionary and verb-paradigm JSON exports, used only as explicitly
  recorded augmentation.

It writes plain-text sources consumed by LanguageTool's POSDictionaryBuilder
and SpellDictionaryBuilder. The Java tools create the committed FSA binaries.
"""

from __future__ import annotations

import argparse
import json
import re
from collections import defaultdict
from dataclasses import dataclass
from pathlib import Path


MODULE_ROOT = Path(__file__).resolve().parents[1]
RESOURCE_ROOT = MODULE_ROOT / "src/main/resources/org/languagetool/resource/oc"
SOURCE_ROOT = RESOURCE_ROOT / "source"
REVIEWED_LEXICON = RESOURCE_ROOT / "source/reviewed-lexicon.tsv"
WORD_RE = re.compile(r"^[\wÀ-ÖØ-öø-ÿ·'’-]+$", re.UNICODE)
SPACE_RE = re.compile(r"\s+")


@dataclass(frozen=True, order=True)
class Analysis:
    surface: str
    lemma: str
    tag: str


def normalise_word(value: str) -> str | None:
    value = value.strip().replace("’", "'")
    if not value or not WORD_RE.fullmatch(value):
        return None
    return value


def alternatives(value: str) -> list[str]:
    """Split the source's explicit ``a o b`` alternatives without guessing."""
    return [part.strip() for part in re.split(r"\s+o\s+", value) if part.strip()]


def dictionary_tag(pos: str, pos_raw: str) -> str:
    value = f"{pos} {pos_raw}".lower()
    gender = ":F" if re.search(r"\bf\b|fem", value) else ":M" if re.search(r"\bm\b|masc", value) else ":MF"
    if "adj" in value:
        return f"ADJ{gender}:SG"
    if re.search(r"\b(v|verb)", value):
        return "V:INF"
    if "pron" in value:
        return "PRON"
    if "prep" in value:
        return "PREP"
    if "conj" in value:
        return "CONJ"
    if "adv" in value:
        return "ADV"
    if "interj" in value:
        return "INTJ"
    if "loc" in value:
        return "PROPN"
    return f"N{gender}:SG"


def add_entry(entries: set[Analysis], surface: str, lemma: str, tag: str) -> None:
    clean_surface = normalise_word(surface)
    clean_lemma = normalise_word(lemma)
    if clean_surface and clean_lemma:
        entries.add(Analysis(clean_surface, clean_lemma, tag))


def load_dictionary(path: Path, entries: set[Analysis]) -> int:
    data = json.loads(path.read_text(encoding="utf-8"))
    before = len(entries)
    for item in data:
        # Bilingual translation-only rows are a separate namespace and do not
        # represent an authoritative Aranese spelling lexicon.
        if item.get("source", {}).get("op") == "insert-translation-only":
            continue
        headword = item.get("headword", "")
        if " " in headword or "," in headword or headword.startswith("("):
            continue
        tag = dictionary_tag(item.get("pos", ""), item.get("posRaw", ""))
        add_entry(entries, headword, headword, tag)
        for variant in item.get("variants", []):
            add_entry(entries, variant, headword, tag)
    return len(entries) - before


def person_tag(mood: str, person: str) -> str:
    mood_map = {
        "Indicatiu": "IND",
        "Condicionau": "COND",
        "Subjontiu": "SUBJ",
        "Imperatiu": "IMP",
    }
    return f"V:{mood_map[mood]}:P{person[0]}:{'SG' if person[1] == 's' else 'PL'}"


def load_verbs(path: Path, entries: set[Analysis]) -> int:
    data = json.loads(path.read_text(encoding="utf-8"))
    before = len(entries)
    for item in data:
        lemma = item["verb"]
        conjugations = item["conjugations"]
        non_personal = conjugations.get("non_personal", {})
        for label, value in non_personal.items():
            if isinstance(value, dict):
                for gender_number, form in value.items():
                    tag = f"V:PP:{'F' if gender_number.startswith('f') else 'M'}:{'PL' if gender_number.endswith('p') else 'SG'}"
                    for alternative in alternatives(form):
                        add_entry(entries, alternative, lemma, tag)
            elif label == "Infinitiu Simple":
                add_entry(entries, value, lemma, "V:INF")
            elif label == "Gerondiu":
                add_entry(entries, value, lemma, "V:GER")
        for mood, tenses in conjugations.get("personal", {}).items():
            for forms in tenses.values():
                for person, value in forms.items():
                    for alternative in alternatives(value):
                        add_entry(entries, alternative, lemma, person_tag(mood, person))
    return len(entries) - before


def load_apertium_expansion(path: Path, entries: set[Analysis]) -> int:
    """Read a stable TSV export generated from ``lt-expand``.

    The conversion from Apertium's native output is deliberately a separate
    build step: this keeps the LanguageTool checkout free from native build
    products and makes the exact source revision auditable.
    """
    before = len(entries)
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line or line.startswith("#"):
            continue
        try:
            surface, lemma, tag = line.split("\t")
        except ValueError as exc:
            raise ValueError(f"Invalid Apertium TSV line: {line!r}") from exc
        add_entry(entries, surface, lemma, tag)
    return len(entries) - before


def load_reviewed_lexicon(path: Path, entries: set[Analysis]) -> int:
    """Load small, human-reviewed foundational entries kept in this module."""
    before = len(entries)
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line or line.startswith("#"):
            continue
        try:
            surface, lemma, tag = line.split("\t")
        except ValueError as exc:
            raise ValueError(f"Invalid reviewed lexicon line: {line!r}") from exc
        add_entry(entries, surface, lemma, tag)
    return len(entries) - before


def write_outputs(entries: set[Analysis], source_counts: dict[str, int], augmentation_revision: str) -> None:
    SOURCE_ROOT.mkdir(parents=True, exist_ok=True)
    sorted_entries = sorted(entries)
    pos_lines = [f"{entry.surface}\t{entry.lemma}\t{entry.tag}" for entry in sorted_entries]
    spell_words = sorted({entry.surface for entry in sorted_entries})
    (SOURCE_ROOT / "aranese.tsv").write_text("\n".join(pos_lines) + "\n", encoding="utf-8")
    (SOURCE_ROOT / "oc_ES_aranes.txt").write_text("\n".join(spell_words) + "\n", encoding="utf-8")
    (SOURCE_ROOT / "generation-report.json").write_text(
        json.dumps(
            {
                "apertium_lock": (MODULE_ROOT / "tools/apertium-oci.lock").read_text(encoding="utf-8").splitlines(),
                "augmentation_revision": augmentation_revision,
                "source_counts": source_counts,
                "analyses": len(sorted_entries),
                "spellings": len(spell_words),
            },
            ensure_ascii=False,
            indent=2,
        ) + "\n",
        encoding="utf-8",
    )


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dictionary", type=Path,
                        help="Authorized Aranese dictionary JSON export.")
    parser.add_argument("--verbs", type=Path,
                        help="Authorized Aranese verb-paradigm JSON export.")
    parser.add_argument(
        "--apertium-tsv",
        type=Path,
        help="Public oci@aran surface<TAB>lemma<TAB>tag TSV export.",
    )
    parser.add_argument("--augmentation-revision", default="not-applicable",
                        help="Auditable revision label for authorized augmentation.")
    args = parser.parse_args()

    entries: set[Analysis] = set()
    counts: dict[str, int] = {}
    if args.apertium_tsv:
        counts["apertium_oci_aran"] = load_apertium_expansion(args.apertium_tsv, entries)
    if args.dictionary:
        counts["authorized_dictionary"] = load_dictionary(args.dictionary, entries)
    if args.verbs:
        counts["authorized_verbs"] = load_verbs(args.verbs, entries)
    counts["reviewed_lexicon"] = load_reviewed_lexicon(REVIEWED_LEXICON, entries)
    if len(counts) == 1:
        parser.error("provide --apertium-tsv and/or authorized --dictionary/--verbs inputs")
    write_outputs(entries, counts, args.augmentation_revision)


if __name__ == "__main__":
    main()
