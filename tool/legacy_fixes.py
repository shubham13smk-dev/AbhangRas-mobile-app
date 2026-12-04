"""Repairs for Tukaram Gatha 601+ on Marathi Wikisource, which was converted from a
legacy (non-Unicode) Devanagari font and carries systematic glyph-mapping errors.

Two layers:
  1. fix_rules(line)        deterministic rules, each derived from the clean Gatha 1–600
                            (same poet, same printed edition conventions);
  2. DictionaryFixer        for the remaining misplaced ि (vowel sign i), tries each possible
                            position and keeps the one that is a known word.

Used by tool/import_tukaram.py.
"""
from __future__ import annotations

import collections
import re

C = "[क-हक़-य़ॹ-ॿ]़?"  # consonant (+ nukta)
CLUSTER = f"{C}(?:्{C})*"                          # consonants joined by halant
SIGNS = "[ा-ौॢॣँ-ः]"       # vowel signs, anusvara, visarga
VOWELISH = "[ा-ौअ-औँं]"    # vowel signs, independent vowels, anusvara
I = "ि"                                             # ि
WORD = re.compile(r"[ऀ-ॣॱ-ॿ]+")      # Devanagari letters (no danda/digits)


def fix_rules(line: str) -> str:
    s = line
    # Latin letters left by the font conversion stand for conjuncts:
    # Y = ज्ञ, H = क्त (भH → भक्त), k = त्त् (सkव → सत्त्व), I = क्ष् (लIमी → लक्ष्मी).
    # (j and h occur only a handful of times with no clear meaning; they stay flagged.)
    # The Y glyph always carries a ा: "Yा" = ज्ञ (Yाान → ज्ञान, आYाा → आज्ञा, यYा → यज्ञ).
    s = s.replace("Yा", "ज्ञ")
    s = s.replace("Y", "ज्ञ").replace("H", "क्त").replace("k", "त्त्").replace("I", "क्ष्")
    s = s.replace("jयै", "त्रै")  # jयैलोक्य → त्रैलोक्य (other lone j's stay flagged)
    # ऩ (U+0929) after इ stands for long ई: होइऩल → होईल, डोइऩ → डोई; at a word start it is न.
    s = s.replace("इऩ", "ई")
    s = re.sub(r"(^|[\s।॥])ऩ", r"\1न", s)
    # "इप" = ईं: देइप → देईं (Gatha 3: "देईं मज प्रेम").
    s = re.sub(r"इप(?=$|[\s।॥,])", "ईं", s)
    # ऑ = ळ्: मोकऑया → मोकळ्या, जिव्हाऑयाची → जिव्हाळ्याची.
    s = s.replace("ऑ", "ळ्")
    # ऴ = ी: तोंडऴिचया → तोंडीिचया (the stray ि is moved below).
    s = s.replace("ऴ", "ी")
    # Non-initial ए right after a consonant = ्य, and एा = ्या: कोरडएा → कोरड्या, बाहए → बाह्य.
    s = re.sub(rf"({C})एा", "\\1्या", s)
    s = re.sub(rf"({C})ए", "\\1्य", s)
    # A doubled ा is never valid: ज्ञाान → ज्ञान.
    s = re.sub("ा{2,}", "ा", s)
    # Word-final ुि lost its क्त ligature: भुि मुि → भुक्ति मुक्ति, युि → युक्ति.
    s = re.sub(r"ुि(?=$|[\s।॥,])", "ुक्ति", s)
    # ि typed before its consonant cluster, possibly with ं in between:
    # इंिद्रयें → इंद्रियें, नििंश्चती → निश्चिंती. Only safe after a vowel sign/vowel/ं/ि,
    # where the ि cannot belong to the preceding letter.
    for _ in range(3):
        new = re.sub(rf"(?<={VOWELISH})ि(ं?)({CLUSTER})", "\\2ि\\1", s)
        new = re.sub(rf"(?<=ि)ि(ं?)({CLUSTER})", "\\2ि\\1", new)
        if new == s:
            break
        s = new
    # A word can't start with ि: िप्रय → प्रिय, िस्थती → स्थिती, िब्रद → ब्रिद.
    s = re.sub(rf"(^|[\s।॥,])ि({CLUSTER})", r"\1\2ि", s)
    # ऩ elsewhere = reph र् belonging before the preceding syllable: वणिऩतां → वर्णितां.
    s = re.sub(rf"({CLUSTER})({SIGNS}?)ऩ", "र्\\1\\2", s)
    # Old printing writes ह्म for म्ह (ह्मणे, तुह्मां); Gatha 1–600 uses म्ह. Keep ब्रह्म.
    s = re.sub(r"(?<!ब्र)ह्म", "म्ह", s)
    # Space before verse marks / dandas, as in Gatha 1–600: "चालिला॥" → "चालिला ॥".
    s = re.sub(r"(?<=[^\s])(॥|।)", r" \1", s)
    # …but no spaces inside a verse mark: "॥ १ ॥" / "॥ध्रु. ॥" → "॥१॥" / "॥ध्रु.॥".
    s = re.sub(r"॥\s*([०-९0-9]+|ध्रु\.?)\s*॥", r"॥\1॥", s)
    return s


