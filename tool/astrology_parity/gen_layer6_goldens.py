"""Golden fixtures for astrology/horoscope/bhava_chalit.py and
astrology/strengths/shadbala.py and astrology/dasha/mudda.py (kernel-backed:
the astrology checkout must have data/de440.bsp, its default kernel).

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_layer6_goldens.py
"""

from __future__ import annotations

import datetime
import gzip
import json
import os
import random
import subprocess
import sys

ASTRO = os.environ.get("ASTROLOGY_DIR", "../astrology")
sys.path.insert(0, os.path.abspath(ASTRO))
os.chdir(os.path.abspath(ASTRO))

from astrology.horoscope import bhava_chalit as bc  # noqa: E402
from astrology.dasha import mudda  # noqa: E402
from astrology.strengths import shadbala as sb  # noqa: E402
from astronomy import jme_compat as jme  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "layer6_goldens.json.gz")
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


edge = [0.0, -0.0, 360.0, -360.0, 30.0, 29.999999999999996, 15.0, 180.0, 359.99999999999994,
        -1e-300, 1e-300, 720.5, -30.0, 1e18, -1e18, float("inf"), float("nan")]
angles = edge + [rng.uniform(-1000, 1000) for _ in range(400)]

cases: dict = {}
cases["unary"] = [[enc(a), err(lambda: bc.norm360(a)), err(lambda: bc.sign_index(a)),
                   err(lambda: bc.deg_in_sign(a)), err(lambda: bc._bhava_sign_type(a)),
                   err(lambda: float(bc.drishti_value(bc.drishti_kendra(a, 0.0)))),
                   [err(lambda: float(bc.total_drishti(p, a, 0.0))) for p in ("Mars", "Jupiter", "Saturn", "Sun")],
                   err(lambda: bc.calculate_bhava_midpoints(a))] for a in angles]
specials = [90.0, 90.0 + 1e-9, 90.0 + 2e-9, 270.0, 120.0, 240.0 - 1e-10, 60.0, 300.0, 60.000000001]
cases["visesha"] = [[p, enc(a), enc(float(bc.total_drishti(p, a, 0.0)))] for p in ("Mars", "Jupiter", "Saturn")
                    for a in specials]
pairs = [(rng.choice(angles), rng.choice(angles)) for _ in range(500)] + [(e1, e2) for e1 in edge[:8] for e2 in edge[:8]]
cases["binary"] = [[enc(a), enc(b), err(lambda: bc.forward_arc(a, b)), err(lambda: bc.midpoint_circular(a, b))]
                   for a, b in pairs]
cases["interval"] = [[enc(x), enc(s), enc(e), err(lambda: bc.angle_in_interval(x, s, e))]
                     for x, s, e in [(rng.choice(angles), rng.choice(angles), rng.choice(angles)) for _ in range(600)]
                     + [(10.0, 10.0, 10.0), (10.0, 10.0, 20.0), (20.0, 10.0, 20.0), (5.0, 350.0, 10.0),
                        (350.0, 350.0, 10.0), (10.0, 350.0, 10.0)]]


def chart():
    jd = rng.uniform(2415020.5, 2488069.5)
    lat = rng.uniform(-66.0, 66.0)
    lon = rng.uniform(-180.0, 180.0)
    return jd, lat, lon


charts = [chart() for _ in range(120)] + [(2451545.0, 0.0, 0.0), (2460000.25, 28.6139, 77.209),
                                          (2440000.5, 89.9, 10.0), (2440000.5, -89.9, -170.0),
                                          (2451545.0, 70.0, 25.0)]
rows = []
for jd, lat, lon in charts:
    for hs in ("O", "P", "W"):
        cusps = err(lambda: bc.bhava_chalit_cusps(jd, lat, lon, hs))
        row = {"jd": enc(jd), "lat": enc(lat), "lon": enc(lon), "hsys": hs, "cusps": cusps}
        if hs == "O" and not (isinstance(cusps, dict) and "error" in cusps):
            sandhis, mids = bc.bhava_chalit_cusps(jd, lat, lon, hs)
            planets = {p: rng.uniform(0, 360) for p in rng.sample(PLANETS, rng.randint(0, 9))}
            if rng.random() < 0.4:
                # Exact visesha aspects onto a bhava madhya.
                m = mids[rng.randrange(12)]
                planets["Mars"] = (m - 90.0) % 360.0
                planets["Jupiter"] = (m - 120.0) % 360.0
                planets["Saturn"] = (m - 60.0) % 360.0
            if rng.random() < 0.3:
                planets["Mercury"] = rng.choice(list(planets.values()) or [1.0])
            planets_list = [[p, enc(v)] for p, v in planets.items()]
            mapping = bc.get_house_planet_mapping(planets, (sandhis, mids))
            strength = [[p, h, err(lambda: bc.calculate_bhava_bala(planets[p], h, sandhis, mids)),
                         err(lambda: bc.calculate_bhava_bala(planets[p], (h % 12) + 1, sandhis, mids))]
                        for p, h in mapping.items()]
            strength += [["edge", h, err(lambda: bc.calculate_bhava_bala(x, h, sandhis, mids)), None]
                         for x, h in [(sandhis[0], 1), (mids[3], 4), (sandhis[5], 5), (0.0, 0), (0.0, 13)]]
            shad = {p: rng.uniform(200, 700) for p in rng.sample(PLANETS[:7], rng.randint(0, 7))}
            row.update({
                "planets": planets_list, "mapping": enc(mapping), "strength": strength,
                "shad": [[p, enc(v)] for p, v in shad.items()],
                "breakdown": err(lambda: bc.calculate_bhava_bala_breakdown(mids, planets, 0.0, shad)),
            })
        rows.append(row)
