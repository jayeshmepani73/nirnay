"""Golden fixtures for astronomy/sun_service.py, astronomy/transit.py and
astronomy/interval_tracker.py (need de440.bsp, astrology's default kernel).

Earlier layer-4 modules:
astrology/astronomy/surya_siddhanta.py, astrology/panchanga/dharma_sindhu.py,
mahadiksha_guidance.py and shraddha/{shannavati_category,
shannavati_tradition_profile, shraddha_kala_calculator}.py and
muhurta_chintamani.py (no kernel) and astronomy/service.py and
astronomy/retro_combust.py (need de440.bsp, astrology's default kernel).

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_layer5_goldens.py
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


OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "layer5_goldens.json.gz")
rng = random.Random(20261022)


def enc(v):
    if isinstance(v, bool) or v is None or isinstance(v, (int, str)):
        return v
    if isinstance(v, float):
        return {"f": repr(v)}
    if isinstance(v, (list, tuple)):
        return [enc(x) for x in v]
    if isinstance(v, (set, frozenset)):
        return {"set": sorted((enc(x) for x in v), key=lambda x: json.dumps(x, sort_keys=True))}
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


G = {}

# ---- astronomy/sun_service.py ----------------------------------------------
from astronomy import jme_compat as jmc  # noqa: E402
from astronomy.sun_service import SunService  # noqa: E402
from astronomy.transit import TransitEngine  # noqa: E402

ZONES = ["Asia/Kolkata", "UTC", "America/New_York", "Europe/London", "Australia/Lord_Howe",
         "Asia/Kathmandu", "Pacific/Chatham", "America/St_Johns", "Europe/Moscow", "Pacific/Kiritimati"]


def birth():
    b = {"year": rng.randint(1600, 2600), "month": rng.randint(1, 12), "day": rng.randint(1, 28),
         "hour": rng.randint(0, 23), "minute": rng.randint(0, 59), "second": rng.randint(0, 59),
         "timezone": rng.choice(ZONES), "latitude": rng.uniform(-60, 60),
         "longitude": rng.uniform(-180, 180)}
    r = rng.random()
    if r < 0.15:
        b["altitude"] = rng.choice([0, 110.0, 4000.5, "250"])
    elif r < 0.25:
        b["elevation"] = rng.uniform(0, 3000)
    elif r < 0.3:
        b["latitude"] = rng.choice([69.5, -69.5, 78.2, 89.0])
    if rng.random() < 0.1:
        b["day"] = 28 + rng.randint(0, 3)
    return b


fixed = [
    {"year": 2002, "month": 9, "day": 16, "hour": 23, "minute": 55, "second": 40,
     "timezone": "Asia/Kolkata", "latitude": 23.25, "longitude": 69.666667, "altitude": 110.0},
    {"year": 2026, "month": 3, "day": 8, "hour": 2, "minute": 30, "second": 0,
     "timezone": "America/New_York", "latitude": 40.7, "longitude": -74.0},
    {"year": 2026, "month": 1, "day": 31, "hour": 23, "minute": 0, "second": 0,
     "timezone": "UTC", "latitude": 10.0, "longitude": 0.0},
    {"year": 2026, "month": 6, "day": 21, "hour": 12, "minute": 0, "second": 0,
     "timezone": "Europe/London", "latitude": 78.2, "longitude": 15.6},
    {"year": 1550, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": 0,
     "timezone": "UTC", "latitude": 0.0, "longitude": 0.0},
    {"year": 2026, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": 0,
     "timezone": "UTC", "latitude": 0.0},
]
ss_rows = []
for b in fixed + [birth() for _ in range(150)]:
    s = SunService()
    ss_rows.append([enc(b), err(lambda: s.get_sunrise_sunset(b)), err(lambda: s.get_moonrise_moonset(b)),
                    err(lambda: s.get_solar_transits(b)), err(lambda: s.get_twilight_times(b)),
                    err(lambda: s.get_birth_datetime(b)), err(lambda: s.is_day_birth(b)),
                    err(lambda: s.get_interval_and_start(b)), err(lambda: s._date_location_cache_key(b)),
                    enc(list(s.sunrise_sunset_cache.keys())), enc(list(s.moonrise_moonset_cache.keys()))])
G["sun_service"] = ss_rows
s = SunService()
jdc = []
for _ in range(200):
    jd = rng.uniform(2305448.0, 2670000.0)
    tz = rng.choice(ZONES)
    d = err(lambda: s.jd_to_datetime_public(jd, tz))
    jdc.append([enc(jd), tz, d, err(lambda: s.to_julian_day(s.jd_to_datetime_public(jd, tz)))])
G["sun_jd"] = jdc

# ---- astronomy/transit.py --------------------------------------------------
FNS = ["get_moon_sun_angle", "get_sun_longitude", "get_tropical_sun_longitude", "get_moon_longitude",
       "get_sun_moon_sum"]
tr = []
for _ in range(250):
    te = TransitEngine(jmc)
    mode = rng.choice([jmc.SIDM_TRUE_CITRA, jmc.SIDM_LAHIRI])
    jmc.set_sid_mode(mode)
    jd = rng.uniform(2305448.0, 2670000.0)
    fn = rng.choice(FNS)
    tgt = rng.choice([0.0, 12.0, 30.0, 180.0, 359.0, rng.uniform(0, 360)])
    dr = rng.choice([1, -1])
    vals = [err(lambda: getattr(te, f)(jd)) for f in FNS]
    cross = err(lambda: te.find_angle_crossing(jd, tgt, dr, getattr(te, fn)))
    tr.append([enc(jd), mode, fn, enc(tgt), dr, vals, cross, len(te.body_longitude_cache),
               list(te.body_longitude_cache.keys())[:5], enc(jmc.get_sid_mode())])
G["transit"] = tr
te = TransitEngine(jmc, 7, 3)
jmc.set_sid_mode(jmc.SIDM_TRUE_CITRA)
for i in range(20):
    te.calc_body_at_jd(2451545.0 + i * 0.1, jmc.SUN, jmc.FLG_JME)
G["transit_trim"] = [list(te.body_longitude_cache.keys()), enc(list(te.body_longitude_cache.values()))]
te0 = TransitEngine(jmc, 3, 0)
for i in range(6):
    te0.calc_body_at_jd(2451545.0 + i, jmc.MOON, jmc.FLG_JME)
G["transit_trim0"] = list(te0.body_longitude_cache.keys())
jmc.set_sid_mode(jmc.SIDM_TRUE_CITRA)

# ---- astronomy/interval_tracker.py -----------------------------------------
from astronomy.interval_tracker import IntervalTracker  # noqa: E402

it_rows = []
for _ in range(120):
    jmc.set_sid_mode(jmc.SIDM_TRUE_CITRA)
    it = IntervalTracker(TransitEngine(jmc), SunService())
    a = rng.uniform(2305448.0, 2670000.0)
    b = a + rng.choice([0.0, -0.5, 0.3, 1.0, 1.5, 3.0])
    tz = rng.choice(ZONES)
    sign = rng.randint(0, 11)
    rs = rng.choice([0.0, 30.0, 276.6666666666667, rng.uniform(0, 300)])
    re_ = rs + rng.choice([13.333333333333334, 30.0, rng.uniform(1, 60)])
    lon = rng.uniform(-10, 370)
    it_rows.append([enc(a), enc(b), tz, sign, enc(rs), enc(re_), enc(lon),
                    err(lambda: it.collect_tithi_intervals(a, b)),
                    err(lambda: it.collect_nakshatra_intervals(a, b)),
                    err(lambda: it.collect_nakshatra_28_intervals(a, b)),
                    err(lambda: it.collect_nakshatra_pada_intervals(a, b)),
                    err(lambda: it.collect_sun_nakshatra_intervals(a, b)),
                    err(lambda: it.collect_yoga_intervals(a, b)),
                    err(lambda: it.collect_karana_intervals(a, b)),
                    err(lambda: it.collect_moon_sign_transitions(a, b, tz)),
                    err(lambda: it.collect_moon_sign_windows(a, b, sign, tz)),
                    err(lambda: it.collect_moon_longitude_range_windows(a, b, rs, re_, tz)),
                    err(lambda: it._nakshatra_28_index_from_longitude(lon)),
                    err(lambda: it._next_nakshatra_28_boundary_after(lon))])
G["interval"] = it_rows
G["n28_names"] = [[i, err(lambda: IntervalTracker(None, None)._nakshatra_28_name(i))] for i in range(-2, 30)]

# ---- panchanga/doshas/bhadra_engine.py and bhadra_calculator.py --------------
from astrology.panchanga.doshas.bhadra_calculator import BhadraCalculator  # noqa: E402
from astrology.panchanga.doshas.bhadra_engine import BhadraEngine  # noqa: E402

ISO = {"none": None, "repr": lambda jd: "iso" + repr(jd), "empty": lambda jd: ""}
be = BhadraEngine()
be_rows = []
for _ in range(800):
    sr = rng.uniform(2400000.0, 2500000.0)
    vs = sr + rng.uniform(-0.6, 0.9)
    ve = vs + rng.choice([rng.uniform(0.0, 0.7), 0.0, 5.0 / 60.0, 8.0 / 60.0, 0.1, rng.uniform(-0.1, 0.0)])
    rasi = rng.randint(-1, 12)
    iso = rng.choice(list(ISO))
    be_rows.append([enc(sr), enc(vs), enc(ve), rasi, iso,
                    err(lambda: be.calculate_bhadra(sr, vs, ve, rasi, 8, "Shukla", jd_to_iso=ISO[iso]))])
G["bhadra_engine"] = be_rows

bc_rows = []
for _ in range(60):
    jmc.set_sid_mode(jmc.SIDM_TRUE_CITRA)
    bc = BhadraCalculator(TransitEngine(jmc), BhadraEngine())
    a = rng.uniform(2305448.0, 2670000.0)
    b = a + rng.choice([0.0, 0.5, 1.0, 3.0, 8.0])
    iso = rng.choice(list(ISO))
    bc_rows.append([enc(a), enc(b), iso, err(lambda: bc.find_bhadra_periods(a, b, 8, "Krishna", ISO[iso]))])
G["bhadra_calculator"] = bc_rows

with gzip.GzipFile(OUT, "wb", mtime=0) as fh:
    fh.write(json.dumps({"cases": G}, separators=(",", ":")).encode())
print(OUT, os.path.getsize(OUT))
