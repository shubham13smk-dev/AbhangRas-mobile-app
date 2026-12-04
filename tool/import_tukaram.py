#!/usr/bin/env python3
"""Import Sant Tukaram's Gatha from Marathi Wikisource into the app.

Source : https://mr.wikisource.org/wiki/तुकाराम_गाथा
Licence: text is public domain (India); Wikisource transcription is CC BY-SA 4.0.

Usage (from the project root):
    python -X utf8 tool/import_tukaram.py            # uses cached pages if present
    python -X utf8 tool/import_tukaram.py --refresh  # re-download from Wikisource

Writes assets/data/tukaram_gatha.json. Run once before building; the app
itself never goes online.
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
import pathlib
import re
import sys
import time
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
CACHE = ROOT / "tool" / ".cache" / "wikisource"
OUT = ROOT / "assets" / "data" / "tukaram_gatha.json"

API = "https://mr.wikisource.org/w/api.php"
BASE_TITLE = "तुकाराम गाथा"
SOURCE_URL = "https://mr.wikisource.org/wiki/" + urllib.parse.quote("तुकाराम_गाथा")
HEADERS = {"User-Agent": "AbhangRasImporter/1.0 (offline Marathi abhang reader; one-time import)"}

DEV_DIGITS = "०१२३४५६७८९"
TO_ASCII = str.maketrans(DEV_DIGITS, "0123456789")


# --------------------------------------------------------------------------- fetch
def api(params: dict) -> dict:
    params = {**params, "format": "json", "formatversion": "2"}
    req = urllib.request.Request(API + "?" + urllib.parse.urlencode(params), headers=HEADERS)
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                return json.load(r)
        except Exception as e:  # network hiccup → back off and retry
            if attempt == 3:
                raise
            print(f"  retry after error: {e}", file=sys.stderr)
            time.sleep(2 * (attempt + 1))
    raise RuntimeError("unreachable")


def range_titles() -> list[str]:
    d = api({"action": "query", "list": "prefixsearch", "pssearch": BASE_TITLE + "/गाथा ",
             "pslimit": "50"})
    titles = [p["title"] for p in d["query"]["prefixsearch"]
              if re.search(r"/गाथा [०-९]+ ते [०-९]+$", p["title"])]
    # Sort by starting number.
    return sorted(titles, key=lambda t: int(re.search(r"गाथा ([०-९]+)", t).group(1).translate(TO_ASCII)))


def fetch(title: str, refresh: bool) -> tuple[int, str]:
    CACHE.mkdir(parents=True, exist_ok=True)
    f = CACHE / (re.sub(r"[^\w]+", "_", title) + ".json")
    if f.exists() and not refresh:
        d = json.loads(f.read_text(encoding="utf-8"))
        return d["revid"], d["text"]
    d = api({"action": "query", "prop": "revisions", "rvprop": "content|ids", "rvslots": "main",
             "titles": title})
    rev = d["query"]["pages"][0]["revisions"][0]
    revid, text = rev["revid"], rev["slots"]["main"]["content"]
    f.write_text(json.dumps({"revid": revid, "text": text}, ensure_ascii=False), encoding="utf-8")
    time.sleep(0.5)  # be polite to Wikimedia
    return revid, text


# --------------------------------------------------------------------------- parse
HEADING = re.compile(r"^(?P<name>[^\d०-९॥]+?)\s*-\s*अभंग\s*(?P<count>[०-९0-9]+)\s*$")
NUMBER = re.compile(r"^[०-९0-9]+\.?$")

# Pages after गाथा ६०० were converted from a legacy (non-Unicode) font and carry
# systematic errors; tool/legacy_fixes.py repairs them (rules + dictionary).
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from legacy_fixes import DictionaryFixer, fix_rules, looks_broken, word_counts  # noqa: E402

SECTION_END = re.compile(r"^॥\s*[०-९0-9]+\s*॥$")
MARK = re.compile(r"॥\s*(ध्रु\.?|[०-९0-9]+)\s*॥\s*$")


def clean(line: str) -> str:
    line = re.sub(r"<[^>]+>", "", line)          # stray HTML tags
    line = re.sub(r"\[\[(?:[^|\]]*\|)?([^\]]*)\]\]", r"\1", line)  # wiki links
    line = line.replace("'''", "").replace("''", "")
    line = re.sub(r"\{\{[^}]*\}\}", "", line)    # templates
    line = re.sub(r"॥\s*ध्रु\.?\s*॥\.?", "॥ध्रु.॥", line)  # normalise refrain mark
    line = re.sub(r"॥\.$", "॥", line.strip())
    return re.sub(r"\s+", " ", line).strip()


def parse(text: str, problems: list[str]) -> list[dict]:
    # Parse the whole page: some abhangs sit outside <poem> blocks.
    text = re.sub(r"</?poem>", "\n", text)
    text = re.sub(r"\[\[वर्ग:[^\]]*\]\]", "", text)
    poems = [text]
    songs: list[dict] = []
    topic = ""
    cur: dict | None = None

    def flush():
        nonlocal cur
        if cur and cur["verses"]:
            songs.append(cur)
        elif cur:
            problems.append(f"गाथा {cur['num']}: no verses")
        cur = None

    for block in poems:
        for raw in block.splitlines():
            line = clean(raw)
            if not line:
                continue
            if m := HEADING.match(line):
                flush()
                topic = m.group("name").strip()
                continue
            if NUMBER.match(line):
                flush()
                cur = {"num": int(line.rstrip(".").translate(TO_ASCII)), "topic": topic, "verses": []}
                continue
            if SECTION_END.match(line):
                flush()
                continue
            if cur is None:
                continue  # text outside an abhang (notes, headers)
            refrain = bool(re.search(r"॥\s*ध्रु", line))
            if not MARK.search(line):
                # Wrapped line without an end mark: join with the previous verse.
                if cur["verses"] and not MARK.search(cur["verses"][-1]["raw"]):
                    cur["verses"][-1]["raw"] += " " + line
                    continue
            cur["verses"].append({"raw": line, "refrain": refrain})
    flush()
    return songs


def split_halves(line: str) -> str:
    """'A । B ॥१॥' → 'A ।\\nB ॥१॥' (one charan shown on two lines)."""
    parts = [p.strip() for p in line.split("।")]
    if len(parts) == 2 and parts[0] and parts[1]:
        return f"{parts[0]} ।\n{parts[1]}"
    return line


# --------------------------------------------------------------------------- transliteration
CONS = {
    "क": "k", "ख": "kh", "ग": "g", "घ": "gh", "ङ": "n", "च": "ch", "छ": "chh", "ज": "j",
    "झ": "jh", "ञ": "n", "ट": "t", "ठ": "th", "ड": "d", "ढ": "dh", "ण": "n", "त": "t",
    "थ": "th", "द": "d", "ध": "dh", "न": "n", "प": "p", "फ": "ph", "ब": "b", "भ": "bh",
    "म": "m", "य": "y", "र": "r", "ल": "l", "ळ": "l", "व": "v", "श": "sh", "ष": "sh",
    "स": "s", "ह": "h",
}
VOWELS = {"अ": "a", "आ": "a", "इ": "i", "ई": "i", "उ": "u", "ऊ": "u", "ऋ": "ru", "ए": "e",
          "ऐ": "ai", "ओ": "o", "औ": "au", "ॲ": "a", "ऑ": "o"}
MATRAS = {"ा": "a", "ि": "i", "ी": "i", "ु": "u", "ू": "u", "ृ": "ru", "े": "e", "ै": "ai",
          "ो": "o", "ौ": "au", "ॅ": "a", "ॉ": "o"}
HALANT, NUKTA = "्", "़"


def translit_word(w: str) -> str:
    w = w.replace("ज्ञ", "\x01")  # ज्ञ → dny (Marathi pronunciation)
    out: list[str] = []
    i = 0
    while i < len(w):
        c = w[i]
        nxt = w[i + 1] if i + 1 < len(w) else ""
        if c in CONS or c == "\x01":
            latin = "dny" if c == "\x01" else CONS[c]
            # Doubled aspirate: ठ्ठ → tth (विठ्ठल → vitthal), द्ध → ddh.
            if c != "\x01" and len(latin) > 1 and latin.endswith("h") and w[i + 1:i + 3] == HALANT + c:
                latin = latin[:-1]
            out.append(latin)
            j = i + 1
            if j < len(w) and w[j] == NUKTA:
                j += 1
            n = w[j] if j < len(w) else ""
            if n == HALANT:
                i = j + 1
                continue
            if n in MATRAS:
                out.append(MATRAS[n])
                i = j + 1
                continue
            out.append("a\x02")  # inherent vowel (may be dropped at word end)
            i = j
            continue
        if c in VOWELS:
            out.append(VOWELS[c])
        elif c in "ंँ":
            out.append("n")
        elif c == "ः":
            out.append("h")
        elif c in "ऽऩ" + NUKTA + HALANT:  # ऩ: leftover legacy-font artefact
            pass
        else:
            out.append(c)
        i += 1
    s = "".join(out)
    # Drop the final inherent 'a' (सुंदर → sundar, ध्यान → dhyan), but keep it for
    # one-syllable words (न → na) and after a conjunct (त्रैलोक्य → trailokya).
    ends_in_conjunct = len(w) >= 2 and w[-2] == HALANT
    if s.endswith("a\x02") and re.search(r"[aeiou]", s[:-2]) and not ends_in_conjunct:
        s = s[:-2]
    return s.replace("\x02", "")


def transliterate(text: str) -> str:
    def mark(m: re.Match) -> str:
        inner = m.group(1).strip()
        return "||Dhru||" if inner.startswith("ध्रु") else f"||{inner.translate(TO_ASCII)}||"

    # Only verse-number / refrain marks; a lone ॥ (a half-verse end in some texts) → "||".
    text = re.sub(r"॥\s*(ध्रु\.?|[०-९0-9]+)\s*॥", mark, text)
    text = text.replace("॥", "||").replace("।", "|")
    lines = []
    for line in text.split("\n"):
        words = re.split(r"(\s+)", line)
        t = "".join(translit_word(w) if re.search(r"[ऀ-ॿ]", w) else w for w in words)
        lines.append(t[:1].upper() + t[1:])
    return "\n".join(lines)


# --------------------------------------------------------------------------- main
def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--refresh", action="store_true", help="re-download pages from Wikisource")
    args = ap.parse_args()

    titles = range_titles()
    if len(titles) < 10:
        sys.exit(f"Expected ~15 range pages, found {len(titles)}: {titles}")
    print(f"{len(titles)} pages")

    problems: list[str] = []
    revisions: dict[str, int] = {}
    parsed: list[dict] = []
    for t in titles:
        revid, text = fetch(t, args.refresh)
        revisions[t] = revid
        got = parse(text, problems)
        print(f"  {t}: {len(got)} abhangs (rev {revid})")
        parsed.extend(got)

    # Deduplicate & check numbering continuity.
    by_num: dict[int, dict] = {}
    for s in parsed:
        if s["num"] in by_num:
            problems.append(f"गाथा {s['num']}: duplicate number, kept first")
            continue
        by_num[s["num"]] = s
    nums = sorted(by_num)
    missing = sorted(set(range(1, nums[-1] + 1)) - set(nums))
    if missing:
        problems.append(f"missing numbers ({len(missing)}): {missing[:30]}{' …' if len(missing) > 30 else ''}")

    # Repair the legacy-font pages (गाथा ६०१+): rules first, then a dictionary pass that
    # trusts words from the clean गाथा १–६०० and protects words found in other clean texts.
    LEGACY_FROM = 601
    for s in by_num.values():
        if s["num"] >= LEGACY_FROM:
            for v in s["verses"]:
                v["raw"] = fix_rules(v["raw"])
    known = word_counts(v["raw"] for s in by_num.values() if s["num"] < LEGACY_FROM for v in s["verses"])
    corpus = word_counts(v["raw"] for s in by_num.values() if s["num"] >= LEGACY_FROM for v in s["verses"])
    protect: set[str] = set()
    for other in ("saints_wikisource.json", "ramdas_wikisource.json"):
        p = ROOT / "assets" / "data" / other
        if p.exists():
            protect |= set(word_counts(v["mr"] for x in json.loads(p.read_text(encoding="utf-8"))["songs"]
                                       for v in x["verses"]))
    fixer = DictionaryFixer(known, corpus, protect)
    for s in by_num.values():
        if s["num"] >= LEGACY_FROM:
            for v in s["verses"]:
                v["raw"] = fixer.fix_line(v["raw"])
    print(f"dictionary pass: {len(fixer.changes)} distinct words repaired")

    songs = []
    still_broken = 0
    for n in nums:
        s = by_num[n]
        legacy = n >= LEGACY_FROM
        verses = []
        broken = False
        for v in s["verses"]:
            raw = v["raw"]
            # Verse numbers in Devanagari digits everywhere (॥1॥ → ॥१॥).
            raw = re.sub(r"॥\s*([0-9]+)\s*॥",
                         lambda m: "॥" + m.group(1).translate(str.maketrans("0123456789", DEV_DIGITS)) + "॥",
                         raw)
            broken |= looks_broken(raw)
            mr = split_halves(raw)
            verse = {"mr": mr, "en": transliterate(mr)}
            if v["refrain"]:
                verse["refrain"] = True
            verses.append(verse)
        still_broken += broken
        first = re.split(r"[।॥]", verses[0]["mr"])[0].strip()
        song = {
            "id": f"tukaram-{n}",
            "type": "abhang",
            "saint": "tukaram",
            "num": n,
            "titleMr": first,
            "titleEn": transliterate(first),
            "topicMr": s["topic"],
            "topicEn": transliterate(s["topic"]) if s["topic"] else "",
            "verses": verses,
        }
        if legacy:
            song["review"] = True  # text not yet proofread against a printed edition
        songs.append(song)

    out = {
        "source": {
            "name": "तुकाराम गाथा — मराठी विकिस्रोत (Marathi Wikisource)",
            "url": SOURCE_URL,
            "license": "Text: public domain (India). Transcription: CC BY-SA 4.0, Wikisource contributors.",
            "licenseUrl": "https://creativecommons.org/licenses/by-sa/4.0/",
            "retrieved": dt.date.today().isoformat(),
            "revisions": revisions,
        },
        "songs": songs,
    }
    OUT.write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"\nWrote {len(songs)} abhangs → {OUT.relative_to(ROOT)} "
          f"({OUT.stat().st_size / 1e6:.1f} MB)")
    topics = {s["topicMr"] for s in songs if s["topicMr"]}
    print(f"{len(topics)} sections (topics)")
    review = sum(1 for s in songs if s.get("review"))
    print(f"{review} abhangs marked for proofreading (गाथा ६०१+); "
          f"{still_broken} still contain detectable conversion errors")
    if problems:
        print(f"\n{len(problems)} problem(s):")
        for p in problems[:40]:
            print("  -", p)


if __name__ == "__main__":
    main()
