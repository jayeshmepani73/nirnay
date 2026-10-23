"""Golden fixtures for astrology/yogas/engine.py, section by section.

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_yoga_engine_goldens.py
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

from astrology.yogas import engine as ye  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "yoga_engine_goldens.json.gz")
rng = random.Random(20261023)
PLANETS = ["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Rahu", "Ketu"]
EXTRA = ["Gulika", "Mandi", "Uranus"]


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
    except (Exception, SystemExit) as e:  # noqa: BLE001
        return {"error": type(e).__name__, "message": str(e)}


def lonv():
    r = rng.random()
    if r < 0.12:
        return float(rng.randint(0, 11) * 30)
    if r < 0.15:
        return rng.choice([29.999999999999996, 359.99999999999994, 0.0, 15.0])
    return rng.uniform(0, 360)


def chart(k):
    names = PLANETS[:] + (EXTRA[:rng.randint(0, 3)] if k % 3 == 0 else [])
    if k % 7 == 2:
        rng.shuffle(names)
        names = names[:rng.randint(1, len(names))]
    pl = {p: lonv() for p in names}
    if k % 4 == 1:  # cluster in a few signs for Nabhasa shapes
        base = rng.randint(0, 11)
        spread = rng.choice([[0], [0, 6], [0, 3, 6, 9], [0, 4, 8], [1, 5, 9], [0, 1, 2, 3],
                             [0, 1, 2, 3, 4, 5, 6], [1, 3, 5, 7, 9, 11]])
        for p in pl:
            pl[p] = ((base + rng.choice(spread)) % 12) * 30 + rng.uniform(0, 30)
    if k % 9 == 7:
        a = rng.randint(0, 11)
        for p in pl:
            pl[p] = ((a + rng.choice([0, 1, 6, 11])) % 12) * 30 + rng.uniform(0, 30)
    if k % 6 == 5:
        own = {"Sun": [4, 0], "Moon": [3, 1], "Mars": [0, 7, 9], "Mercury": [2, 5], "Jupiter": [8, 11, 3],
               "Venus": [1, 6, 11], "Saturn": [9, 10, 6]}
        for p in own:
            if p in pl and rng.random() < 0.6:
                pl[p] = rng.choice(own[p]) * 30 + rng.uniform(0, 30)
    if k % 5 == 3 and "Sun" in pl:
        for p in ["Mercury", "Venus", "Jupiter", "Saturn", "Mars"]:
            if p in pl and rng.random() < 0.5:
                pl[p] = (pl["Sun"] + rng.uniform(-18, 18)) % 360.0
    return pl


def states_for(pl):
    vals = [True, False, 1, 0, None, "yes", "", 2.5]
    out = {}
    for p in pl:
        r = rng.random()
        if r < 0.3:
            continue
        d = {}
        if rng.random() < 0.7:
            d["is_retrograde"] = rng.choice(vals)
        if rng.random() < 0.7:
            d["is_combust"] = rng.choice(vals)
        out[p] = d
    return out


NAMES = ["Gola", "yuga", "Sula", "Shoola Yoga", "kedara", "PASHA", "Damini", "Vallaki", "veena", "xyz",
         "rajju", "Rajju", "musala", "nala", "Nala", "Mala", "Sarpa", "mala sarpa", "Gada", "sakata", "Vihaga",
         "Sringataka", "Hala", "Kamala", "vapi", "Yupa", "Shara", "Arrow", "Shakti", "Danda", "Nauka", "Koota",
         "Chatra", "Chapa", "Chakra", "Samudra", "", "\u0130pasha", "GOLA\u03a3"]
S2 = ["lakshmi", "gouri", "saraswati", "shankha", "bheri", "mridanga", "budha_aditya",
      "chandra_mangala", "guru_mangala", "shakata", "parajata", "subha", "kahala", "parvata",
      "chatussagara", "rajalakshana", "harihara_brahma", "adhi_yoga", "lagnadhi", "gaja_kesari",
      "kemadruma", "senadhipa", "amala", "asubha", "dharma_karmadhipati", "ubhayachari", "vesi", "vasi",
      "kalpadruma"]
S6 = ["chapa", "ardhachandra", "samudra", "sringataka", "sara", "vallaki", "brahma_trimurti", "hari_trimurti", "hara", "vishnu", "bhrigu_mangala", "gola", "yuga", "soola", "shoola_arishta", "chamara", "srinatha", "mala", "siva", "garga_moon_mercury_gemini", "garga_sun_leo", "garga_saturn_libra", "kedara", "pasha"]
S5 = ["neechabhanga", "sunapha", "anapha", "durudhara", "yupa", "shakti", "danda", "nala", "kamala", "vajra", "hala", "rajju", "musala", "yava", "vapi", "chakra", "matsya", "kurma", "vihaga", "gada", "nauka", "koota", "chatra"]
ADJ = [(c, o, e) for c in ["Moon", "Sun", "Mars", "Pluto"] for o in [1, 2, 12, 14, -1]
       for e in [[], ["Sun", "Rahu", "Ketu"]]]
PARIV = ["Maha Parivartana", "Dainya Parivartana", "Khala Parivartana", "Dainya", "khala", "MAHA", "other",
         "Parivartan", ""]
MAHA = ["Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Sun", "Rahu"]


def capture_ctx(v, *args, **kw):
    box = {}
    v.yogas = [{"name": "probe"}]
    orig = v.check_library
    v.check_library = lambda name, ctx: box.setdefault("ctx", ctx) and False
    v.verify_chart(*args, **kw)
    v.check_library = orig
    return box["ctx"]


# Hand-picked placements (found by search) so that rarely formed yogas are
# exercised: Yava, Matsya, Siva, then the Garga Moon-Mercury-Gemini yoga.
CRAFTED = [
    ({"Sun": 315.0, "Moon": 195.0, "Mars": 75.0, "Mercury": 165.0, "Jupiter": 345.0, "Venus": 165.0,
      "Saturn": 255.0, "Rahu": 75.0, "Ketu": 165.0}, 255.0),
    ({"Sun": 45.0, "Moon": 255.0, "Mars": 135.0, "Mercury": 45.0, "Jupiter": 165.0, "Venus": 285.0,
      "Saturn": 15.0, "Rahu": 135.0, "Ketu": 285.0}, 285.0),
    ({"Sun": 105.0, "Moon": 225.0, "Mars": 255.0, "Mercury": 75.0, "Jupiter": 105.0, "Venus": 105.0,
      "Saturn": 75.0, "Rahu": 75.0, "Ketu": 195.0}, 345.0),
    ({"Sun": 80.0, "Moon": 70.0, "Mars": 10.0, "Mercury": 75.0, "Jupiter": 200.0, "Venus": 100.0,
      "Saturn": 300.0, "Rahu": 20.0, "Ketu": 200.0}, 195.0),
]

rows = []
for k in range(500 + len(CRAFTED)):
    if k < 500:
        pl = chart(k)
        asc = lonv()
    else:
        pl, asc = CRAFTED[k - 500]
    kw = {}
    if k % 3 == 1:
        kw["planetary_states"] = states_for(pl)
    if k % 11 == 5:
        kw["external_charts"] = {"D9": {p: lonv() for p in pl}, "D2": {}}
    if k % 13 == 4:
        kw["all_bodies"] = dict(pl, Gulika=lonv())
    if k % 17 == 9:
        kw["special_lagnas"] = {"HL": lonv()}
        kw["arudhas"] = {"AL": lonv()}
        kw["chart_type"] = "D9"
    v = ye.YogaVerifier()
    ctx = capture_ctx(v, pl, asc, **kw)
    row = {"planets": enc(pl), "asc": enc(asc),
           "kw": {"map": [[a, enc(b)] for a, b in kw.items()]}, "ctx": enc(ctx)}
    row["s1"] = {
        "bhadra": err(lambda: v._check_bhadra(ctx)),
        "hamsa": err(lambda: v._check_hamsa(ctx)),
        "malavya": err(lambda: v._check_malavya(ctx)),
        "sasa": err(lambda: v._check_sasa(ctx)),
        "ruchaka": err(lambda: v._check_ruchaka(ctx)),
        "maha": [err(lambda: v._check_mahapurusha(p, ctx)) for p in MAHA],
        "occupied": err(lambda: v._get_occupied_houses(ctx)),
        "sankhya": [err(lambda: v._check_nabhasa_sankhya(n, ctx)) for n in NAMES],
        "ashraya": [err(lambda: v._check_nabhasa_ashraya(n, ctx)) for n in NAMES],
        "dala": [err(lambda: v._check_nabhasa_dala(n, ctx)) for n in NAMES],
        "akriti": [err(lambda: v._check_nabhasa_akriti(n, ctx)) for n in NAMES],
        "strong": [err(lambda: v._is_strong(p, ctx)) for p in PLANETS + ["Pluto"]],
        "retro": [err(lambda: v._is_retrograde(p, ctx)) for p in PLANETS + ["Pluto"]],
        "combust": [err(lambda: v._is_combust(p, ctx)) for p in PLANETS + ["Pluto"]],
        "weak": [err(lambda: v._is_weak(p, ctx)) for p in PLANETS + ["Pluto"]],
        "dignity": [err(lambda: v._get_dignity(p, pl.get(p, 10.0), ctx)) for p in PLANETS],
        "format": [err(lambda: v._format_result(d, ctx, s)) for d, s in [
            ({"name": "A"}, None), ({"name": "B", "system": "Jaimini", "rule": "r",
                                     "cancellation_rules": ["x"], "strength_conditions": []}, {"score": 1}),
            ({}, {}), ({"description": "d"}, True)]],
    }
    row["s2"] = {n: err(lambda: getattr(v, "_check_" + n)(ctx)) for n in S2}
    row["s3"] = {
        "pariv": [err(lambda: v._check_parivartana(n, ctx)) for n in PARIV],
        "benefic": [err(lambda: v._has_benefic_in_house(h, ctx)) for h in range(0, 14)],
        "safe": [err(lambda: v._is_house_safe(h, ctx)) for h in range(0, 14)],
    }
    row["s4"] = {
        "adj": [err(lambda: v._check_adj(c, o, e, ctx)) for c, o, e in ADJ],
        "al": err(lambda: v._get_arudha_lagna(ctx)),
    }
    row["s6"] = {n: err(lambda: getattr(v, "_check_" + n)(ctx)) for n in S6}
    row["s6"]["count"] = err(lambda: v._count_occupied_signs(ctx))
    row["s5"] = {n: err(lambda: getattr(v, "_check_" + n)(ctx)) for n in S5}
    row["s5x"] = {
        "adjSub": [err(lambda: v._check_adj_with_subset(c, o, e, ctx, sub)) for c, o, e in ADJ
                   for sub in [None, [], ["Mars", "Jupiter"]]],
        "c4": [err(lambda: v._check_4_continuous_houses(ctx, h)) for h in range(-1, 14)],
        "c7": [err(lambda: v._check_7_consecutive_houses(ctx, h)) for h in range(-1, 14)],
    }
    rows.append(row)

with gzip.open(OUT, "wt") as fh:
    json.dump({"s6": S6, "s5": S5, "adj": [list(a) for a in ADJ], "pariv": PARIV, "s2": S2, "names": NAMES, "maha": MAHA, "planets": PLANETS + ["Pluto"], "rows": rows}, fh)
print(OUT, os.path.getsize(OUT))
