"""Golden fixtures for astrology/dasha_transit_integration.py and
astrology/doshas/engine.py (no kernel needed).

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_layer5_goldens.py
"""

from __future__ import annotations

import gzip
import json
import math
import os
import random
import subprocess
import sys

ASTRO = os.environ.get("ASTROLOGY_DIR", "../astrology")
sys.path.insert(0, os.path.abspath(ASTRO))
os.chdir(os.path.abspath(ASTRO))

from astrology import dasha_transit_integration as dti  # noqa: E402
from astrology.doshas import engine as doshas  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "layer5_goldens.json.gz")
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


def lon():
    r = rng.random()
    if r < 0.1:
        return rng.randint(0, 11) * 30
    if r < 0.2:
        return float(rng.randint(0, 11) * 30)
    if r < 0.25:
        return rng.randint(0, 11) * 30 + 29.999999999999996
    if r < 0.28:
        return rng.choice([0.0, 359.99999999999994, -0.0, 1e-300])
    return rng.uniform(0, 360)


def moon_lon():
    r = rng.random()
    if r < 0.05:
        return rng.choice([-45.0, -1.0, -359.0, -360.0, -390.0, 360.0, 361.5,
                           math.nan, math.inf, -15])
    return lon()


cases = []
for i in range(600):
    chart = {}
    if rng.random() > 0.05:
        chart["lagna_idx"] = rng.choice([rng.randint(0, 11)] * 9 + [-1, 12, 13])
    if rng.random() > 0.05:
        chart["planet_positions"] = {p: lon() for p in PLANETS if rng.random() > 0.1}
    transit = {p: lon() for p in PLANETS if rng.random() > 0.2}
    if rng.random() < 0.05:
        transit["Jupiter"] = rng.choice([-1, -1.0, -0.5])
    lord = rng.choice(PLANETS + ["Lagna"])
    moon = moon_lon()
    house = rng.choice([rng.randint(1, 12)] * 9 + [0, 13, -3])
    e = dti.DashaTransitIntegrationEngine(chart)
    cases.append({
        "chart": enc(chart), "transit": enc(transit), "lord": lord,
        "moon": enc(moon), "house": house,
        "activation": err(lambda: e.check_activation_principle(lord, transit, house)),
        "enhancement": err(lambda: e.check_enhancement_principle(lord, transit)),
        "saravali": err(lambda: e.evaluate_saravali_directive(lord, moon)),
        "matrix": err(lambda: e.master_integration_matrix(lord, transit, moon, house)),
    })

dosha_cases = []
for i in range(1500):
    planets = {p: moon_lon() if rng.random() < 0.03 else lon() for p in PLANETS}
    if rng.random() < 0.4:
        # Hem every planet between the nodes to reach the Kaalsarp branches.
        rahu = lon()
        span = rng.choice([180.0, 179.5, 200.0, 90.0])
        ketu = (rahu + span) % 360
        planets["Rahu"], planets["Ketu"] = rahu, ketu
        for p in PLANETS[:7]:
            a, b = (rahu, ketu) if rng.random() < 0.5 else (ketu, rahu)
            width = (b - a) % 360
            planets[p] = rng.choice([a, b, (a + rng.random() * width) % 360])
    if rng.random() < 0.03:
        del planets[rng.choice(PLANETS)]
    asc = moon_lon()
    dosha_cases.append({
        "planets": enc(planets), "asc": enc(asc),
        "kaalsarp": err(lambda: doshas.check_kaalsarp(planets, asc)),
        "mangal": err(lambda: doshas.check_mangal_dosha(planets, asc)),
        "pitra": err(lambda: doshas.check_pitra_dosha(planets, asc)),
    })

commit = subprocess.run(["git", "rev-parse", "HEAD"], capture_output=True, text=True,
                        check=True).stdout.strip()
with gzip.open(OUT, "wt", encoding="utf-8") as fh:
    json.dump({"astrology_commit": commit, "cases": {"dti": cases, "doshas": dosha_cases}}, fh,
              separators=(",", ":"))
print(len(cases), "cases from astrology", commit)
