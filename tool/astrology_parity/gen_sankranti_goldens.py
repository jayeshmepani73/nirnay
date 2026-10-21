"""Goldens for astrology/panchanga/*.py modules, one gzip file per module."""
from __future__ import annotations

import datetime
import gzip
import json
import os
import random
import sys

ASTRO = os.environ.get("ASTROLOGY_DIR", "../astrology")
sys.path.insert(0, os.path.abspath(ASTRO))
os.chdir(os.path.abspath(ASTRO))

from astronomy.sun_service import SunService  # noqa: E402
from astrology.panchanga import sankranti as SK  # noqa: E402

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "test",
                   "fixtures", "astrology", "panchanga")
rng = random.Random(20261021)
ZONES = ["Asia/Kolkata", "UTC", "America/New_York", "Europe/London", "Australia/Lord_Howe",
         "Asia/Kathmandu", "Pacific/Chatham", "America/St_Johns", "Europe/Moscow", "Pacific/Kiritimati"]


def enc(v):
    if isinstance(v, bool) or v is None or isinstance(v, (int, str)):
        return v
    if isinstance(v, float):
        return {"f": repr(v)}
    if isinstance(v, (list, tuple)):
        return [enc(x) for x in v]
    if isinstance(v, dict):
        return {"map": [[enc(k), enc(x)] for k, x in v.items()]}
    if isinstance(v, datetime.datetime):
        off = v.utcoffset()
        return {"dt": [v.year, v.month, v.day, v.hour, v.minute, v.second, v.microsecond,
                       None if off is None else off // datetime.timedelta(microseconds=1),
                       None if v.tzinfo is None else v.tzname()]}
    raise TypeError(type(v))


def err(fn):
    try:
        return enc(fn())
    except (Exception, SystemExit) as e:  # noqa: BLE001
        return {"error": type(e).__name__, "message": str(e)}


def write(name, cases):
    with gzip.GzipFile(os.path.join(DIR, name + ".json.gz"), "wb", mtime=0) as f:
        f.write(json.dumps({"cases": cases}, ensure_ascii=False).encode())




# ---- sankranti.py --------------------------------------------------------------
cat = [[t, SK.get_tithi_category(t)] for t in range(-6, 36)]
rows = []
for i in range(120):
    y = rng.choice([rng.randint(1551, 2649), rng.randint(1551, 2649), rng.randint(1849, 2150),
                    1550, 2650, 1, 9999]) if rng.random() < 0.15 else rng.randint(1551, 2649)
    tz = rng.choice(ZONES)
    la = rng.choice([69.5, -78.2]) if rng.random() < 0.08 else rng.uniform(-60, 60)
    lo = rng.uniform(-180, 180)
    rows.append([enc([y, tz, la, lo]), err(lambda: SK.find_makar_sankranti_ingress(y, tz, la, lo)),
                 err(lambda: SK.calculate_sankranti_phala(y, tz, la, lo))])
write("sankranti", {"sk_category": cat, "sk_rows": rows})
