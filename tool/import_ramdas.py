#!/usr/bin/env python3
"""Import Samarth Ramdas's shlokas and stotras from Marathi Wikisource.

Works: मनाचे श्लोक, करुणाष्टके, चतुर्दश मारुती स्तोत्रे, उत्तम गुण, सवाई,
सोलिव सुख, शिवराजास आठवावें.

Licence: texts are public domain (India); Wikisource transcription is CC BY-SA 4.0.

Usage (from the project root):
    python -X utf8 tool/import_ramdas.py [--refresh]

Writes assets/data/ramdas_wikisource.json (type "stotra", one entry per piece).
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
from import_tukaram import DEV_DIGITS, ROOT, TO_ASCII, fetch, looks_broken, transliterate  # noqa: E402

OUT = ROOT / "assets" / "data" / "ramdas_wikisource.json"
TO_DEV = str.maketrans("0123456789", DEV_DIGITS)

# title on Wikisource → (id slug, Marathi name, English name, how to split into pieces)
#   "single"   one text
#   "restart"  a new piece starts whenever verse numbering restarts at 1
#   "headings" a new piece starts at each == heading == (heading = piece name)
WORKS = [
    ("मनाचे श्लोक", "manache-shlok", "मनाचे श्लोक", "Manache Shlok", "single"),
    ("करुणाष्टके", "karunashtake", "करुणाष्टके", "Karunashtake", "restart"),
    ("चतुर्दश मारूती स्तोत्रे", "maruti-stotra", "मारुती स्तोत्रे", "Maruti Stotra", "restart"),
    ("उत्तम गुण", "uttam-gun", "उत्तम गुण", "Uttam Gun", "single"),
    ("सवाई", "savai", "सवाई", "Savai", "headings"),
    ("सोलिव सुख", "soliv-sukh", "सोलिव सुख", "Soliv Sukh", "single"),
    ("शिवराजास आठवावें", "shivrajas-athvave", "शिवराजास आठवावें", "Shivrajas Athvave", "single"),
]

MARK = re.compile(r"॥\s*([०-९0-9]+)\s*॥")


def normalise(line: str) -> str:
    line = re.sub(r"<[^>]+>", " ", line)                       # <br/>, </br>, <p>, <span>…
    line = re.sub(r"\[\[(?:[^|\]]*\|)?([^\]]*)\]\]", r"\1", line)
    line = re.sub(r"\{\{[^}]*\}\}", "", line)
    line = line.replace("'''", "").replace("''", "")
    line = re.sub(r"।\s*।", "॥", line).replace("||", "॥")   # "। । १। ।" → "॥ १॥"
    line = re.sub(r"(?<=\S)\s*\|\s*", " । ", line)             # lone | → ।
    line = re.sub(r"\s+", " ", line).strip()
    return MARK.sub(lambda m: "॥" + m.group(1).translate(TO_DEV) + "॥", line)


def is_prose(line: str) -> bool:
    """Explanatory notes: bullets, indented notes, or sentences ending in a full stop."""
    if line.startswith(("*", "(")):
        return True
    # Junk pasted from web forums (English words, symbols, dates) and bare numbers.
    if re.search(r"[A-Za-zͰ-Ͽ一-鿿~\[\]]", line) or re.fullmatch(r"[०-९0-9]+", line):
        return True
    if "।" in line or "॥" in line:
        return False
    return line.endswith((".", ":", "-", "–")) or len(line) > 90


def split_lines(verse_lines: list[str]) -> str:
    """Join a verse's lines; a single long line with several । is broken at each ।."""
    if len(verse_lines) == 1 and verse_lines[0].count("।") >= 2:
        parts = [p.strip() for p in verse_lines[0].split("।") if p.strip()]
        return " ।\n".join(parts)
    return "\n".join(l.lstrip(":").strip() for l in verse_lines)


def strip_header(text: str) -> str:
    """Remove the leading {{शीर्ष …}} template, which may contain nested {{…}}."""
    start = text.find("{{शीर्ष")
    if start < 0:
        return text
    depth, i = 0, start
    while i < len(text) - 1:
        if text.startswith("{{", i):
            depth, i = depth + 1, i + 2
        elif text.startswith("}}", i):
            depth, i = depth - 1, i + 2
            if depth == 0:
                return text[:start] + text[i:]
        else:
            i += 1
    return text