cases["charts"] = rows
# Degenerate sandhi/midpoint sets exercise the zero-width branches.
degen = []
for sandhis, mids, xs in [
    ([0.0] * 12, [0.0] * 12, [0.0, 10.0]),
    ([30.0 * i for i in range(12)], [30.0 * i for i in range(12)], [0.0, 10.0, 29.9]),
    ([30.0 * i for i in range(12)], [30.0 * i + 30.0 for i in range(12)], [0.0, 10.0]),
    ([30.0 * i for i in range(12)], [30.0 * i + 15.0 for i in range(12)], [0.0, 15.0, 7.5, 22.5, 29.999]),
]:
    for x in xs:
        degen.append([enc(sandhis), enc(mids), enc(x), err(lambda: bc.calculate_bhava_bala(x, 1, sandhis, mids))])
cases["degenerate"] = degen
cases["mercury"] = []
for _ in range(300):
    pl = {p: float(rng.randrange(12) * 30 + 1) for p in rng.sample(PLANETS, rng.randint(0, 9))}
    cases["mercury"].append([[[p, enc(v)] for p, v in pl.items()], enc(bc._is_mercury_benefic(pl)),
                             enc(bc.calculate_bhava_drishti_bala([15.0 + 30 * i for i in range(12)], pl))])
digs = [[rng.uniform(-400, 400) for _ in range(12)] for _ in range(200)]
cases["dig"] = [[enc(m), enc(bc.calculate_bhava_dig_bala(m))] for m in digs]

# ---------------- shadbala ----------------
GRAHAS = ["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn"]
cases["sb_helpers"] = {
    "odd": [[i, sb.is_odd_sign(i)] for i in range(-13, 14)],
    "weekday": [[i, err(lambda: sb.weekday_lord_from_python_weekday(i))] for i in range(-1, 8)],
    "hora": [[w, h, sb.hora_lord(w, h)] for w in GRAHAS + ["Rahu", "x"] for h in (-9, -1, 0, 1, 5, 7, 23, 100)],
    "aspect": [[enc(a), enc(b), n, err(lambda: sb.calculate_aspect_virupas(a, b, n))]
               for a, b, n in [(rng.choice(angles), rng.choice(angles), rng.choice([None, "", "Mars", "Jupiter", "Saturn", "Sun"]))
                               for _ in range(400)] + [(0.0, 90.0, "Mars"), (0.0, 120.0, "Jupiter"), (0.0, 60.0, "Saturn"),
                                                       (10.0, 190.0, "Mars"), (0.0, 180.0, None)]],
}


def real_planets(jd):
    flags = jme.FLG_JME | jme.FLG_SIDEREAL | jme.FLG_SPEED
    from astrology.constants import JME_PLANET_IDS
    out = {}
    for p in GRAHAS:
        out[p] = jme.calc_ut(jd, JME_PLANET_IDS[p], flags)[0][0]
    out["Rahu"] = jme.calc_ut(jd, jme.MEAN_NODE, flags)[0][0]
    out["Ketu"] = (out["Rahu"] + 180.0) % 360.0
    return out


births = [None, {}, {"timezone": 5.5, "latitude": 28.6, "longitude": 77.2},
          {"timezone": "5.5", "lat": 19.07, "lon": 72.87}, {"timezone": True, "latitude": 0, "longitude": None},
          {"timezone": -8, "latitude": "51.5", "longitude": "-0.12"}, {"latitude": 60.2, "lon": 24.9}]
