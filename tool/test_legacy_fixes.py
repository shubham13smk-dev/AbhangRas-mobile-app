"""Regression tests for tool/legacy_fixes.py.  Run:  python -X utf8 tool/test_legacy_fixes.py"""
import collections
import sys
import pathlib

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from legacy_fixes import DictionaryFixer, fix_rules, looks_broken  # noqa: E402

RULES = {
    # legacy glyphs
    "यYासििद्ध": "यज्ञसिद्धि",
    "भुिHमुिH जाल्या": "भुक्तिमुक्ति जाल्या",
    "लIमी ऐसी": "लक्ष्मी ऐसी",
    "महkव": "महत्त्व",
    "निर्मिलें jयैलोक्य": "निर्मिलें त्रैलोक्य",
    "होइऩल": "होईल",
    "ऩाहीं": "नाहीं",
    "देइप मज प्रेम": "देईं मज प्रेम",
    "मोकऑया": "मोकळ्या",
    "कोरडएा": "कोरड्या",
    "बाहएात्कारीं": "बाह्यात्कारीं",
    "ज्ञाान": "ज्ञान",
    # misplaced ि
    "इंिद्रयें": "इंद्रियें",
    "नििंश्चती": "निश्चिंती",
    "िप्रय सखा": "प्रिय सखा",
    "पािळतां": "पाळितां",
    # reph
    "वणिऩतां": "वर्णितां",
    "ददुऩर": "दर्दुर",
    # spelling convention and marks
    "तुका ह्मणे": "तुका म्हणे",
    "ब्रह्मज्ञाान": "ब्रह्मज्ञान",
    "सर्वभावें॥१॥": "सर्वभावें ॥१॥",
    "पाडिले ॥ध्रु.॥": "पाडिले ॥ध्रु.॥",
    "वदनासी ॥ 3 ॥": "वदनासी ॥3॥",
}

DICTIONARY = {
    "प्रायिश्चत्त": "प्रायश्चित्त",
    "किळकाळा": "कळिकाळा",
    "भिक्त": "भक्ति",
    "मिळतां": "मिळतां",   # real word: must not change
    "सरि": "सरि",         # real word: must not change
}


def main() -> int:
    failures = 0
    for src, want in RULES.items():
        got = fix_rules(src)
        if got != want:
            failures += 1
            print(f"RULE  {src!r}: got {got!r}, want {want!r}")
    known = collections.Counter({"प्रायश्चित्त": 3, "कळिकाळा": 2, "भक्ति": 20, "मळितां": 1, "सिर": 1})
    fixer = DictionaryFixer(known, collections.Counter())
    for src, want in DICTIONARY.items():
        got = fixer.fix_word(src)
        if got != want:
            failures += 1
            print(f"DICT  {src!r}: got {got!r}, want {want!r}")
    for line in ("तुका म्हणे", "भक्ति मुक्ति"):
        if looks_broken(line):
            failures += 1
            print(f"BROKEN false positive: {line!r}")
    total = len(RULES) + len(DICTIONARY) + 2
    print(f"{total - failures}/{total} passed")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
