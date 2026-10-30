"""Golden fixtures for the smaller astrology modules ported after the yoga
engine (Jaimini yogas onward), one section per module.

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_layer9_goldens.py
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
                   "test", "fixtures", "astrology", "layer9_goldens.json.gz")
rng = random.Random(20261030)
PLANETS = ["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Rahu", "Ketu"]


def enc(v):
    if isinstance(v, int) and not isinstance(v, bool) and not -2**63 <= v < 2**63:
        return {"bigint": str(v)}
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
    if isinstance(v, datetime.datetime):
        off = v.utcoffset()
        return {"dt": [v.year, v.month, v.day, v.hour, v.minute, v.second, v.microsecond,
                       None if off is None else off // datetime.timedelta(microseconds=1),
                       None if v.tzinfo is None else v.tzname()]}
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


def dob(k):
    if k % 11 == 0:
        d = datetime.datetime(rng.choice([1904, 1960, 2000, 2024]), 2, 29,
                              rng.randint(0, 23), rng.randint(0, 59), rng.randint(0, 59))
    elif k % 11 == 1:
        d = datetime.datetime(rng.randint(1800, 2100), rng.choice([1, 3, 5, 7, 8, 10, 12]), 31,
                              rng.randint(0, 23), rng.randint(0, 59))
    else:
        d = datetime.datetime(rng.randint(1800, 2100), rng.randint(1, 12), rng.randint(1, 28),
                              rng.randint(0, 23), rng.randint(0, 59), rng.randint(0, 59),
                              rng.randint(0, 999999))
    if k % 7 == 3:
        d = d.replace(tzinfo=datetime.timezone(datetime.timedelta(minutes=rng.choice([330, -300, 0, 345]))))
    return d


# --- astrology/dasha/engine.py ---------------------------------------------
def sec_dasha_engine():
    from astrology.dasha import engine as de
    rows = []
    for k in range(160):
        pl = planets()
        if k % 9 == 4:
            pl["Moon"] = rng.choice([0.0, 359.99999999999994, 13.333333333333334, 26.666666666666668,
                                     359.9999999999, 3.3333333333333335])
        asc = lonv()
        bd = {"planets": pl, "ascendant": asc, "date": dob(k)}
        if k % 2:
            bd["ascendant_degree"] = asc if k % 4 == 1 else rng.uniform(0, 30)
        if k % 5 == 2:
            bd["gender"] = ["Male", "Female"][k % 2]
        moon, sun, asc_s = pl["Moon"], pl["Sun"], int(asc / 30)
        bb = {p: [rng.randint(0, 8) for _ in range(12)] for p in PLANETS[:7] if rng.random() < 0.8}
        if k % 3 == 0:
            bb["Moon"] = [4] * 11
        ly = {p: rng.choice([0.0, -1.0, rng.uniform(0, 20), 7]) for p in PLANETS if rng.random() < 0.7}
        d = bd["date"]
        r = {"pl": enc(pl), "asc": enc(asc), "date": enc(d),
             "ad": enc(bd.get("ascendant_degree")), "gender": bd.get("gender"),
             "bb": enc(bb), "ly": enc(ly)}
        sa = (rng.randint(0, 3), rng.randint(0, 14), rng.choice([rng.uniform(0, 40), 3, 0.0]))
        r["sub_args"] = enc(list(sa))
        r["sub"] = err(lambda: de.subtract_period(d, *sa))
        r["bal"] = err(lambda: de.get_dasha_balance(moon, d))
        r["vim"] = err(lambda: de.generate_vimsottari_sequence(bd, depth=5 if k < 2 else (k % 3) + 1))
        r["yog_bal"] = err(lambda: de.get_yogini_balance(moon, d))
        r["yog"] = err(lambda: de.generate_yogini_sequence(bd, depth=(k % 3) + 1))
        r["chara"] = err(lambda: de.get_chara_dasha_sequence(bd, depth=(k % 3) + 1))
        r["nar"] = err(lambda: de.calculate_narayana_dasha(asc_s, pl))
        r["drig"] = err(lambda: de.calculate_drig_dasha(asc_s, pl))
        r["shoola"] = err(lambda: de.calculate_shoola_dasha(asc_s, pl))
        r["kcd"] = err(lambda: de.calculate_kaala_chakra_dasha(moon))
        r["cond"] = err(lambda: de.check_condition_dashas(bd, pl, asc_s, sun, moon))
        r["sthira0"] = err(lambda: de.get_sthira_dasha(bd))
        r["nav"] = err(lambda: de.calculate_navamsha_dasha(asc, pl))
        r["mand"] = err(lambda: de.calculate_mandooka_dasha(asc_s, pl))
        for name in ["ashtottari", "shodashottari", "dwisaptati", "dwadashottari", "shat_trimshat",
                     "panchottari", "shatabdika", "chaturashiti", "shastihayani", "saptashiti",
                     "sthira", "kendra", "karaka", "yogardha", "naisargika", "panchasvara",
                     "sandhya", "trikona", "tara", "shishu", "chakra"]:
            r[name] = err(lambda: getattr(de, f"calculate_{name}_dasha")(bd))
        r["avd"] = err(lambda: de.calculate_ashtakavarga_dasha(bd, bb))
        r["ayur"] = err(lambda: de.calculate_ayur_dasha(bd, ly))
        pa = rng.choice([12.0, 7, 0.5, rng.uniform(0, 30)])
        r["pa"] = enc(pa)
        r["pachaka"] = err(lambda: de.calculate_pachaka_dasha(pa))
        rows.append(r)
    sign_rows = []
    for k in range(400):
        pl = chart9(k)
        s = rng.randint(0, 11)
        occ = {}
        for p, lon in pl.items():
            occ.setdefault(int(lon / 30), []).append(p)
        sign_rows.append({"pl": enc(pl), "s": s,
                          "score": [err(lambda: de.get_planet_strength_score(p, pl, occ)) for p in PLANETS],
                          "lord": err(lambda: de.get_stronger_lord_sign(s, pl, occ)),
                          "cy": err(lambda: de.calculate_chara_years(s, pl, occ)),
                          "np": err(lambda: de.get_narayana_period(s, pl)),
                          "ra": err(lambda: de.get_rashi_aspects(s))})
    OUTD["dasha_engine"] = {"rows": rows, "sign_rows": sign_rows}


# --- tajika/patyayini.py, tajika/sahams.py ---------------------------------
def sec_tajika_small():
    from astrology.tajika import patyayini as tp
    from astrology.tajika import sahams as ts
    rows = []
    for k in range(400):
        pl = planets()
        if k % 50 == 7:
            for p in pl:
                pl[p] = float(rng.randint(0, 11) * 30)
        asc = lonv() if k % 50 != 7 else 60.0
        if k % 13 == 5:
            del pl[rng.choice(PLANETS[:7])]
        rows.append({"pl": enc(pl), "asc": enc(asc), "out": err(lambda: tp.calculate_patyayini_dasha(pl, asc))})
    OUTD["tajika_small"] = {"rows": rows, "sahams": enc(ts.SAHAMS)}


# --- divination/numerology.py, nadi_systems/core.py ------------------------
def sec_numerology_nadi_core():
    from astrology.divination import numerology as nu
    from astrology.nadi_systems import core as nc
    alphabet = list("abcdefghijklmnopqrstuvwxyzKTDNSHāīūṛṭḍṇṅñśṣ ÄÖÜÉ-'") + ["İ", "ẞ", "Σ", "kṣ", "ksh"]
    words = ["Rama", "Krishna", "Katapayadi", "Bhadrakali", "Gopi bhagya madhuvrata", "", "aeiou",
             "xyz", "Shrinivasa", "Ṭhakura", "Dhanya", "Jnana", "TaDaNa", "SShh", "ksha" * 40]
    for _ in range(500):
        words.append("".join(rng.choice(alphabet) for _ in range(rng.randint(0, 30))))
    nums = [{"in": w, "enc": err(lambda: nu.katapayadi_encode(w)), "num": err(lambda: nu.get_katapayadi_number(w))}
            for w in words]
    ns = nc.NadiSystem()
    amsa = []
    for _ in range(1500):
        lon = rng.choice([lonv(), rng.uniform(-30, 400), rng.randint(0, 1800) * 0.2,
                          29.999999999999996, 0.19999999999999998])
        st = rng.choice(["Movable", "Fixed", "Dual", "Other"])
        amsa.append({"lon": enc(lon), "st": st, "out": err(lambda: ns.calculate_nadi_amsa(lon, st))})
    OUTD["numerology_nadi_core"] = {"nums": nums, "amsa": amsa}


SECTIONS = [sec_jaimini_yogas, sec_jaimini_strength_longevity, sec_dasha_engine,
            sec_tajika_small, sec_numerology_nadi_core]
for s in SECTIONS:
    s()
with gzip.open(OUT, "wt") as fh:
    json.dump(OUTD, fh)
print(OUT, os.path.getsize(OUT))
