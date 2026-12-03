#!/usr/bin/env python3
"""Download saint portraits from Wikimedia Commons, crop them square, record credits.

Only freely licensed images are used (public domain, GODL-India, CC BY-SA); their
credits are written to assets/images/saints/credits.json and shown in-app (ⓘ Sources).

Usage (from the project root):  python -X utf8 tool/fetch_saint_images.py
Needs Pillow (pip install pillow).
"""
from __future__ import annotations

import io
import json
import pathlib
import re
import time
import urllib.parse
import urllib.request

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets" / "images" / "saints"
API = "https://commons.wikimedia.org/w/api.php"
HEADERS = {"User-Agent": "AbhangRasImporter/1.0 (offline Marathi abhang reader; one-time import)"}
SIZE = 480

# saint id → (Commons file, crop box as fractions of width/height: left, top, right, bottom)
PICK = {
    "tukaram": ("File:Tukaram by Raja Ravi Varma.jpg", (0.24, 0.03, 0.76, 0.39)),
    "dnyaneshwar": ("File:Jnandev.jpg", (0.24, 0.03, 0.76, 0.39)),
    "namdev": ("File:Namdev 1970 stamp of India.jpg", (0.39, 0.10, 0.71, 0.54)),
    "eknath": ("File:Eknath 2003 stamp of India.jpg", (0.40, 0.13, 0.84, 0.46)),
    "ramdas": ("File:The original painting of samarth ramdas swami.jpg", (0.27, 0.06, 0.77, 0.38)),
}


def get(url: str) -> bytes:
    for attempt in range(6):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=HEADERS), timeout=60) as r:
                return r.read()
        except urllib.error.HTTPError as e:
            if e.code != 429 or attempt == 5:
                raise
            wait = 10 * (attempt + 1)
            print(f"  rate-limited, waiting {wait}s")
            time.sleep(wait)
    raise RuntimeError("unreachable")


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    q = urllib.parse.urlencode(dict(
        action="query", titles="|".join(v[0] for v in PICK.values()), prop="imageinfo",
        iiprop="url|extmetadata", iiurlwidth="1000",
        iiextmetadatafilter="LicenseShortName|LicenseUrl|Artist", format="json", formatversion="2"))
    info = {p["title"]: p["imageinfo"][0] for p in json.loads(get(f"{API}?{q}"))["query"]["pages"]}

    credits = {}
    for sid, (title, (l, t, r, b)) in PICK.items():
        ii = info[title]
        m = ii.get("extmetadata", {})
        text = lambda k: re.sub(r"\s+", " ", re.sub(r"<[^>]+>", "", m.get(k, {}).get("value", ""))).strip()
        credits[sid] = {
            "file": title.removeprefix("File:"),
            "url": ii["descriptionurl"],
            "license": text("LicenseShortName"),
            "licenseUrl": text("LicenseUrl") or None,
            "artist": text("Artist")[:80],
        }
        out = OUT_DIR / f"{sid}.jpg"
        if not out.exists():
            time.sleep(2)  # be polite to Wikimedia
            im = Image.open(io.BytesIO(get(ii["thumburl"]))).convert("RGB")
            w, h = im.size
            crop = im.crop((int(l * w), int(t * h), int(r * w), int(b * h)))
            side = min(crop.size)
            crop.crop((0, 0, side, side)).resize((SIZE, SIZE), Image.LANCZOS).save(
                out, quality=85, optimize=True)
        print(f"{sid:12} {credits[sid]['license']:16} {credits[sid]['artist']}")

    (OUT_DIR / "credits.json").write_text(json.dumps(credits, ensure_ascii=False, indent=2),
                                          encoding="utf-8")


if __name__ == "__main__":
    main()
