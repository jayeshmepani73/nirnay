"""Golden fixtures for astronomy/sun_times.py, horoscope/points.py and
constants.calculate_varnada_dasha (needs the ephemeris kernel).

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_layer3_goldens.py
"""

from __future__ import annotations

import datetime
import json
import os
import random
import sys

ASTRO = os.environ.get("ASTROLOGY_DIR", "../astrology")
sys.path.insert(0, os.path.abspath(ASTRO))
os.chdir(os.path.abspath(ASTRO))

import config  # noqa: E402
from astrology import constants  # noqa: E402
from astrology.horoscope import points  # noqa: E402
from astronomy import ephemeris, sun_times  # noqa: E402
from astronomy import jme_compat as jme  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "layer3_goldens.json")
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
    except jme.EphemerisError as e:
        return {"error": type(e).__name__, "message": str(e)}
    except (Exception, SystemExit) as e:  # noqa: BLE001
        return {"error": type(e).__name__}


def lon():
    r = rng.random()
    if r < 0.1:
        return float(rng.randint(0, 11) * 30)
    if r < 0.15:
        return rng.randint(0, 11) * 30 + 29.999999999999996
    if r < 0.2:
        return rng.choice([0.0, 359.99999999999994, 13.333333333333334, 276.666666667,
                           280.888888889, 276.66666666699996, 280.88888888900004])
    return rng.uniform(0, 360)


ZONES = ["Asia/Kolkata", "America/New_York", "Europe/London", "Australia/Sydney",
         "America/Los_Angeles", "Asia/Tokyo", "UTC", "America/Sao_Paulo", "Asia/Kathmandu"]

births = [dict(config.BIRTH)]
births.append(dict(config.BIRTH, hour=5, minute=10, second=0))      # before sunrise
births.append(dict(config.BIRTH, hour=12, minute=0, second=0))      # day
births.append(dict(config.BIRTH, time_system="LMT", utc_offset_seconds=19773))
births.append(dict(config.BIRTH, utc_offset_seconds=19773.6))
births.append(dict(config.BIRTH, elevation=1500))
b = dict(config.BIRTH)
b.pop("altitude")
births.append(b)
births.append({"year": 1992, "month": 3, "day": 14, "hour": 6, "minute": 30, "second": 0,
               "timezone": "Asia/Kolkata", "latitude": 23.2472446, "longitude": 69.668339})
births.append({"year": 1995, "month": 8, "day": 2, "hour": 21, "minute": 15, "second": 0,
               "timezone": "Asia/Kolkata", "latitude": 28.6139, "longitude": 77.2090})
births.append({"year": 2026, "month": 3, "day": 8, "hour": 2, "minute": 30, "second": 0,
               "timezone": "America/New_York", "latitude": 40.7128, "longitude": -74.006})
births.append({"year": 2026, "month": 11, "day": 1, "hour": 1, "minute": 30, "second": 0,
               "timezone": "America/New_York", "latitude": 40.7128, "longitude": -74.006})
births.append({"year": 2026, "month": 6, "day": 21, "hour": 12, "minute": 0, "second": 0,
               "timezone": "UTC", "latitude": 78.2, "longitude": 15.6})       # polar day
births.append({"year": 2026, "month": 12, "day": 21, "hour": 12, "minute": 0, "second": 0,
               "timezone": "UTC", "latitude": 78.2, "longitude": 15.6})       # polar night
births.append({"year": 2026, "month": 12, "day": 31, "hour": 23, "minute": 59, "second": 59,
               "timezone": "Asia/Tokyo", "latitude": 35.68, "longitude": 139.69})
births.append({"year": 1600, "month": 1, "day": 1, "hour": 3, "minute": 0, "second": 0,
               "timezone": "Asia/Kolkata", "latitude": 23.25, "longitude": 69.666667})
births.append({"year": 1550, "month": 1, "day": 1, "hour": 3, "minute": 0, "second": 0,
               "timezone": "Asia/Kolkata", "latitude": 23.25, "longitude": 69.666667})
for _ in range(70):
    births.append({"year": rng.randint(1800, 2120), "month": rng.randint(1, 12),
                   "day": rng.randint(1, 28), "hour": rng.randint(0, 23),
                   "minute": rng.randint(0, 59), "second": rng.randint(0, 59),
                   "timezone": rng.choice(ZONES), "latitude": rng.uniform(-66, 66),
                   "longitude": rng.uniform(-180, 180),
                   **({"altitude": rng.uniform(0, 3000)} if rng.random() < 0.3 else {})})

