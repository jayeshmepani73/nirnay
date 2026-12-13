"""Golden fixtures for astrology/strengths/avasthas.py (kernel-backed: the
astrology checkout must have data/de440.bsp, its default kernel).

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_layer7_goldens.py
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
from astrology.constants import JME_PLANET_IDS  # noqa: E402
from astrology.strengths import avasthas as av  # noqa: E402
from astronomy import jme_compat as jme  # noqa: E402
from astronomy import sun_times  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "layer7_goldens.json.gz")
rng = random.Random(20261023)
PLANETS = ["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Rahu", "Ketu"]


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


def real_planets(jd):
    flags = jme.FLG_JME | jme.FLG_SIDEREAL | jme.FLG_SPEED
    out = {}
    for p in PLANETS[:7]:
        out[p] = jme.calc_ut(jd, JME_PLANET_IDS[p], flags)[0][0]
    out["Rahu"] = jme.calc_ut(jd, jme.MEAN_NODE, flags)[0][0]
    out["Ketu"] = (out["Rahu"] + 180.0) % 360.0
    return out


def rand_planets():
    pl = {p: rng.uniform(0, 360) for p in PLANETS}
    if rng.random() < 0.4:  # force conjunctions
        a, b = rng.sample(PLANETS, 2)
        pl[b] = (pl[a] + rng.uniform(-3, 3)) % 360.0
    if rng.random() < 0.3:
        a = rng.choice(PLANETS[1:7])
        pl[a] = (pl["Sun"] + rng.uniform(-12, 12)) % 360.0
    return pl


edge = [0.0, 30.0, 29.999999999999996, 6.0, 12.0, 359.99999999999994, 180.0, 720.5, -30.0,
        -0.5, -1e-300, 1e18]
angles = edge + [rng.uniform(-400, 760) for _ in range(250)]

singles = []
for a in angles:
    pl = rand_planets()
    for p in PLANETS + ["Pluto"]:
        singles.append({
            "p": p, "lon": enc(a), "planets": enc(pl),
            "baaladi": err(lambda: av.get_baaladi_avastha(p, a)),
            "jagradadi": err(lambda: av.get_jagradadi_avastha(p, a, pl)),
            "deeptadi": err(lambda: av.get_deeptadi_avastha(p, a, pl)),
        })

lajj = []
for k in range(160):
    pl = real_planets(rng.uniform(2415020.5, 2488069.5)) if k % 4 == 0 else rand_planets()
    asc = rng.uniform(0, 360)
    if k % 7 == 3:
        del pl["Saturn"]
    lajj.append({"planets": enc(pl), "asc": enc(asc),
                 "out": {p: err(lambda: av.get_lajjitadi_avasthas(p, pl[p], pl, asc)) for p in pl}})

base = [dict(config.BIRTH), dict(config.BIRTH, hour=5, minute=10, second=0),
        dict(config.BIRTH, hour=12, minute=0, second=0),
        {"year": 1995, "month": 8, "day": 2, "hour": 21, "minute": 15, "second": 0,
         "timezone": "Asia/Kolkata", "latitude": 28.6139, "longitude": 77.2090},
        {"year": 2026, "month": 3, "day": 8, "hour": 2, "minute": 30, "second": 0,
         "timezone": "America/New_York", "latitude": 40.7128, "longitude": -74.006},
        {"year": 2026, "month": 12, "day": 31, "hour": 23, "minute": 59, "second": 59,
         "timezone": "Asia/Tokyo", "latitude": 35.68, "longitude": 139.69},
        {"year": 2026, "month": 6, "day": 21, "hour": 12, "minute": 0, "second": 0,
         "timezone": "UTC", "latitude": 78.2, "longitude": 15.6}]
for _ in range(25):
    base.append({"year": rng.randint(1700, 2300), "month": rng.randint(1, 12), "day": rng.randint(1, 28),
                 "hour": rng.randint(0, 23), "minute": rng.randint(0, 59), "second": rng.randint(0, 59),
                 "timezone": rng.choice(["Asia/Kolkata", "UTC", "Europe/London", "Australia/Sydney"]),
                 "latitude": rng.uniform(-60, 60), "longitude": rng.uniform(-180, 180)})

say = []
for k, b0 in enumerate(base * 2):
    b = dict(b0)
    jd = rng.uniform(2415020.5, 2488069.5)
    b["planets"] = real_planets(jd) if k % 2 else rand_planets()
    b["ascendant"] = rng.uniform(0, 360)
    d = sun_times.get_birth_datetime(b)
    if k % 9 == 4:
        d = d + datetime.timedelta(hours=rng.uniform(-30, 30))
    if k % 13 == 6:
        d = d.replace(tzinfo=None)
    if k % 17 == 8:
        b["planets"]["Moon"] = 0.0
    b["date"] = d
    ankas = [1, 0, 7, 2.5, -3]
    say.append({
        "birth": enc(b),
        "one": {p: [err(lambda: av.get_sayanaadi_avastha(p, b["planets"][p], b, n)) for n in ankas]
                for p in b["planets"]},
        "all": err(lambda: av.calculate_all_avasthas(b)),
    })

samaya = []
for _ in range(300):
    s, h = rng.randint(-2, 12), rng.randint(0, 13)
    dy = rng.choice([rng.randint(0, 20), rng.uniform(0, 20), 7, 6.0, 19, 16.5])
    samaya.append({"s": s, "h": h, "dy": enc(dy),
                   "out": err(lambda: av.calculate_graha_samaya("Sun", 0.0, s, h, dy))})

with gzip.open(OUT, "wt") as fh:
    json.dump({"singles": singles, "lajjitadi": lajj, "sayanaadi": say, "samaya": samaya}, fh)
print(OUT, os.path.getsize(OUT))
