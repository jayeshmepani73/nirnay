"""Golden fixtures for astrology/dasha_transit_integration.py,
astrology/doshas/engine.py, astrology/horoscope/varga_deities.py,
astrology/horoscope/vastu_math.py, astrology/ashtakavarga/engine.py,
astrology/horoscope/relationships.py, astrology/strengths/combustion.py,
astrology/horoscope/horoscope.py, astrology/planetary_status.py and
astrology/rashmi/engine.py (no kernel
needed).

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
from astrology.ashtakavarga import engine as ashtaka  # noqa: E402
from astrology.horoscope import horoscope as hs  # noqa: E402
from astrology.horoscope import relationships as rel  # noqa: E402
from astrology.horoscope import varga_deities  # noqa: E402
from astrology.rashmi import engine as rashmi  # noqa: E402
from astrology import planetary_status as pstat  # noqa: E402
from astrology.strengths import combustion  # noqa: E402
from astrology.horoscope.vastu_math import AyadiShadvargaEngine  # noqa: E402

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

MANGAL_OPTS = [None, {}, {"mangal_scheme": "B"}, {"mangal_scheme": "A", "mangal_refs": "lagna_moon"},
               {"mangal_refs": "lagna_moon_venus"}, {"mangal_scheme": "B", "mangal_refs": "lagna_moon_venus"},
               {"mangal_refs": "other"}]
PITRA_OPTS = [None, {"pitra_dosha_mode": "jp_8_34"}, {"pitra_dosha_mode": "bphs_pitrishapa"},
              {"pitra_dosha_mode": "db"}, {"pitra_dosha_mode": "db", "allow_unsourced_rules": True},
              {"pitra_dosha_mode": "db", "allow_unsourced_rules": 0}, {"pitra_dosha_mode": "bogus"}]
dosha_option_cases = []
for i in range(2000):
    planets = {p: moon_lon() if rng.random() < 0.03 else lon() for p in PLANETS}
    asc = moon_lon()
    k = rng.random()
    if k < 0.25:
        # Sun debilitated in the 5th in a Saturn navamsa, malefics in the 4th and 6th.
        asc = 60.0 + rng.random() * 30
        planets["Sun"] = rng.choice([190.0, 193.3, 196.6, 196.7, 189.9, 185.0])
        planets[rng.choice(["Mars", "Saturn", "Rahu"])] = 150.0 + rng.random() * 30
        planets[rng.choice(["Mars", "Saturn", "Ketu"])] = 210.0 + rng.random() * 30
    elif k < 0.5:
        # Malefic in the 9th, 5th lord with Saturn, Mandi in a trine.
        a = rng.randint(0, 11)
        asc = a * 30 + rng.random() * 30
        planets[rng.choice(["Sun", "Mars", "Rahu", "Ketu", "Saturn"])] = ((a + 8) % 12) * 30 + rng.random() * 30
        lords = ["Mars", "Venus", "Mercury", "Moon", "Sun", "Mercury", "Venus", "Mars",
                 "Jupiter", "Saturn", "Saturn", "Jupiter"]
        l5 = lords[(a + 4) % 12]
        if l5 != "Saturn":
            planets[l5] = planets["Saturn"] - planets["Saturn"] % 30 + rng.random() * 29.9
    elif k < 0.6:
        planets["Jupiter"] = planets["Mars"]
    if rng.random() < 0.03:
        del planets[rng.choice(PLANETS)]
    trine = ((int(asc / 30) if math.isfinite(asc) else 0) + rng.choice([0, 4, 8])) % 12
    mandi = rng.choice([None, lon(), trine * 30 + 1.5])
    mo = MANGAL_OPTS[i % len(MANGAL_OPTS)]
    po = PITRA_OPTS[i % len(PITRA_OPTS)]
    dosha_option_cases.append({
        "planets": enc(planets), "asc": enc(asc), "mandi": enc(mandi),
        "mo": mo, "po": po,
        "mangal": err(lambda: doshas.check_mangal_dosha(planets, asc, mo)),
        "pitra": err(lambda: doshas.check_pitra_dosha(planets, asc, mandi, po)),
    })

VARGAS = [1, 2, 3, 4, 5, 7, 9, 10, 12, 16, 20, 24, 27, 30, 40, 45, 60, 0, 81]
varga_cases = []
for i in range(4000):
    v = VARGAS[i % len(VARGAS)]
    r = rng.random()
    if r < 0.3:
        # Division boundaries, where float rounding decides the part.
        n = rng.choice([2, 3, 4, 7, 9, 10, 12, 16, 20, 24, 27, 40, 45, 60])
        k = rng.randint(0, n)
        x = rng.randint(0, 11) * 30 + k * (30 / n)
        x = rng.choice([x, math.nextafter(x, -math.inf), math.nextafter(x, math.inf)])
    elif r < 0.35:
        x = rng.choice([5, 10, 12, 18, 20, 25]) + 30 * rng.randint(0, 11) + rng.choice([0, 0.0, -1e-12, 1e-12])
    else:
        x = moon_lon()
    varga_cases.append({"v": v, "lon": enc(x),
                        "deity": err(lambda: varga_deities.get_varga_deity(v, x))})
all_cases = []
for i in range(60):
    planets = {p: moon_lon() for p in PLANETS if rng.random() > 0.2}
    asc = moon_lon()
    all_cases.append({"planets": enc(planets), "asc": enc(asc),
                      "report": err(lambda: varga_deities.calculate_all_varga_deities(planets, asc))})

def dim():
    r = rng.random()
    if r < 0.25:
        return rng.randint(0, 60)
    if r < 0.5:
        # Near the 9-digit rounding edge of the products.
        return rng.randint(1, 600) / rng.choice([8, 9, 3, 6, 16, 18, 24, 36]) + rng.choice([0.0, 4e-10, -4e-10, 6e-10, -6e-10, 5e-10])
    if r < 0.55:
        return rng.choice([-7, -3.25, 0.0, -0.0, 1e17, 3e19, -2e20, 1e300, math.inf, -math.inf, math.nan])
    return rng.uniform(0, 80)


vastu = AyadiShadvargaEngine()
vastu_cases = []
for i in range(3000):
    l, b, h = dim(), dim(), dim()
    vastu_cases.append({"l": enc(l), "b": enc(b), "h": enc(h),
                        "full": err(lambda: vastu.calculate_full_shadvarga(l, b, h))})

AV_NAMES = ["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Rahu", "Ketu"]


def av_lon():
    r = rng.random()
    if r < 0.04:
        return rng.choice([360, 400.5, -15.0, -45, 719.99])
    return lon()


av_cases = []
for i in range(1500):
    planets = {p: av_lon() for p in AV_NAMES if rng.random() > 0.1}
    asc = av_lon()
    target = rng.choice(AV_NAMES[:7] + ["Rahu", "Ascendant"])
    case = {"planets": enc(planets), "asc": enc(asc), "p": target,
            "bav": err(lambda: ashtaka.calculate_bav(target, planets, asc)),
            "sav": err(lambda: ashtaka.calculate_sav(planets, asc)),
            "pav": err(lambda: ashtaka.calculate_prastara_ashtakavarga(target, planets, asc))}
    bav = ashtaka.calculate_bav(target, planets, asc)
    case["pinda"] = err(lambda: ashtaka.calculate_shodhya_pinda(target, bav, planets, asc))
    av_cases.append(case)
kakshya_cases = []
for i in range(800):
    r = rng.random()
    if r < 0.3:
        d = rng.randint(-40, 40) * 3.75
        d = rng.choice([d, math.nextafter(d, -math.inf), math.nextafter(d, math.inf)])
    elif r < 0.33:
        d = rng.choice([0, 7, 30, -1, -29, -31, math.nan, math.inf, -math.inf])
    else:
        d = rng.uniform(-35, 35)
    kakshya_cases.append({"d": enc(d), "lord": err(lambda: ashtaka.get_kakshya_lord(d))})

REL_NAMES = AV_NAMES + ["Ascendant", "Uranus", ""]
rel_cases = []
for i in range(2000):
    p1, p2 = rng.choice(REL_NAMES), rng.choice(REL_NAMES)
    planets = {p: av_lon() for p in AV_NAMES if rng.random() > 0.1}
    rel_cases.append({"p1": p1, "p2": p2, "planets": enc(planets),
                      "perm": err(lambda: rel.permanent_relation(p1, p2)),
                      "temp": err(lambda: rel.temporary_relation(p1, p2, planets)),
                      "comp": err(lambda: rel.compound_relation(p1, p2, planets)),
                      "view": err(lambda: rel.get_planetary_relationship(p1, p2)),
                      "own": err(lambda: rel.own_signs_of(p1))})
sign_cases = []
for i in range(600):
    x = av_lon() if rng.random() > 0.05 else rng.choice([math.nan, math.inf, -0.0, -1e-300, 359.99999999999994])
    sign_cases.append({"x": enc(x), "s": err(lambda: rel.sign_index(x))})

comb_cases = []
for i in range(2500):
    planets = {p: av_lon() for p in AV_NAMES if rng.random() > 0.08}
    sun = planets.get("Sun", 0.0)
    for p in list(planets):
        if p != "Sun" and rng.random() < 0.3:
            # Separations right at the orb.
            o = combustion.COMBUSTION_ORBS.get(p, 10.0)
            x = sun + rng.choice([o, -o, 12.0, 8.0])
            planets[p] = rng.choice([x, math.nextafter(x, -math.inf), math.nextafter(x, math.inf)])
    retro = rng.choice([None, {}, {p: rng.random() < 0.5 for p in AV_NAMES if rng.random() < 0.7}])
    p = rng.choice(REL_NAMES)
    pl, sl = planets.get(p, av_lon()), av_lon()
    r = rng.random() < 0.5
    comb_cases.append({"planets": enc(planets), "retro": enc(retro), "p": p, "pl": enc(pl), "sl": enc(sl), "r": r,
                       "one": err(lambda: combustion.is_combust(p, pl, sl, r)),
                       "simple": err(lambda: combustion.check_combustion_simple(p, pl, sl)),
                       "orb": err(lambda: combustion.get_combustion_orb(p, r)),
                       "all": err(lambda: combustion.get_all_combust_planets(planets, retro))})

NAMES = ["User", "", "Ramesh Kumar", "jayesh mepani", "A B C", "Zoë Ångström", "ßtraße", "ﬁnn", "ıi", "Ψυχή", "123 !?", "x" * 40]
TITHIS = ["Pratipada", "Dwitiya", "Tritiya", "Chaturthi", "Panchami", "Shashti", "Saptami", "Ashtami", "Navami", "Dashami",
          "Ekadashi", "Dwadashi", "Trayodashi", "Chaturdashi", "Purnima", "Amavasya", "Nanda", "Bhadra", "Jaya", "Rikta",
          "Purna", "Unknown", ""]
VARAS = ["Ravivara", "Somavara", "Mangalvara", "Mangalavara", "Budhavara", "Guruvara", "Shukravara", "Shanivara", "X"]
YOGAS = ["Vishkumbha", "Priti", "Atiganda", "Shula", "Ganda", "Vyaghata", "Vajra", "Vyatipata", "Parigha", "Vaidhriti", "Siddhi", ""]
KARANAS = ["Bava", "Balava", "Vishti", "Shakuni", "Chatushpada", "Naga", "Kimstughna", "Taitila", ""]


def maybe(d, key, val):
    if rng.random() > 0.1:
        d[key] = val


hs_cases = []
for i in range(2500):
    sig = rng.randint(-2, 13) if rng.random() < 0.1 else rng.randint(0, 11)
    nak = rng.randint(-3, 28) if rng.random() < 0.1 else rng.randint(0, 26)
    pada = rng.randint(-1, 5)
    ml = moon_lon() if rng.random() > 0.1 else rng.choice([285, 270, 299, 284.99999999999994, 285.0])
    lag = rng.randint(-1, 12) if rng.random() < 0.05 else rng.randint(0, 11)
    bd = rng.choice([None, (), (rng.randint(1, 31), rng.randint(1, 12), rng.randint(1900, 2100)),
                     (rng.randint(0, 99), rng.randint(0, 99), rng.randint(0, 9999))])
    name = rng.choice(NAMES)
    pd = {}
    t = {}
    maybe(t, "name", rng.choice(TITHIS))
    maybe(t, "index", rng.randint(1, 30))
    maybe(pd, "Tithi", t)
    for key, vals in (("Vara", VARAS), ("Yoga", YOGAS), ("Karana", KARANAS)):
        x = {}
        maybe(x, "name", rng.choice(vals))
        maybe(pd, key, x)
    nk = {}
    maybe(nk, "name", rng.choice(["Ashwini", "Rohini", ""]))
    maybe(nk, "lord", rng.choice(["Ketu", "Moon", None, 3]))
    maybe(pd, "Nakshatra", nk)
    piles = [rng.randint(0, 108) for _ in range(2)]
    piles.append(108 - sum(piles) if rng.random() > 0.1 else rng.randint(0, 50))
    nn = rng.choice([rng.randint(-2, 110), rng.uniform(0, 110), math.nan])
    pidx = nak if rng.random() < 0.5 else rng.randint(0, 12)
    method = rng.choice(["nakshatra", "house"])
    hs_cases.append({
        "ml": enc(ml), "sig": sig, "nak": nak, "pada": pada, "lag": lag, "bd": enc(bd), "name": name,
        "pd": enc(pd), "piles": piles, "nn": enc(nn), "pidx": pidx, "method": method,
        "avk": err(lambda: hs.calculate_avkahada_chakra(ml, sig, nak, pada)),
        "paya": err(lambda: hs.get_paya(pidx, method)),
        "ghatak": err(lambda: hs.get_ghatak_details(sig)),
        "fav": err(lambda: hs.get_favourable_points(lag, sig, name, bd)),
        "pred": err(lambda: hs.get_panchanga_predictions(pd)),
        "ashta": err(lambda: hs.generate_ashtamangala_number(*piles)),
        "nav": err(lambda: hs.calculate_navamsa_prasna_degree(nn)),
    })

ps_cases = []
for i in range(2500):
    chart = {p: av_lon() for p in AV_NAMES + ["Ascendant", "Uranus"] if rng.random() > 0.12}
    natal = rng.choice([None, {}, {p: {k: v for k, v in (("is_retrograde", rng.choice([True, False, 0, 1, None, "", "x"])),
                                                         ("speed", rng.uniform(-1, 1)), ("is_stationary", rng.random() < 0.1))
                                       if rng.random() > 0.3}
                                   for p in chart if rng.random() > 0.2}])
    p = rng.choice(AV_NAMES + ["Ascendant", "Uranus", ""])
    lonp = chart.get(p, av_lon())
    states = pstat.build_chart_planetary_states(chart, natal) if rng.random() < 0.7 else rng.choice([None, {}])
    d1 = rng.choice([None, {}, {q: moon_lon() for q in AV_NAMES if rng.random() > 0.2}])
    d9 = rng.choice([None, {}, {q: moon_lon() for q in AV_NAMES if rng.random() > 0.2}])
    if d1 and d9 and p in d1 and p in d9 and rng.random() < 0.5:
        d9[p] = d1[p]
    for d in (d1, d9):
        if d:
            for q in d:
                d[q] = float(d[q])
    ps_cases.append({"chart": enc(chart), "natal": enc(natal), "p": p, "lon": enc(lonp), "states": enc(states),
                     "d1": enc(d1), "d9": enc(d9),
                     "build": err(lambda: pstat.build_chart_planetary_states(chart, natal)),
                     "dig": err(lambda: pstat.get_sign_dignity(p, lonp)),
                     "status": err(lambda: pstat.get_planet_status(p, lonp, states, d1, d9))})

rashmi_cases = []
for i in range(1500):
    chart = {p: av_lon() for p in AV_NAMES if rng.random() > 0.02}
    for p in list(chart):
        if rng.random() < 0.15 and p in rashmi.EXALTATION_SIGNS and p in rashmi.DEEP_EXALTATION:
            # Deep exaltation / debilitation points and sign cusps.
            x = rashmi.EXALTATION_SIGNS[p] * 30.0 + rashmi.DEEP_EXALTATION[p] + rng.choice([0.0, 180.0, -180.0])
            chart[p] = rng.choice([x, math.nextafter(x, -math.inf), math.nextafter(x, math.inf), float(rng.randint(0, 11) * 30)])
    if rng.random() < 0.05:
        chart["Moon"], chart["Sun"] = rng.choice([(190, 10), (10, 190), (100, 280)])
    states = rng.choice([None, {}, {p: {"is_retrograde": rng.choice([True, False, 0, 1, None])} for p in chart if rng.random() > 0.3}])
    rashmi_cases.append({"chart": enc(chart), "states": enc(states),
                         "r": err(lambda: rashmi.calculate_rashmi_systems(chart, states))})

commit = subprocess.run(["git", "rev-parse", "HEAD"], capture_output=True, text=True,
                        check=True).stdout.strip()
with gzip.open(OUT, "wt", encoding="utf-8") as fh:
    json.dump({"astrology_commit": commit, "cases": {"dti": cases, "doshas": dosha_cases, "dosha_options": dosha_option_cases,
                                                   "varga": varga_cases, "varga_all": all_cases,
                                                   "vastu": vastu_cases,
                                                   "ashtaka": av_cases, "kakshya": kakshya_cases,
                                                   "rel": rel_cases, "sign_index": sign_cases,
                                                   "combustion": comb_cases,
                                                   "horoscope": hs_cases,
                                                   "planetary_status": ps_cases,
                                                   "rashmi": rashmi_cases}}, fh,
              separators=(",", ":"))
print(len(cases), "cases from astrology", commit)
