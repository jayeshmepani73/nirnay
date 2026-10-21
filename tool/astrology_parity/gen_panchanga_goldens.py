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
from astrology.panchanga import panchanga as P  # noqa: E402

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




def birth():
    b = {"year": rng.randint(1600, 2600), "month": rng.randint(1, 12), "day": rng.randint(1, 28),
         "hour": rng.randint(0, 23), "minute": rng.randint(0, 59), "second": rng.randint(0, 59),
         "timezone": rng.choice(ZONES), "latitude": rng.uniform(-60, 60),
         "longitude": rng.uniform(-180, 180)}
    if rng.random() < 0.05:
        b["latitude"] = rng.choice([69.5, -69.5, 78.2])
    return b


EDGE = [0.0, -0.0, 1e-300, -1e-300, 6.0, 12.0, 13.3333333333, 30.0, 90.0, 269.99999999999994,
        270.0, 359.99999999999994, 360.0, 400.0, -30.0, 720.5]


def lon():
    return rng.choice(EDGE) if rng.random() < 0.25 else rng.uniform(0, 360)


# ---- panchanga.py -----------------------------------------------------------
elem = []
for _ in range(3000):
    s_, m_ = lon(), lon()
    pk = rng.choice(["Shukla", "Krishna", None, 0])
    elem.append([enc(s_), enc(m_), pk,
                 err(lambda: P.get_nakshatra_info(m_)), err(lambda: P.get_karana(s_, m_)),
                 err(lambda: P.calculate_tithi(s_, m_)), err(lambda: P.calculate_yoga(s_, m_)),
                 err(lambda: P.get_ayana(s_)), err(lambda: P.get_ritu(s_)),
                 err(lambda: P.get_hindu_month(s_, m_, pk)), err(lambda: P.is_vishti_karana(s_, m_)),
                 err(lambda: P.calculate_kunda_lagna(s_))])
day = []
PL = ["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Rahu", "Ketu"]
for _ in range(120):
    b = birth()
    s_, m_ = lon(), lon()
    tp = {p: lon() for p in rng.sample(PL, rng.randint(0, 9))}
    asc = lon()
    asg = rng.randint(-2, 13)
    day.append([enc(b), enc(s_), enc(m_), enc(tp), enc(asc), asg,
                err(lambda: P.calculate_vara(b)),
                err(lambda: P.PanchangaEngine.calculate_vara(b, SunService())),
                err(lambda: P.get_panchanga(s_, m_, b)),
                err(lambda: P.check_21_mahadoshas(tp, asc, asg))])
rahita = [[t, v, n, l, err(lambda: P.calculate_panchaka_rahita(t, v, n, l))]
          for t, v, n, l in ([rng.randint(-5, 35), rng.randint(-1, 8), rng.randint(-1, 28),
                              rng.randint(-1, 13)] for _ in range(400))]
era = []
for _ in range(600):
    y = rng.randint(1, 9999)
    mo = rng.randint(1, 12)
    vs = rng.randint(-200, 4000)
    mi = rng.randint(-2, 14)
    ams = datetime.datetime(y, mo, rng.randint(1, 28), rng.randint(0, 23))
    era.append([y, mo, vs, mi, enc(ams),
                err(lambda: P.get_samvat(y, mo)), err(lambda: P.get_samvatsara(vs)),
                err(lambda: P.get_samvatsara_south(vs)), err(lambda: P.get_samvatsara_north(vs)),
                err(lambda: P.get_samvatsara_gujarati(vs)), err(lambda: P.get_kali_samvat(vs)),
                err(lambda: P.get_gujarati_samvat(vs, mi)),
                err(lambda: P.resolve_chaitradi_vikram_samvat(ams, mi)),
                err(lambda: P.resolve_era_years_from_amanta_context(ams, mi))])
cals = [None, {}]
for _ in range(300):
    c = {}
    for k in ["Vikram_Samvat", "Saka_Samvat", "Kali_Samvat", "Gujarati_Samvat", "Amanta_Index"]:
        r = rng.random()
        if r < 0.55:
            c[k] = rng.randint(-10, 2100)
        elif r < 0.65:
            c[k] = rng.uniform(-10, 2100)
        elif r < 0.75:
            c[k] = rng.choice(["2082", " 7 ", "1_000", "x", "", "2.5"])
        elif r < 0.82:
            c[k] = None
        elif r < 0.86:
            c[k] = rng.choice([True, False, 0])
    cals.append(c)
eracal = [[enc(c), err(lambda: P.era_years_from_hindu_calendar(c))] for c in cals]
DATES = ["2026-04-21", "2026-04-20", "2026-4-1", "20260421", "2026-04", "x-1-2", 2026,
         "2026-04-21T10:00", "1973-12-31", "0001-01-01", " 2026-04-21", "2026-04-2x"]
MODELS = [None, "", "  ", "classical", " SS ", "Default", "makaranda", "GRAHALAGHAVA",
          "modern_ephemeris", "other", "classical_ss"]
brih = []
for _ in range(500):
    d = rng.choice(DATES + [None] * 3 + ["dt"] * 4)
    if d == "dt":
        d = datetime.datetime(rng.randint(1, 9999), rng.randint(1, 12), rng.randint(1, 28))
    md = rng.choice(MODELS)
    vs = rng.randint(-200, 4000)
    sk = rng.choice([vs - 135, None, "x"])
    gs = rng.randint(-200, 4000)
    brih.append([enc(d), md, vs, sk, gs,
                 err(lambda: P.get_samvatsara_brihaspati(d, md)) if d is not None else None,
                 err(lambda: P.build_samvatsara_calendar_fields(vs, sk, gs, date=d, model=md))])
consts = [P.MODEL_CLASSICAL_SS, P.MODEL_GRAHALAGHAVA, P.MODEL_MAKARANDA, P.MODEL_MODERN_EPHEMERIS,
          P.DEFAULT_BRIHASPATI_MODEL, P.STATUS_CANONICAL, P.STATUS_EXPERIMENTAL,
          P.STATUS_ASTRONOMICAL_COMPARATOR, P.FAMILY_TRADITIONAL_BARHASPATYA,
          P.FAMILY_TRADITIONAL_MEAN_JUPITER, P.FAMILY_MODERN_EPHEMERIS]
write("panchanga", {"pa_consts": consts, "pa_elem": elem, "pa_day": day, "pa_rahita": rahita,
                    "pa_era": era, "pa_eracal": eracal, "pa_brih": brih})
