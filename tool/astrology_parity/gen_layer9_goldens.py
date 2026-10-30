"""Golden fixtures for the smaller astrology modules ported after the yoga
engine (Jaimini yogas onward), one section per module.

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_layer9_goldens.py
"""

from __future__ import annotations

import gzip
import json
import os
import random
import sys

ASTRO = os.environ.get("ASTROLOGY_DIR", "../astrology")
sys.path.insert(0, os.path.abspath(ASTRO))
os.chdir(os.path.abspath(ASTRO))

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "layer9_goldens.json.gz")
rng = random.Random(20261030)
PLANETS = ["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Rahu", "Ketu"]


def enc(v):
    if isinstance(v, bool) or v is None or isinstance(v, (int, str)):
        return v
    if isinstance(v, float):
        return {"f": repr(v)}
    if isinstance(v, (list, tuple)):
        return [enc(x) for x in v]
    if isinstance(v, set):
        return {"set": sorted(v)}
    if isinstance(v, dict):
        return {"map": [[enc(k), enc(x)] for k, x in v.items()]}
    raise TypeError(type(v))


def err(fn):
    try:
        return enc(fn())
    except Exception as e:  # noqa: BLE001
        return {"error": type(e).__name__, "message": str(e)}


def lonv():
    r = rng.random()
    if r < 0.12:
        return float(rng.randint(0, 11) * 30)
    if r < 0.15:
        return rng.choice([29.999999999999996, 359.99999999999994, 0.0, 15.0])
    return rng.uniform(0, 360)


def planets(extra=()):
    pl = {p: lonv() for p in PLANETS}
    for e in extra:
        pl[e] = lonv()
    return pl


OUTD = {}


# --- astrology/jaimini/yogas.py -------------------------------------------
def sec_jaimini_yogas():
    from astrology.jaimini import yogas as jy
    rows = []
    for k in range(600):
        pl = planets(["Uranus", "Ascendant"] if k % 5 == 0 else [])
        if k % 4 == 1:  # few signs so aspects and conjunctions are common
            base = rng.randint(0, 11)
            for p in pl:
                pl[p] = ((base + rng.choice([0, 1, 4, 6, 7])) % 12) * 30 + rng.uniform(0, 30)
        if k % 37 == 3:
            del pl["Moon"]
        asc = lonv()
        sl = None
        if k % 3:
            sl = {}
            if rng.random() < 0.8:
                sl["Hora Lagna"] = lonv()
            if rng.random() < 0.8:
                sl["Ghatika Lagna"] = lonv()
        charts = None
        if k % 2:
            charts = {}
            for dn in ("D9", "D3", "D60"):
                if rng.random() < 0.8:
                    c = {p: lonv() for p in PLANETS if rng.random() < 0.85}
                    if rng.random() < 0.85:
                        c["Ascendant"] = lonv()
                    if rng.random() < 0.2:
                        c["Sun"] = None
                    charts[dn] = c
        rows.append({"pl": enc(pl), "asc": enc(asc), "sl": enc(sl), "charts": enc(charts),
                     "out": err(lambda: jy.calculate_yogada(pl, asc, charts, sl))})
    asp = [[a, b, jy.check_rashi_aspect(a, b)] for a in range(-1, 13) for b in range(-1, 13)]
    OUTD["jaimini_yogas"] = {"rows": rows, "asp": asp}


def chart9(k):
    pl = planets()
    if k % 4 == 1:
        base = rng.randint(0, 11)
        for p in pl:
            pl[p] = ((base + rng.choice([0, 1, 4, 6, 7])) % 12) * 30 + rng.uniform(0, 30)
    if k % 6 == 2:
        for p in list(pl):
            if rng.random() < 0.3:
                del pl[p]
    return pl


KARAKA_SETS = [None, {}, {"Atmakaraka": "Sun", "Darakaraka": "Moon", "Amatyakaraka": "Mars"},
               {"Atmakaraka": "Rahu"}]


# --- astrology/jaimini/strength.py and longevity.py ------------------------
def sec_jaimini_strength_longevity():
    from astrology.jaimini import longevity as jl
    from astrology.jaimini import strength as js
    rows = []
    for k in range(800):
        pl = chart9(k)
        asc = lonv()
        hl = lonv()
        kar = KARAKA_SETS[k % len(KARAKA_SETS)]
        gender = ["Male", "Female", "Other"][k % 3]
        rows.append({
            "pl": enc(pl), "asc": enc(asc), "hl": enc(hl), "kar": enc(kar), "gender": gender,
            "occ": [err(lambda: js.get_sign_occupants(s, pl)) for s in range(12)],
            "dig": [err(lambda: js.get_jaimini_dignity_score(p, pl[p])) for p in pl],
            "rank": [err(lambda: js.get_chara_karaka_rank(p, kar or {})) for p in PLANETS],
            "det": [err(lambda: js.get_sign_strength_details(s, pl, kar or {})) for s in range(12)],
            "strong": [err(lambda: js.find_stronger_sign(a, b, pl, kar)) for a in range(12)
                       for b in range(12)],
            "brahma": err(lambda: jl.calculate_brahma(pl, asc, gender, kar)),
            "mahesh": err(lambda: jl.calculate_maheshwara(pl, kar)),
            "rudra": err(lambda: jl.calculate_rudra(pl, asc, kar)),
            "pair3": err(lambda: jl.calculate_jaimini_3pair_longevity(pl, asc, hl)),
        })
    OUTD["jaimini_strength_longevity"] = {"rows": rows}


SECTIONS = [sec_jaimini_yogas, sec_jaimini_strength_longevity]
for s in SECTIONS:
    s()
with gzip.open(OUT, "wt") as fh:
    json.dump(OUTD, fh)
print(OUT, os.path.getsize(OUT))
