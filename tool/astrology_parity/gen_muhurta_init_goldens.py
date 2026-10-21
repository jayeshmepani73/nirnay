"""Goldens for astrology/panchanga/muhurta/__init__.py (legacy wrappers)."""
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

from astrology.panchanga import muhurta as m  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "test",
                   "fixtures", "astrology", "muhurta", "muhurta_init.json.gz")
rng = random.Random(20261021)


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
        return {"error": type(e).__name__}


cases = []
for b in range(-3, 30):
    for t in range(-3, 30):
        cases.append(["tarabala", b, t, err(lambda: m.calculate_tarabala(b, t))])
for b in range(-2, 14):
    for t in range(-2, 14):
        cases.append(["chandrabala", b, t, err(lambda: m.calculate_chandrabala(b, t))])
for _ in range(300):
    tz = rng.choice([None, datetime.timezone.utc,
                     datetime.timezone(datetime.timedelta(hours=5, minutes=30))])
    sr = datetime.datetime(rng.randint(1, 9998), rng.randint(1, 12), rng.randint(1, 28),
                           rng.randint(4, 7), rng.randint(0, 59), rng.randint(0, 59),
                           rng.randint(0, 999999), tzinfo=tz)
    ss = sr + datetime.timedelta(microseconds=rng.randint(-10**9, 15 * 3600 * 10**6))
    cases.append(["abhijit", enc(sr), enc(ss), err(lambda: m.calculate_abhijit_muhurta(sr, ss))])

with gzip.GzipFile(OUT, "wb", mtime=0) as f:
    f.write(json.dumps({"cases": {"muhurta_init": cases}}, ensure_ascii=False).encode())