rows = []
for b in births:
    planets = err(lambda: ephemeris.get_planets(b))
    p = ephemeris.get_planets(b) if "error" not in planets else None
    asc_r = err(lambda: ephemeris.get_ascendant(b))
    asc = ephemeris.get_ascendant(b) if p and "error" not in asc_r else lon()
    sun = p["Sun"] if p else lon()
    moon = p["Moon"] if p else lon()
    pp = lon()
    gul = lon()
    row = {"birth": enc(b), "asc": enc(asc), "sun": enc(sun), "moon": enc(moon), "pp": enc(pp),
           "gul": enc(gul), "planets": planets}
    row["sunrise_sunset"] = err(lambda: sun_times.get_sunrise_sunset(b))
    row["birth_dt"] = err(lambda: sun_times.get_birth_datetime(b))
    row["is_day"] = err(lambda: sun_times.is_day_birth(b))
    row["interval"] = err(lambda: sun_times.get_interval_and_start(b))
    row["ishta"] = err(lambda: points.get_ishta_ghati(b))
    row["hora"] = err(lambda: points.hora_lagna(b, sun))
    row["ghati"] = err(lambda: points.ghati_lagna(b, sun))
    row["vighati"] = err(lambda: points.vighati_lagna(b, sun))
    row["bhava"] = err(lambda: points.bhava_lagna(b, sun))
    row["sree"] = err(lambda: points.sree_lagna(b, moon, asc))
    row["prana_natal"] = err(lambda: points.compute_pranapada(b))
    row["prana_sunrise"] = err(lambda: points.compute_pranapada(b, "sunrise"))
    row["upagrahas"] = err(lambda: points.compute_all_upagrahas(sun, b))
    row["special_raw"] = err(lambda: points.get_all_special_lagnas_raw(b, sun, moon, asc, pp))
    row["special"] = err(lambda: points.get_all_special_lagnas(b, sun, moon, asc, pp))
    if p:
        bd = dict(b, planets=p, ascendant=asc, date=sun_times.get_birth_datetime(b).replace(tzinfo=None))
        row["varnada_dasha"] = err(lambda: constants.calculate_varnada_dasha(bd))
        bd2 = dict(bd, date=sun_times.get_birth_datetime(b))
        row["varnada_dasha_aware"] = err(lambda: constants.calculate_varnada_dasha(bd2))
    rows.append(row)

pure = []
for _ in range(600):
    a, m, r, h = lon(), lon(), lon(), lon()
    pl = {n: lon() for n in ["Sun", "Moon", "Mars", "Jupiter", "Venus", "Rahu", "Saturn"]
          if rng.random() > 0.1}
    name = rng.choice(["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn",
                       "Rahu", "Ketu", "Uranus"])
    si = rng.choice([None, None, rng.randint(-2, 13)])
    pure.append({"a": enc(a), "m": enc(m), "r": enc(r), "h": enc(h), "pl": enc(pl), "name": name,
                 "si": si,
                 "indu": err(lambda: points.indu_lagna(a, m)),
                 "varnada": err(lambda: points.varnada_lagna(a, h)),
                 "sree": err(lambda: points.sree_lagna({}, m, a)),
                 "bindu": err(lambda: points.calculate_bhrigu_bindu(m, r)),
                 "bindu_info": err(lambda: points.get_bhrigu_bindu_info(r, a)),
                 "sphutas": err(lambda: points.calculate_sphutas(pl, a, h)),
                 "fsphutas": err(lambda: points.get_formatted_sphutas(pl, a, h)),
                 "mrityu": err(lambda: points.check_mrityu_bhaga(name, a, si)),
                 "pushkara": err(lambda: points.check_pushkara_status(a)),
                 "nak28": err(lambda: points.get_28_nakshatra(a)),
                 "yantra": err(lambda: points.generate_navagraha_yantra(name))})
# exact table hits for Mrityu Bhaga and Pushkara Bhaga
for s, tab in constants.MRITYU_BHAGA_TABLE.items():
    for name, deg in tab.items():
        for e in (-1.0, -0.9999999999999, 0.0, 0.5, 0.9999999999999, 1.0):
            x = s * 30 + deg + e
            pure.append({"a": enc(float(x)), "name": name, "si": None,
                         "mrityu": err(lambda: points.check_mrityu_bhaga(name, float(x))),
                         "pushkara": err(lambda: points.check_pushkara_status(float(x)))})
# varnada lagna over every sign pair, including out-of-range sign values
vl = []
for a in [s * 30.0 + 1 for s in range(-2, 15)]:
    for h in [s * 30.0 + 2 for s in range(-2, 15)]:
        vl.append([enc(a), enc(h), err(lambda: points.varnada_lagna(a, h))])

G = {"rows": rows, "pure": pure, "varnada_pairs": vl}
with open(OUT, "w") as fh:
    json.dump({"cases": G}, fh, separators=(",", ":"))
print(OUT, os.path.getsize(OUT))
