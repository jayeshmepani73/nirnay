"""Goldens for astrology/panchanga/residences/*, one gzip file per module."""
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
from astrology.panchanga.residences.shoola_calculator import ShoolaCalculator  # noqa: E402

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "test",
                   "fixtures", "astrology", "residences")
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


# ---- shoola_calculator.py ---------------------------------------------------
sc = ShoolaCalculator(SunService())
consts = enc([sc.NAKSHATRA_SHOOL_DIRECTIONS, sc.YATRA_DIRECTION_RULES,
              sc.YATRA_AUSPICIOUS_NAKSHATRAS, sc.YATRA_AUSPICIOUS_TITHIS])
disha = [[w, err(lambda: sc.calculate_disha_shool(w))] for w in range(-3, 11)]
yatra = []
for t in range(-31, 63):
    for w in range(-1, 8):
        yatra.append([t, w, n := rng.randint(-60, 60), lg := rng.randint(-30, 30),
                      err(lambda: sc.calculate_yatra_screening(t, w, n, lg))])
nak = []
for _ in range(400):
    tz = rng.choice(ZONES)
    ivs = []
    for _ in range(rng.randint(0, 5)):
        a = rng.uniform(2305448.0, 2670000.0)
        idx = rng.randint(-2, 28)
        ivs.append({"index": float(idx) + rng.choice([0.0, 0.4, 0.9]) if rng.random() < 0.3 else idx,
                    "name": "N%d" % idx, "start_jd": a,
                    "end_jd": a + rng.uniform(0.5, 1.2) if rng.random() < 0.8 else int(a) + 1})
    nak.append([enc(ivs), tz, err(lambda: sc.calculate_nakshatra_shool(ivs, tz))])
write("shoola_calculator", {"shoola_consts": consts, "shoola_disha": disha,
                            "shoola_yatra": yatra, "shoola_nakshatra": nak})
