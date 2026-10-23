"""Golden fixtures for astrology/horoscope/bhava_chalit.py (kernel-backed:
the astrology checkout must have data/de440.bsp, its default kernel).

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_layer6_goldens.py
"""

from __future__ import annotations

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
                   err(lambda: bc._drishti_value_curve(a)),
                   [err(lambda: bc._visesha_drishti_bonus(p, a)) for p in ("Mars", "Jupiter", "Saturn", "Sun")],
                   err(lambda: bc.calculate_bhava_midpoints(a))] for a in angles]
specials = [90.0, 90.0 + 1e-9, 90.0 + 2e-9, 270.0, 120.0, 240.0 - 1e-10, 60.0, 300.0, 60.000000001]
cases["visesha"] = [[p, enc(a), enc(bc._visesha_drishti_bonus(p, a))] for p in ("Mars", "Jupiter", "Saturn")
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

commit = subprocess.run(["git", "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
with gzip.open(OUT, "wt", encoding="utf-8", compresslevel=9) as fh:
    json.dump({"astrology_commit": commit, "engine": jme.RESOLVED_ENGINE, "cases": cases}, fh)
print(OUT, os.path.getsize(OUT))
