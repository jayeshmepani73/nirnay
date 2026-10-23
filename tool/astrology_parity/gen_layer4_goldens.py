"""Golden fixtures for modules ported after layer 3:
astrology/astronomy/surya_siddhanta.py, py_compat float parsing and
panchanga/muhurta_chintamani.py (no kernel) and astronomy/service.py and
astronomy/retro_combust.py (need de440.bsp, astrology's default kernel).
Written to layer4_goldens.json.gz; gzip is lossless and written with mtime 0.

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_layer4_goldens.py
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

from astrology.astronomy import surya_siddhanta as ss  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "layer4_goldens.json.gz")
rng = random.Random(20261021)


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

def errm(fn):
    try:
        return enc(fn())
    except (Exception, SystemExit) as e:  # noqa: BLE001
        return {"error": type(e).__name__, "message": str(e)}


# ---- astrology/astronomy/surya_siddhanta.py --------------------------------
e = ss.SuryaSiddhantaEngine()
vj = ss.VedangaJyotishaEngine()
G["ss_consts"] = enc({"REVOLUTIONS_MAHAYUGA": e.REVOLUTIONS_MAHAYUGA, "MANDOCCA": e.MANDOCCA,
                      "DAYS_IN_MAHAYUGA": e.DAYS_IN_MAHAYUGA, "MANDA_PARIDHI": e.MANDA_PARIDHI,
                      "SHIGHRA_PARIDHI": e.SHIGHRA_PARIDHI, "KALI_EPOCH_JD": e.KALI_EPOCH_JD,
                      "JYA_TABLE": e.JYA_TABLE})
G["vj_consts"] = enc([vj.SOLAR_YEARS_PER_YUGA, vj.CIVIL_DAYS_PER_YUGA, vj.LUNAR_MONTHS_PER_YUGA,
                      vj.TITHIS_PER_YUGA, vj.SIDEREAL_MONTHS_PER_YUGA, vj.NAKSHATRA_SECTORS_MOON,
                      vj.NAKSHATRA_SECTORS_SUN, vj.ADHIKA_MASA_PER_YUGA, vj.TITHI_DURATION_DAYS,
                      vj.KSHAYA_TITHI_INTERVAL, vj.NAKSHATRA_DURATION_DAYS])
angles = [0.0, -0.0, 3.75, 3.7499999999999996, 90.0, 89.99999999999999, 90.00000000000001, 180.0,
          270.0, 360.0, -90.0, 1e-300, -1e-300, 1e16, 1e300, 359.99999999999994, 225 / 60.0]
angles += [k * 3.75 + d for k in range(-100, 100) for d in (0.0, 1e-12, -1e-12)]
angles += [rng.uniform(-1e4, 1e4) for _ in range(800)]
G["jya"] = [[enc(a), err(lambda: e._get_jya(a))] for a in angles]
names = list(e.REVOLUTIONS_MAHAYUGA) + ["Rahu", "Pluto", ""]
ahs = [0.0, 1.0, -1.0, 1830.0, 1829.9999999999998, 1e-300, 1.8e6, 1.86e6, 1.9e6, -1e5, 1e9]
ahs += [rng.uniform(1.0e6, 2.1e6) for _ in range(300)] + [rng.uniform(-1e7, 1e7) for _ in range(100)]
mlon = []
for a in ahs:
    mlon.append([enc(a), enc(e.calculate_ahargana(a)),
                 [[n, err(lambda: e.calculate_mean_longitude(n, a)),
                   err(lambda: e.calculate_true_longitude(n, a))] for n in names],
                 err(lambda: vj.generate_full_report(a))])
G["ss_ahargana"] = mlon
eq = []
for _ in range(500):
    n = rng.choice(names)
    x, y = rng.uniform(-720, 720), rng.uniform(-720, 720)
    eq.append([n, enc(x), enc(y), err(lambda: e._manda_equation(n, x, y)),
               err(lambda: e._shighra_equation(n, x, y)),
               err(lambda: e._interpolate_paridhi(x, y, x - y))])
G["ss_eq"] = eq
dts = [datetime.datetime(2026, 10, 21, 12, 0, 0), datetime.datetime(1, 1, 1),
       datetime.datetime(9999, 12, 31, 23, 59, 59), datetime.datetime(500, 2, 28, 6, 30),
       datetime.datetime(1582, 10, 15), datetime.datetime(1582, 10, 4, 23, 59, 59),
       datetime.datetime(2000, 1, 1, 12, tzinfo=datetime.timezone.utc),
       datetime.datetime(2000, 2, 29, 18, 45, 30, 999999)]
dts += [datetime.datetime(rng.randint(1, 9999), rng.randint(1, 12), rng.randint(1, 28),
                          rng.randint(0, 23), rng.randint(0, 59), rng.randint(0, 59),
                          rng.choice([0, rng.randint(0, 999999)])) for _ in range(300)]
G["ss_ephemeris"] = [[enc(d), err(lambda: ss.generate_ancient_ephemeris(d))] for d in dts]

# ---- astronomy/service.py --------------------------------------------------
from astronomy.service import AstronomyService  # noqa: E402

ZONES = ["Asia/Kolkata", "UTC", "America/New_York", "Europe/London", "Australia/Lord_Howe",
         "Asia/Kathmandu", "Pacific/Chatham", "America/St_Johns", "Europe/Moscow", "Asia/Calcutta"]


def svc_birth():
    y = rng.randint(1600, 2600)
    b = {"year": y, "month": rng.randint(1, 12), "day": rng.randint(1, 28),
         "hour": rng.randint(0, 23), "minute": rng.randint(0, 59), "second": rng.randint(0, 59),
         "timezone": rng.choice(ZONES), "latitude": rng.uniform(-66, 66),
         "longitude": rng.uniform(-180, 180)}
    r = rng.random()
    if r < 0.1:
        b["year"] = str(b["year"])
        b["latitude"] = repr(b["latitude"])
    elif r < 0.2:
        b["hour"] = float(b["hour"]) + 0.75
        b["latitude"] = rng.randint(-60, 60)
    return b


svc = []
fixed = [
    {"year": 2002, "month": 9, "day": 16, "hour": 23, "minute": 55, "second": 40,
     "timezone": "Asia/Kolkata", "latitude": 23.25, "longitude": 69.666667},
    {"year": 2026, "month": 3, "day": 8, "hour": 2, "minute": 30, "second": 0,
     "timezone": "America/New_York", "latitude": 40.7, "longitude": -74.0},
    {"year": 2026, "month": 11, "day": 1, "hour": 1, "minute": 30, "second": 0,
     "timezone": "America/New_York", "latitude": 40.7, "longitude": -74.0},
    {"year": 2000, "month": 1, "day": 1, "hour": 12, "minute": 0, "second": 0,
     "timezone": "UTC", "latitude": 78.2, "longitude": 15.6},
    {"year": 2000, "month": 1, "day": 1, "hour": 12, "minute": 0, "second": 0,
     "timezone": "UTC", "latitude": 89.9, "longitude": 0.0},
    {"year": 1549, "month": 6, "day": 1, "hour": 0, "minute": 0, "second": 0,
     "timezone": "UTC", "latitude": 0.0, "longitude": 0.0},
    {"year": 2026, "month": 2, "day": 30, "hour": 0, "minute": 0, "second": 0,
     "timezone": "UTC", "latitude": 0.0, "longitude": 0.0},
    {"year": 2026, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": 0,
     "timezone": "UTC", "longitude": 0.0},
]
for b in fixed + [svc_birth() for _ in range(160)]:
    s = AstronomyService()
    mode = rng.choice(["mean", "MEAN", "true", "True", "other"])
    tol = rng.choice([1e-6, 0.0, 0.5, 1.0, 1e-12, 0.1234567890123456])
    svc.append([enc(b), mode, enc(tol), err(lambda: s.to_julian_day_utc(b)),
                err(lambda: s.get_planets(b)), err(lambda: s.get_planetary_states(b, mode, tol)),
                err(lambda: s.get_ascendant(b)), err(lambda: s._birth_cache_key(b)),
                enc(list(s.planetary_state_cache.keys())), enc(list(s.ayanamsa_cache.keys()))])
G["svc"] = svc
s = AstronomyService()
seq = []
for i in range(2101):
    b = {"year": 2000, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": i % 60,
         "timezone": "UTC", "latitude": float(i), "longitude": 0.0}
    seq.append(enc(b))
    s.to_julian_day_utc(b)
G["svc_trim"] = [seq, len(s.julian_day_cache), list(s.julian_day_cache.keys())[:3],
                 list(s.julian_day_cache.keys())[-1]]

# ---- astronomy/retro_combust.py --------------------------------------------
from astronomy import jme_compat as jmc  # noqa: E402
from astronomy import retro_combust as rc  # noqa: E402

G["rc_planet_ids"] = enc(rc.PLANET_IDS)
G["rc_sep"] = [[enc(a), enc(b), enc(rc.minimal_angular_separation(a, b))]
               for a, b in [(0.0, 180.0), (-0.0, 360.0), (359.99999999999994, 0.0), (1e300, 5.0)]
               + [(rng.uniform(-1e4, 1e4), rng.uniform(-1e4, 1e4)) for _ in range(500)]]
rcs = []
flag_opts = [None, jmc.FLG_JME | jmc.FLG_SIDEREAL | jmc.FLG_SPEED, jmc.FLG_JME | jmc.FLG_SPEED,
             jmc.FLG_JME | jmc.FLG_SIDEREAL]
jds = [2451545.0, 2268923.5, 2268923.4, 2670000.5, 2670700.5] + [rng.uniform(2305447.5, 2670000.5) for _ in range(400)]
for jd in jds:
    un = rng.choice(["mean", "true", "MEAN", ""])
    tol = rng.choice([1e-6, 0.0, 0.05, 1.0])
    fl = rng.choice(flag_opts)
    mode = rng.choice([jmc.SIDM_LAHIRI, jmc.SIDM_TRUE_CITRA])
    jmc.set_sid_mode(mode)
    rcs.append([enc(jd), un, enc(tol), fl, mode,
                err(lambda: rc.compute_retrograde_and_combust(jd, un, tol, fl))])
G["rc"] = rcs

# ---- py_compat float parsing -----------------------------------------------
vals = [None, True, False, 0, 1, 2451545, 2451545.25, "2451545.5", " 2451545.75\n", "2_451_545.0",
        "1.", ".5", "1e5", "1.E5", "inf", "-Infinity", "nan", "NaN", "abc", "", "1__0", "_1",
        "1_", "0x10", "١٢٣", [], {}]
G["py_float"] = [[enc(v), err(lambda: float(v))] for v in vals[:-2] + [
    "+1.5e-3", "  -0  ", "1e400", "-1e400", "4.9e-324", "2.4703282292062328e-324", "0.1",
    "1.7976931348623157e308", "infinity", "+inf", "iNF", "-nan", "1e", "e5", ".", "+.e1", "1.5_0",
    "1_0.5", "1e1_0", "\t3\r", "\u20093"]]


# ---- panchanga/muhurta_chintamani.py ---------------------------------------
from astrology.panchanga import muhurta_chintamani as mc  # noqa: E402

A, H = mc.AshtakootaEngine, mc.HemadriRemedialEngine
G["mc_consts"] = enc([A.NAKSHATRA_RASHI, A.NAKSHATRA_TO_RASHI, A.RASHI_VARNA, A.RASHI_VASHYA,
                      A.NAKSHATRA_YONI, [list(p) for p in sorted(A.YONI_ENEMY_PAIRS)], A.NAKSHATRA_GANA,
                      A.NAKSHATRA_NADI, A.RASHI_LORD, [[list(k), v] for k, v in A.GRAHA_MAITRI.items()],
                      sorted(A.BHAKOOT_DOSHA_OFFSETS), H.SHADBALA_THRESHOLDS, sorted(H.DUSTHANA_HOUSES),
                      H.DANA_PRESCRIPTIONS, [[k, v] for k, v in H.TITHI_VRATAS.items()]])
ae = A()
G["mc_ashta"] = [[b, gr, err(lambda: ae._get_rashi(b)), err(lambda: ae.calculate_ashtakoota(b, gr))]
                 for b in range(-29, 30) for gr in range(-29, 30)]
he = H()
planets = list(H.SHADBALA_THRESHOLDS) + ["Rahu", ""]
hr = []
for _ in range(400):
    pdata = [{"planet": rng.choice(planets),
              "shadbala": rng.choice([rng.uniform(200, 500), rng.randint(200, 500), 390, 390.0, 299.99999999999994]),
              "house": rng.choice([rng.randint(0, 13), 6.0, 8.0, 7.5, -6])} for _ in range(rng.randint(0, 4))]
    t = rng.choice([rng.randint(-2, 17), 11.0, 4.5])
    hr.append([enc(pdata), enc(t), err(lambda: he.generate_full_remedial_report(pdata, t))])
G["mc_hemadri"] = hr



def write_gz(path, cases):
    raw = json.dumps({"cases": cases}, separators=(",", ":")).encode()
    with open(path, "wb") as fh:
        with gzip.GzipFile(fileobj=fh, mode="wb", mtime=0, filename="") as gz:
            gz.write(raw)
    print(path, len(raw), os.path.getsize(path))


write_gz(OUT, G)
