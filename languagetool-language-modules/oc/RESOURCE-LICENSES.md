# Aranese language resources

## Public morphology baseline

`tools/generate_aranese_resources.py` accepts a TSV export from the Aranese
(`oci@aran`) variant of [Apertium apertium-oci](https://github.com/apertium/apertium-oci),
pinned in `tools/apertium-oci.lock`. Apertium-derived rows retain its
GPL-3.0-or-later notice and attribution. The first source snapshot deliberately
does not claim Apertium-derived rows: the full expansion needs maintainer review
because it is too large to package without a documented filtering policy.

## Authorized Aranese augmentation

The project owner confirmed on 2026-08-23 that public redistribution of derived
Aranese lexical and rule data for this LanguageTool module is authorized. Raw
IEA-AALO PDFs, raw conversions, and private/training-only corpus text are never
copied into this module. Every imported local word form must retain source and
revision metadata in the generator report.

## Review boundary

Rules and their examples are independently authored and reviewed against the
normative sources. Corpus material is used only in non-public evaluation unless
its individual provenance explicitly allows redistribution.
