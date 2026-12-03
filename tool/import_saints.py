#!/usr/bin/env python3
"""Import other saints' texts from Marathi Wikisource.

  - संत नामदेव: "नामदेव अभंगगाथा" (a selection of ~100 abhangs)
  - संत ज्ञानेश्वर: "पसायदान"

Licence: texts are public domain (India); Wikisource transcription is CC BY-SA 4.0.

Usage (from the project root):
    python -X utf8 tool/import_saints.py [--refresh]

Writes assets/data/saints_wikisource.json. Shares helpers with import_tukaram.py.
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
import pathlib
import re
import sys
import urllib.parse

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from import_tukaram import (  # noqa: E402
    DEV_DIGITS, ROOT, TO_ASCII, clean, fetch, looks_broken, transliterate,
)

OUT = ROOT / "assets" / "data" / "saints_wikisource.json"
TO_DEV = str.maketrans("0123456789", DEV_DIGITS)


def wiki_url(title: str) -> str:
    return "https://mr.wikisource.org/wiki/" + urllib.parse.quote(title.replace(" ", "_"))


def norm_marks(s: str) -> str:
    """'||३||' / '॥ 3 ॥' → '॥३॥'."""
    s = s.replace("||", "॥")
    return re.sub(r"॥\s*([0-9०-९]+)\s*॥", lambda m: "॥" + m.group(1).translate(TO_DEV) + "॥", s)


def lines_at_dandas(verse: str) -> str:
    """Put each '।'-separated part of a charan on its own line."""
    parts = [p.strip() for p in verse.split("।") if p.strip()]
    return " ।\n".join(parts)


def song(id_, saint, num, verses_mr, topic_mr="", topic_en="", review=True):
    verses = [{"mr": v, "en": transliterate(v)} for v in verses_mr]
    first = re.split(r"[।॥,]", verses_mr[0])[0].strip()
    s = {
        "id": id_, "type": "abhang", "saint": saint, "num": num,
        "titleMr": first, "titleEn": transliterate(first),
        "topicMr": topic_mr, "topicEn": topic_en, "verses": verses,
    }
    if review:
        s["review"] = True
    return s


# --------------------------------------------------------------------------- Namdev
def parse_namdev(text: str, problems: list[str]) -> list[dict]:
    body = "\n".join(re.findall(r"<poem>(.*?)</poem>", text, re.S)) or text
    out, seen = [], set()
    for raw in body.splitlines():
        line = clean(raw)
        m = re.match(r"^([०-९0-9]+)\s*\.*\s+(.+)$", line)  # "४४.." also occurs
        if not m:
            continue
        n = int(m.group(1).translate(TO_ASCII))
        if n in seen:
            problems.append(f"नामदेव {n}: duplicate number, kept first")
            continue
        seen.add(n)
        rest = norm_marks(m.group(2))
        # Split into charans at each ॥n॥ mark, keeping the mark.
        verses = [v.strip() for v in re.findall(r".*?॥[^॥]+॥", rest)]
        tail = re.sub(r".*॥[^॥]+॥", "", rest).strip()
        if tail:
            verses.append(tail)
        if not verses:
            problems.append(f"नामदेव {n}: no verses")
            continue
        if any(looks_broken(v) for v in verses):
            problems.append(f"नामदेव {n}: suspicious characters")
        out.append(song(f"namdev-{n}", "namdev", n, [lines_at_dandas(v) for v in verses]))
    return out


# --------------------------------------------------------------------------- Pasaydan
def parse_pasaydan(text: str) -> dict:
    body = "\n".join(re.findall(r"<poem>(.*?)</poem>", text, re.S))
    verses = []
    for block in re.split(r"\n\s*\n", body):
        lines = [clean(l) for l in block.splitlines() if clean(l)]
        if lines:
            verses.append(norm_marks("\n".join(lines)))
    s = song("dnyaneshwar-pasaydan", "dnyaneshwar", None, verses, review=True)
    # Known by name rather than first line; first line becomes the subtitle topic.
    s["topicMr"], s["topicEn"] = s["titleMr"], s["titleEn"]
    s["titleMr"], s["titleEn"] = "पसायदान", "Pasaydan"
    return s


# --------------------------------------------------------------------------- main
WORKS = {
    "नामदेव अभंगगाथा": "namdev",
    "पसायदान": "pasaydan",
}


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--refresh", action="store_true")
    args = ap.parse_args()

    problems: list[str] = []
    songs: list[dict] = []
    revisions: dict[str, int] = {}
    for title, kind in WORKS.items():
        revid, text = fetch(title, args.refresh)
        revisions[title] = revid
        if kind == "namdev":
            got = parse_namdev(text, problems)
            print(f"  {title}: {len(got)} abhangs (rev {revid})")
            songs.extend(got)
        else:
            s = parse_pasaydan(text)
            print(f"  {title}: {len(s['verses'])} ovis (rev {revid})")
            songs.append(s)

    out = {
        "source": {
            "name": "नामदेव अभंगगाथा, पसायदान — मराठी विकिस्रोत (Marathi Wikisource)",
            "url": wiki_url("वर्ग:संतसाहित्य"),
            "license": "Text: public domain (India). Transcription: CC BY-SA 4.0, Wikisource contributors.",
            "licenseUrl": "https://creativecommons.org/licenses/by-sa/4.0/",
            "retrieved": dt.date.today().isoformat(),
            "revisions": revisions,
        },
        "songs": songs,
    }
    OUT.write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"\nWrote {len(songs)} texts → {OUT.relative_to(ROOT)}")
    if problems:
        print(f"{len(problems)} problem(s):")
        for p in problems[:30]:
            print("  -", p)


if __name__ == "__main__":
    main()