sbrows = []
for k in range(70):
    jd = rng.uniform(2415020.5, 2488069.5)
    if k % 3 == 0:
        planets = real_planets(jd)
    else:
        planets = {p: rng.uniform(0, 360) for p in PLANETS}
    if k % 10 == 7:
        m = planets["Mars"]
        planets["Venus"] = (m + rng.uniform(-0.9, 0.9)) % 360.0
        planets["Saturn"] = (m + rng.uniform(-0.9, 0.9)) % 360.0
    if k % 17 == 5:
        del planets[rng.choice(GRAHAS)]
    if k % 11 == 3:
        planets["Mercury"] = planets.get("Jupiter", 1.0)
    birth = rng.choice(births) if k % 4 else {"timezone": rng.uniform(-12, 14), "latitude": rng.uniform(-66, 66),
                                             "longitude": rng.uniform(-180, 180)}
    if k == 9:
        birth = {"latitude": 85.0, "longitude": 0.0}
    asc = rng.uniform(0, 360)
    row = {"jd": enc(jd), "asc": enc(asc), "planets": [[p, enc(v)] for p, v in planets.items()],
           "birth": None if birth is None else [[a, enc(b)] for a, b in birth.items()]}

    def mk():
        return sb.ShadbalaCalculator(planets, asc, jd, birth)
    try:
        sc = mk()
        row["init"] = enc([sc.tz, sc.lat, sc.lon])
    except Exception as e:  # noqa: BLE001
        row["init"] = {"error": type(e).__name__, "message": str(e)}
        sbrows.append(row)
        continue
    row["all"] = err(lambda: mk().calculate_all())
    row["analysis"] = err(lambda: mk().get_shadbala_analysis())
    for name in ("sthana_bala", "dig_bala", "naisargika_bala", "drik_bala", "nathonnata_bala", "paksha_bala",
                 "tribhaga_bala", "ayana_bala", "lords_strength_detailed", "get_shodashvarga_table",
                 "get_shodashvarga_bhav_table", "get_permanent_table", "get_temporal_table",
                 "get_friendship_table", "get_drig_bala_matrix"):
        row[name] = err(lambda: getattr(mk(), name)())
    row["options"] = [
        err(lambda: sb.ShadbalaCalculator(planets, asc, jd, birth, saptavargaja_scheme="Sripati").saptavargaja_bala()),
        err(lambda: sb.ShadbalaCalculator(planets, asc, jd, birth, drik_bala_method="Raman").drik_bala()),
        err(lambda: sb.ShadbalaCalculator(planets, asc, jd, birth, saptavargaja_scheme="Other")),
        err(lambda: sb.ShadbalaCalculator(planets, asc, jd, birth, drik_bala_method="Other")),
    ]
    row["vimsopaka"] = {sch: err(lambda: sb.VimshopakaCalculator(planets).get_vimsopaka_breakdown(sch))
                        for sch in ("Shodashavarga", "Shadvarga", "Saptavarga", "Dashavarga", "nope")}
    row["vimsopaka_default"] = err(lambda: sb.VimshopakaCalculator(planets).get_vimsopaka_breakdown())
    row["ishta"] = err(lambda: sb.calculate_ishta_kashta_phala(planets, jd))
    sbrows.append(row)
cases["shadbala"] = sbrows

# ---------------- mudda ----------------
mdts = [datetime.datetime(2026, 10, 23, 20, 31), datetime.datetime(1, 1, 1), datetime.datetime(9999, 6, 1),
        datetime.datetime(2000, 1, 1, 12, tzinfo=datetime.timezone.utc),
        datetime.datetime(1999, 12, 31, 23, 59, 59, 999999, tzinfo=datetime.timezone(datetime.timedelta(hours=5, minutes=30)))]
mdts += [datetime.datetime(rng.randint(1, 9998), rng.randint(1, 12), rng.randint(1, 28), rng.randint(0, 23),
                           rng.randint(0, 59), rng.randint(0, 59), rng.randint(0, 999999)) for _ in range(60)]
mlons = [0.0, 13.333333333333334, 13.333333333333332, 359.99999999999994, 360.0, -0.0, -5.0, 400.0,
         float("nan"), float("inf")] + [rng.uniform(0, 360) for _ in range(150)]
cases["mudda_info"] = [[enc(x), err(lambda: mudda.get_nakshatra_info(x))] for x in mlons]
cases["mudda"] = [[enc(x), enc(d), enc(y), err(lambda: mudda.calculate_mudda_dasha(x, d, y))]
                  for x in mlons for d, y in [(rng.choice(mdts), rng.choice([1.0, 1, 2.5, 0.0, 0, 30, 1e4]))]]

commit = subprocess.run(["git", "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
with gzip.open(OUT, "wt", encoding="utf-8", compresslevel=9) as fh:
    json.dump({"astrology_commit": commit, "engine": jme.RESOLVED_ENGINE, "cases": cases}, fh)
print(OUT, os.path.getsize(OUT))