def parse(text: str, mode: str, work_mr: str) -> list[dict]:
    """Returns pieces: [{"name": str|None, "verses": [str]}]."""
    text = strip_header(text)
    text = re.sub(r"\[\[वर्ग:[^\]]*\]\]", "", text)
    pieces: list[dict] = []
    cur = {"name": None, "verses": []}
    buf: list[str] = []
    last_num = 0

    def new_piece(name=None):
        nonlocal cur, last_num
        if cur["verses"]:
            pieces.append(cur)
        cur = {"name": name, "verses": []}
        last_num = 0

    for raw in text.splitlines():
        h = re.match(r"^\s*=+\s*(.*?)\s*=+\s*$", raw)
        if h:
            buf.clear()
            if mode == "headings":
                name = normalise(h.group(1))
                new_piece(None if name == work_mr else name)
            continue
        line = normalise(raw.lstrip(": "))
        if not line or is_prose(line):
            continue
        if re.fullmatch(r"॥[^०-९0-9॥]*॥", line):            # "॥ जय जय रघुवीर समर्थ ॥"
            continue
        buf.append(line)
        m = MARK.search(line)
        if not m:
            continue
        num = int(m.group(1).translate(TO_ASCII))
        if mode == "restart" and num == 1 and last_num > 1:
            new_piece()
        last_num = num
        cur["verses"].append(split_lines(buf))
        buf.clear()
    new_piece()
    # Drop the "सवाई" introduction (it has no piece name and only a sample verse).
    if mode == "headings":
        pieces = [p for p in pieces if p["name"]]
    # Drop exact duplicates (विठ्ठलाची सवाई appears twice on the page).
    seen, unique = set(), []
    for p in pieces:
        if tuple(p["verses"]) not in seen:
            seen.add(tuple(p["verses"]))
            unique.append(p)
    return unique


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--refresh", action="store_true")
    args = ap.parse_args()

    songs, revisions, problems = [], {}, []
    for title, slug, work_mr, work_en, mode in WORKS:
        revid, text = fetch(title, args.refresh)
        revisions[title] = revid
        pieces = parse(text, mode, work_mr)
        print(f"  {title}: {len(pieces)} piece(s), "
              f"{sum(len(p['verses']) for p in pieces)} verses (rev {revid})")
        for i, p in enumerate(pieces, 1):
            first = re.split(r"[।॥,\n]", p["verses"][0])[0].strip()
            single = len(pieces) == 1
            title_mr = work_mr if single else (p["name"] or first)
            if any(looks_broken(v) for v in p["verses"]):
                problems.append(f"{work_mr} {i}: suspicious characters")
            songs.append({
                "id": f"ramdas-{slug}" + ("" if single else f"-{i}"),
                "type": "stotra",
                "saint": "ramdas",
                "num": None if single else i,
                "workMr": work_mr,
                "workEn": work_en,
                "titleMr": title_mr,
                "titleEn": work_en if single else transliterate(title_mr).translate(
                    str.maketrans(DEV_DIGITS, "0123456789")),
                "topicMr": first if title_mr != first else work_mr,
                "topicEn": transliterate(first) if title_mr != first else work_en,
                "verses": [{"mr": v, "en": transliterate(v)} for v in p["verses"]],
                "review": True,
            })

    out = {
        "source": {
            "name": "समर्थ रामदास साहित्य — मराठी विकिस्रोत (Marathi Wikisource)",
            "url": "https://mr.wikisource.org/wiki/" + urllib.parse.quote("वर्ग:रामदास_स्वामी_यांचे_साहित्य"),
            "license": "Text: public domain (India). Transcription: CC BY-SA 4.0, Wikisource contributors.",
            "licenseUrl": "https://creativecommons.org/licenses/by-sa/4.0/",
            "retrieved": dt.date.today().isoformat(),
            "revisions": revisions,
        },
        "songs": songs,
    }
    OUT.write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"\nWrote {len(songs)} pieces → {OUT.relative_to(ROOT)}")
    for p in problems:
        print("  -", p)


if __name__ == "__main__":
    main()