def looks_broken(line: str) -> bool:
    """Signs that a line still holds legacy-conversion errors."""
    return bool(re.search(r"[A-Za-z]|ऩ|ऑ|ऴ|िि|ाा|(^|\s)ि|ंि|ुि", line))


# Genuine words the dictionary pass would otherwise "correct" into a different word
# (checked by hand): मिळतां (getting), गिळत (swallowing), उताविळ (eager), सरि (like/equal),
# निमलें (subsided), पिडला (afflicted).
KEEP = frozenset({"मिळतां", "गिळत", "उताविळ", "सरि", "निमलें", "पिडला"})


class DictionaryFixer:
    """Moves a misplaced ि to the position that makes a known word.

    `known` counts words from trusted text (Gatha 1–600); `corpus` counts words from the
    text being repaired. A move is accepted when the result is a trusted word and the
    original is not, or when the result is clearly more common in the corpus itself.
    """

    def __init__(self, known: collections.Counter, corpus: collections.Counter,
                 protect: set[str] | frozenset[str] = frozenset()):
        self.known = known
        self.corpus = corpus
        # Words confirmed by other clean texts (Namdev, Ramdas): never "corrected".
        self.protect = frozenset(protect) | KEEP
        self.cache: dict[str, str] = {}
        self.changes: collections.Counter = collections.Counter()

    @staticmethod
    def candidates(word: str) -> set[str]:
        out = set()
        # Move one ि forward past the next consonant cluster (it was typed too early) …
        for m in re.finditer(I, word):
            rest = word[m.end():]
            c = re.match(CLUSTER, rest)
            if c:
                out.add(word[: m.start()] + c.group(0) + I + rest[c.end():])
        # … or backward onto the previous cluster (typed too late).
        for m in re.finditer(rf"({CLUSTER})(?!{I})({CLUSTER}){I}", word):
            out.add(word[: m.start()] + m.group(1) + I + m.group(2) + word[m.end():])
        out.discard(word)
        return out

    def fix_word(self, word: str) -> str:
        if word in self.cache:
            return self.cache[word]
        best = word
        if I in word and word not in self.known and word not in self.protect:
            scored = []
            for cand in self.candidates(word):
                if cand in self.known:
                    scored.append((2, self.known[cand], cand))
                elif self.corpus[cand] >= 3 and self.corpus[cand] >= 3 * max(1, self.corpus[word]):
                    scored.append((1, self.corpus[cand], cand))
            if scored:
                best = max(scored)[2]
                self.changes[(word, best)] += 1
        self.cache[word] = best
        return best

    def fix_line(self, line: str) -> str:
        return WORD.sub(lambda m: self.fix_word(m.group(0)), line)


def word_counts(lines) -> collections.Counter:
    c = collections.Counter()
    for line in lines:
        c.update(WORD.findall(line))
    return c
