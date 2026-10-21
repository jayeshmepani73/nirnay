"""Goldens for astrology/panchanga/doshas/*, one gzip file per module."""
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
from astronomy import jme_compat as jmc  # noqa: E402
from astronomy.interval_tracker import IntervalTracker  # noqa: E402
from astronomy.transit import TransitEngine  # noqa: E402
from astrology.panchanga.doshas.panchak_calculator import PanchakCalculator  # noqa: E402

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "test",
                   "fixtures", "astrology", "doshas")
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


# ---- panchak_calculator.py --------------------------------------------------
rows = []
for _ in range(150):
    jmc.set_sid_mode(jmc.SIDM_TRUE_CITRA)
    pc = PanchakCalculator(IntervalTracker(TransitEngine(jmc), SunService()))
    a = rng.uniform(2305448.0, 2670000.0)
    b = a + rng.choice([0.0, -0.5, 1.0, 3.0, 10.0, 30.0, 60.0])
    tz = rng.choice(ZONES)
    rows.append([enc(a), enc(b), tz, err(lambda: pc.calculate_panchak(a, b, tz))])
write("panchak_calculator", {"panchak_consts": enc(PanchakCalculator.WEEKDAY_TYPES),
                             "panchak": rows})
