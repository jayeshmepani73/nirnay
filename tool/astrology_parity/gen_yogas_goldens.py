"""Goldens for astrology/panchanga/yogas/*, one gzip file per module."""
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
from astrology.panchanga.yogas.special_yoga_calculator import SpecialYogaCalculator  # noqa: E402

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "test",
                   "fixtures", "astrology", "yogas")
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


# ---- special_yoga_calculator.py ----------------------------------------------
S = SpecialYogaCalculator
consts = enc([S.SARVARTHA_SIDDHI_RULES, S.AMRIT_SIDDHI_RULES, S.DWI_PUSHKARA_NAKSHATRAS,
              S.TRI_PUSHKARA_NAKSHATRAS, S.PUSHKARA_TITHIS, S.PUSHKARA_WEEKDAYS, S.RAVI_YOGA_DISTANCES,
              S.AADAL_COUNTS, S.VIDAAL_COUNTS, S.JWALAMUKHI_RULES, S.ABHIJIT_ORDER, S.ANANDADI_YOGA_NAMES,
              S.ANANDADI_YOGA_EFFECTS, S.ANANDADI_WEEKDAY_START_28_INDEX, S.AMRITADI_YOGA_TABLE])
MONTHS = [{}, {"Month_Amanta": "Bhadrapada"}, {"Month_Purnimanta_En": "Bhadrapada"},
          {"Month_Amanta_En": "", "Month_Amanta": "Bhadrapada"}, {"Month_Amanta_En": "Ashvina"},
          {"Month_Amanta_En": None, "Month_Purnimanta": "Ashvina", "Month_Purnimanta_En": 0}]
rows = []
for i in range(120):
    jmc.set_sid_mode(jmc.SIDM_TRUE_CITRA)
    te = TransitEngine(jmc)
    ss = SunService()
    calc = SpecialYogaCalculator(ss, IntervalTracker(te, ss))
    tz = rng.choice(ZONES)
    jd0 = rng.uniform(2305448.0, 2670000.0)
    mode = i % 4
    if mode == 1:
        jd0 = te.find_angle_crossing(jd0, rng.choice([0.0, 213.33333333333334]), 1, te.get_moon_longitude) - rng.uniform(0, 0.8)
    elif mode == 2:
        jd0 = te.find_angle_crossing(jd0, 160.5, 1, te.get_sun_longitude) + rng.uniform(0, 12)
        jd0 = te.find_angle_crossing(jd0, rng.choice([144.0, 168.0, 156.0]), 1, te.get_moon_sun_angle) - rng.uniform(0, 0.5)
    a = jd0
    b = a + rng.choice([1.0, 1.0, 0.5, 2.5, 0.0, -0.3])
    wd = rng.choice([2, 2, 0, 4, 6, rng.randint(-1, 7)])
    tn = rng.choice([rng.randint(1, 30), rng.randint(-1, 31)])
    cj = rng.choice([None, a + rng.uniform(-0.2, 1.2)])
    lagna = []
    x = a - rng.uniform(0, 0.2)
    for _ in range(rng.randint(0, 14)):
        y = x + rng.uniform(0.02, 0.2)
        lagna.append({"sign_index": rng.choice([0, 7, rng.randint(0, 11)]), "start_jd": x, "end_jd": y})
        x = y
    hm = rng.choice(MONTHS)
    y_, m_, d_ = rng.randint(1, 9999), rng.randint(1, 12), rng.randint(1, 28)
    date = datetime.date(y_, m_, d_)
    rows.append([enc([a, b, wd, tn, tz, cj, lagna, hm, [y_, m_, d_]]),
                 err(lambda: calc.calculate_maitreya_yoga(a, b, wd, lagna, tz)),
                 err(lambda: calc.calculate_gajachchhaya_yoga(a, b, hm, tz)),
                 err(lambda: calc.calculate_special_yogas(date, a, b, tn, wd, tz)),
                 err(lambda: calc.calculate_anandadi_yoga(a, b, wd, tz, cj)),
                 err(lambda: calc.calculate_amritadi_yoga(a, b, wd, tz, cj))])
# Amavasya new moons with the Sun in Hasta (sidereal 160 to 173.33), which
# give the amavasya_hasta_hasta Gajachchhaya window. The two Trayodashi
# variants need Moon in Magha while the Sun is in Hasta, which a Krishna
# Trayodashi (Moon 336-348 degrees ahead) cannot reach.
gaja = []
jmc.set_sid_mode(jmc.SIDM_TRUE_CITRA)
te = TransitEngine(jmc)
jd = 2305448.0 + rng.uniform(0, 30)
while len(gaja) < 12 and jd < 2670000.0:
    nm = te.find_angle_crossing(jd, 0.0, 1, te.get_moon_sun_angle)
    jd = nm + 20.0
    sun = te.get_sun_longitude(nm)
    if not 160.0 <= sun < 160.0 + 40.0 / 3.0:
        jd += rng.uniform(0, 400) * 29.5
        continue
    ss = SunService()
    calc = SpecialYogaCalculator(ss, IntervalTracker(te, ss))
    tz = rng.choice(ZONES)
    a = nm - rng.uniform(0.05, 1.0)
    b = nm + rng.uniform(0.05, 1.0)
    hm = rng.choice(MONTHS)
    gaja.append([enc([a, b, tz, hm]), err(lambda: calc.calculate_gajachchhaya_yoga(a, b, hm, tz))])
    jd += rng.uniform(0, 600) * 29.5
write("special_yoga_calculator", {"sy_consts": consts, "sy_rows": rows, "sy_gaja": gaja})
