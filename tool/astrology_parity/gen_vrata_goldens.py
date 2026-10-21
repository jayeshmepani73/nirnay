"""Goldens for astrology/panchanga/vrata/*, one gzip file per module."""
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
from astrology.panchanga.vrata.ekadashi_parana_calculator import EkadashiParanaCalculator  # noqa: E402

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "test",
                   "fixtures", "astrology", "vrata")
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


# ---- ekadashi_parana_calculator.py -------------------------------------------
MONTHS = [None, None, "Ashadha", "Āṣāḍha", "Bhādrapada", "Bhadarva", "Kartik", " Kārtika (Gujarati) ",
          "Ashwin", "Magha", ""]
PAKSHAS = [None, None, "Shukla", "Krishna"]


def day_birth(d, tz, lat, lon_):
    return {"year": d.year, "month": d.month, "day": d.day, "hour": 12, "minute": 0, "second": 0,
            "latitude": lat, "longitude": lon_, "timezone": tz, "elevation": 0.0}


obs = []
parana = []
for i in range(90):
    jmc.set_sid_mode(jmc.SIDM_TRUE_CITRA)
    te = TransitEngine(jmc)
    ss = SunService()
    calc = EkadashiParanaCalculator(te, ss)
    it = IntervalTracker(te, ss)
    tz = rng.choice(ZONES)
    lat, lon_ = rng.uniform(-55, 60), rng.uniform(-180, 180)
    jd0 = rng.uniform(2305448.0, 2670000.0)
    target = rng.choice([120.0, 300.0, 132.0, 312.0, rng.uniform(0, 360)])
    cross = te.find_angle_crossing(jd0, target, 1, te.get_moon_sun_angle)
    base = ss._jd_to_datetime(cross + rng.choice([-1, 0, 0, 1]) * 1.0, tz)
    sr, sset = ss.get_sunrise_sunset(day_birth(base, tz, lat, lon_))
    srjd, ssjd = ss.to_julian_day(sr), ss.to_julian_day(sset)
    nxt = ss._jd_to_datetime(srjd + 1.0, tz)
    nsr, _ = ss.get_sunrise_sunset(day_birth(nxt, tz, lat, lon_))
    nsrjd = ss.to_julian_day(nsr)
    prv = ss._jd_to_datetime(srjd - 1.0, tz)
    psr, _ = ss.get_sunrise_sunset(day_birth(prv, tz, lat, lon_))
    psrjd = rng.choice([ss.to_julian_day(psr), None])
    ti = it.get_tithi_interval_at_jd(srjd)
    tn, ts, tend = ti["index"], ti["start_jd"], ti["end_jd"]
    mo, pk = rng.choice(MONTHS), rng.choice(PAKSHAS)
    obs.append([enc([tn, ts, tend, srjd, ssjd, nsrjd, tz, lat, lon_, psrjd, mo, pk]),
                err(lambda: calc.build_ekadashi_observance(tn, ts, tend, srjd, ssjd, nsrjd, tz, lat, lon_,
                                                           psrjd, mo, pk))])
    for _ in range(6):
        a = rng.uniform(srjd - 1.0, srjd + 0.5)
        b = a + rng.choice([0.0, -0.1, rng.uniform(0.01, 1.3)])
        sun = srjd + rng.choice([0.0, rng.uniform(-0.5, 0.5)])
        pss = rng.choice([None, sun + rng.uniform(-0.1, 0.7)])
        st = rng.choice([True, False])
        mo, pk = rng.choice(MONTHS), rng.choice(PAKSHAS)
        parana.append([enc([a, b, sun, tz, st, mo, pk, pss]),
                       err(lambda: calc.build_parana_payload(a, b, sun, tz, st, mo, pk, pss))])
sub = []
calc = EkadashiParanaCalculator(TransitEngine(jmc), SunService())
for _ in range(300):
    a = rng.uniform(2305448.0, 2670000.0)
    b = a + rng.choice([0.0, -0.2, rng.uniform(0.01, 2.0)])
    ws = []
    for _ in range(rng.randint(0, 4)):
        x = a + rng.uniform(-0.5, 2.5)
        ws.append({"start_jd": x, "end_jd": x + rng.uniform(-0.1, 0.8)})
    tz = rng.choice(ZONES)
    sub.append([enc([a, b, ws, tz]), err(lambda: calc._subtract_restricted_windows(a, b, ws, tz))])
write("ekadashi_parana_calculator", {
    "ep_consts": enc(EkadashiParanaCalculator.NIRNAY_PARANA_RESTRICTED_NAKSHATRA_PADAS),
    "ep_observance": obs, "ep_parana": parana, "ep_subtract": sub})
