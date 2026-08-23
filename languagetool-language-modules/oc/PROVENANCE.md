# Aranese resource provenance

The initial public source snapshot is built from user-authorized derived
Aranese lexical and verb data, plus `source/reviewed-lexicon.tsv`. Its exact
counts and the Apertium lock are recorded in `source/generation-report.json`.
No raw IEA-AALO PDF, raw conversion, or private/training-only corpus text is
contained in this module.

`tools/apertium-oci.lock` pins the intended open morphology baseline. Before
adding its expansion, the language maintainer must agree with LanguageTool on
the GPL packaging and a documented filtering policy: the unfiltered `oci@aran`
expansion is not a practical repository artifact. Once accepted, regenerate the
source snapshot with `tools/generate_aranese_resources.py --apertium-tsv ...`
and retain the count in the report.
