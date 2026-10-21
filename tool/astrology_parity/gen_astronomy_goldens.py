"""Goldens for astronomy/*.py modules not covered by the layer goldens, one gzip file per module."""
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

import astronomy.jme_compat as jme  # noqa: E402
from astronomy import chandra_yallop as CY  # noqa: E402

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "test",
                   "fixtures", "astrology", "astronomy")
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




# ---- chandra_yallop.py ---------------------------------------------------------
def jd():
    return rng.choice([rng.uniform(2305448.0, 2670000.0), rng.uniform(2305448.0, 2670000.0),
                       rng.uniform(2396758.0, 2506331.0), 2000000.0, 3000000.0])


ANG = [0.0, -0.0, 360.0, -360.0, 720.5, -1e-300, 1e-300, 359.99999999999994, float("inf"), float("nan"),
       -45.25, 1e17]
consts = enc([CY.CHANDRA_YALLOP_WGS84_A_KM, CY.CHANDRA_YALLOP_WGS84_F, CY.CHANDRA_YALLOP_AU_KM,
              CY.CHANDRA_YALLOP_MOON_RADIUS_FACTOR, CY.CHANDRA_YALLOP_DANJON_ARCL_DEG, CY.CHANDRA_YALLOP_POLY_C0,
              CY.CHANDRA_YALLOP_POLY_C1, CY.CHANDRA_YALLOP_POLY_C2, CY.CHANDRA_YALLOP_POLY_C3,
              CY.chandra_yallop_base_flags()])
norm = [[enc(a), err(lambda: CY.chandra_yallop_norm_deg(a))] for a in ANG + [rng.uniform(-1e4, 1e4) for _ in range(30)]]
geo = []
for _ in range(60):
    j = jd()
    b = rng.choice([jme.SUN, jme.MOON, jme.MARS])
    lo = rng.uniform(-180, 180)
    geo.append([enc([j, b, lo]), err(lambda: CY.chandra_yallop_equatorial(j, b)),
                err(lambda: CY.chandra_yallop_ecliptic(j, b)), err(lambda: CY.chandra_yallop_lst_deg(j, lo)),
                err(lambda: CY.chandra_yallop_pheno_moon(j)), err(lambda: CY.chandra_yallop_directed_waxing(j))])
pure = []
for _ in range(80):
    v = [rng.uniform(0, 360), rng.uniform(-90, 90), rng.uniform(0.0015, 0.003), rng.uniform(0, 360),
         rng.choice([rng.uniform(-89, 89), 90.0, -90.0, 0.0]), rng.choice([0.0, 1200.5, -50.0]),
         rng.uniform(0, 360), rng.uniform(-90, 90), rng.choice([rng.uniform(350000, 410000), 0.5, 1.0, -5.0, 3000.0]),
         rng.uniform(-90, 90), rng.uniform(0, 180), rng.uniform(-1, 2)]
    pure.append([enc(v), err(lambda: CY.chandra_yallop_wgs84_rho(v[4], v[5])),
                 err(lambda: CY.chandra_yallop_topocentric_moon(v[0], v[1], v[2], v[3], v[4], v[5])),
                 err(lambda: CY.chandra_yallop_alt_az(v[0], v[1], v[3], v[4])),
                 err(lambda: CY.chandra_yallop_angular_sep_deg(v[0], v[1], v[6], v[7])),
                 err(lambda: CY.chandra_yallop_sd_geocentric_arcmin(v[8])),
                 err(lambda: CY.chandra_yallop_width_prime_arcmin(v[8], v[9], v[10])),
                 err(lambda: CY.chandra_yallop_poly_arcv_deg(v[11]))])
Q = [0.216, 0.2160000001, -0.014, -0.16, -0.232, -0.293, -0.3, 1.0, float("nan")] + [rng.uniform(-0.5, 0.5) for _ in range(20)]
CATS = ["A", "b", "C", "d", "E", "", None, 3, "ab"]
cls = [[enc([q, c, g]), err(lambda: CY.chandra_yallop_classify_q(q)),
        err(lambda: CY.chandra_yallop_min_q_for_category(c)), err(lambda: CY.chandra_yallop_passes(q, c, g)),
        err(lambda: CY.chandra_yallop_q_boundary_margin(q, c)),
        err(lambda: CY.chandra_yallop_coordinate_consistency_sensitivity(q)),
        err(lambda: CY.chandra_yallop_coordinate_consistency_sensitivity(q, 0.1))]
       for q in Q for c, g in [(rng.choice(CATS), rng.random() < 0.2)]]
eve = []
for _ in range(80):
    s = jd()
    m = s + rng.choice([rng.uniform(0.0, 0.15), rng.uniform(0.0, 0.15), -0.01, 0.0])
    la, lo = rng.choice([rng.uniform(-60, 60), 89.5]), rng.uniform(-180, 180)
    el = rng.choice([0.0, 500.0])
    eve.append([enc([s, m, la, lo, el]), err(lambda: CY.chandra_yallop_evaluate_evening(s, m, la, lo)),
                err(lambda: CY.chandra_yallop_evaluate_evening(s, m, la, lo, el))])
write("chandra_yallop", {"cy_consts": consts, "cy_norm": norm, "cy_geo": geo, "cy_pure": pure,
                         "cy_classify": cls, "cy_evening": eve})
