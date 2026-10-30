"""Golden fixtures for the kernel-backed astrology modules ported after the
exporters (chart generation onward), one section per module. The astrology
checkout must have data/de440.bsp, its default kernel.

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_layer10_goldens.py
"""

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

import config  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "layer10_goldens.json.gz")
rng = random.Random(20261031)
PLANETS = ["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Rahu", "Ketu"]


def enc(v):
    if isinstance(v, bool) or v is None or isinstance(v, (int, str)):
        return v
    if isinstance(v, float):
        return {"f": repr(v)}
    if isinstance(v, (list, tuple)):
        return [enc(x) for x in v]
    if isinstance(v, set):
        return {"set": sorted(v)}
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
    except Exception as e:  # noqa: BLE001
        return {"error": type(e).__name__, "message": str(e)}


def births(n):
    base = [dict(config.BIRTH),
            {"year": 1995, "month": 8, "day": 2, "hour": 21, "minute": 15, "second": 0,
             "timezone": "Asia/Kolkata", "latitude": 28.6139, "longitude": 77.2090},
            {"year": 2026, "month": 3, "day": 8, "hour": 2, "minute": 30, "second": 0,
             "timezone": "America/New_York", "latitude": 40.7128, "longitude": -74.006},
            {"year": 2026, "month": 6, "day": 21, "hour": 12, "minute": 0, "second": 0,
             "timezone": "UTC", "latitude": 78.2, "longitude": 15.6}]
    while len(base) < n:
        base.append({"year": rng.randint(1800, 2200), "month": rng.randint(1, 12), "day": rng.randint(1, 28),
                     "hour": rng.randint(0, 23), "minute": rng.randint(0, 59), "second": rng.randint(0, 59),
                     "timezone": rng.choice(["Asia/Kolkata", "UTC", "Europe/London", "Australia/Sydney"]),
                     "latitude": rng.uniform(-60, 60), "longitude": rng.uniform(-180, 180)})
    return base[:n]


OUTD = {}


# --- astrology/chart_generation.py -----------------------------------------
def sec_chart_generation():
    from astrology import chart_generation as cg
    rows = []
    for k, b in enumerate(births(8)):
        divs = rng.sample([1, 2, 3, 4, 7, 9, 10, 12, 16, 20, 24, 27, 30, 40, 45, 60], rng.randint(0, 4))
        if k == 0:
            divs = [9, 1, 60, 10]
        rows.append({"birth": enc(b), "divs": divs, "out": err(lambda: cg.generate_main_equivalent_charts(b, divs))})
    OUTD["chart_generation"] = rows


def lonv():
    r = rng.random()
    if r < 0.12:
        return float(rng.randint(0, 11) * 30)
    return rng.uniform(0, 360)


# --- astrology/satyacharya/engine.py ----------------------------------------
def sec_satyacharya():
    from astrology.satyacharya import engine as se
    from astrology.strengths.shadbala import ShadbalaCalculator
    star = []
    for k, b in enumerate(births(10)):
        pl = {p: lonv() for p in PLANETS}
        asc = lonv()
        jd = rng.uniform(2378496.5, 2524593.5)
        if k == 1:
            pl["Moon"] = rng.uniform(0, 360)
        star.append({"pl": enc(pl), "asc": enc(asc), "jd": enc(jd), "birth": enc(b),
                     "out": err(lambda: se.determine_satyacharya_birth_star(
                         pl, asc, ShadbalaCalculator(pl, asc, jd, b)))})
    pure = []
    for k in range(400):
        pl = {p: lonv() for p in PLANETS if rng.random() > 0.04}
        asc = lonv()
        st = None
        if k % 3:
            st = {p: {"is_retrograde": rng.choice([True, False, 0, 1, "", "y"])} for p in PLANETS
                  if rng.random() < 0.6}
            if k % 7 == 1:
                st = {}
        pure.append({"pl": enc(pl), "asc": enc(asc), "st": enc(st),
                     "ra": err(lambda: se.calculate_rashmi(pl, asc, st)),
                     "lg": err(lambda: se.calculate_satyacharya_longevity(pl, asc, st))})
    OUTD["satyacharya"] = {"star": star, "pure": pure}


SECTIONS = [sec_chart_generation, sec_satyacharya]

if __name__ == "__main__":
    only = set(sys.argv[1:])
    prev = {}
    if only and os.path.exists(OUT):
        with gzip.open(OUT, "rt", encoding="utf-8") as f:
            prev = json.load(f)
    for s in SECTIONS:
        name = s.__name__[4:]
        if only and name not in only:
            continue
        rng.seed("layer10:" + name)
        s()
    merged = {**prev, **OUTD}
    with gzip.open(OUT, "wt", encoding="utf-8") as f:
        json.dump(merged, f, separators=(",", ":"))
    print(OUT, os.path.getsize(OUT))
