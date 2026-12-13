"""Golden fixtures for constants.py, utils.py, horoscope/divisional.py,
horoscope/aspects.py and knowledge/* (no ephemeris needed).

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_layer2_goldens.py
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
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.chdir(os.path.abspath(ASTRO))

from astrology import constants, utils  # noqa: E402
from astrology.horoscope import aspects, divisional  # noqa: E402
import py_to_dart_data as g  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "layer2_goldens.json.gz")
rng = random.Random(20261021)


def enc(v):
    if isinstance(v, constants.LalKitabRemedy):
        return enc(v.to_dict())
    if isinstance(v, (set, frozenset)):
        return {"set": sorted((enc(x) for x in v), key=lambda x: json.dumps(x, sort_keys=True))}
    if isinstance(v, (list, tuple)):
        return [enc(x) for x in v]
    if isinstance(v, dict):
        return {"map": [[enc(k), enc(x)] for k, x in v.items()]}
    if v is None or isinstance(v, (bool, int, str)):
        return v
    if isinstance(v, float):
        return {"f": repr(v)}
    if isinstance(v, datetime.datetime):
        off = v.utcoffset()
        return {"dt": [v.year, v.month, v.day, v.hour, v.minute, v.second, v.microsecond,
                       None if off is None else off // datetime.timedelta(microseconds=1),
                       None if v.tzinfo is None else v.tzname()]}
    raise TypeError(type(v))


def floats(n, lo, hi):
    vals = [0.0, -0.0, 1e-300, -1e-300, 5e-324, 359.99999999999994, 360.0, -360.0, 720.0,
            -1e-15, 1e-15, 29.999999999999996, 30.0, 0.5, 1.5, 2.5, -0.5, -2.5, 12.0, 180.0,
            -180.0, 1e16, 1e22, 123456.789, 0.1, 0.2, 0.3, 1 / 3, 2 / 3, 3.141592653589793,
            1e-5, 1e-4, 9.5, 10.5, 0.125, 0.375, 2.675, 1.005, 3.3333333333333335,
            13.333333333333334, 6.666666666666667, 0.4]
    vals += [rng.uniform(lo, hi) for _ in range(n)]
    vals += [k * 30 / 9 + e for k in range(108) for e in (0.0, 1e-13)][::7]
    return vals


def err(fn):
    try:
        return enc(fn())
    except (Exception, SystemExit) as e:  # noqa: BLE001
        return {"error": type(e).__name__}


G = {}
GRAHAS = ["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Rahu", "Ketu"]


def lon():
    r = rng.random()
    if r < 0.1:
        return float(rng.randint(0, 11) * 30)
    if r < 0.15:
        return rng.randint(0, 11) * 30 + 29.999999999999996
    if r < 0.2:
        return rng.choice([0.0, 359.99999999999994, 13.333333333333334, 26.666666666666668])
    return rng.uniform(0, 360)


def chart(drop=0.0, extra=False):
    names = list(GRAHAS)
    if rng.random() < 0.3:
        rng.shuffle(names)
    p = {n: lon() for n in names if rng.random() >= drop}
    if extra:
        p["Uranus"] = lon()
    return p


def rdate():
    return datetime.datetime(rng.randint(1800, 2100), rng.randint(1, 12), rng.randint(1, 28),
                             rng.randint(0, 23), rng.randint(0, 59), rng.randint(0, 59),
                             rng.choice([0, rng.randint(0, 999999)]))


def birth():
    return {"date": rdate(), "planets": chart(), "ascendant": lon(),
            **({"ascendant_degree": lon()} if rng.random() < 0.7 else {})}


# ---- data ------------------------------------------------------------------
data = {}
for mod in ["astrology.constants", "astrology.knowledge.planets", "astrology.knowledge.signs",
            "astrology.knowledge.houses", "astrology.knowledge.nakshatras"]:
    m = __import__(mod, fromlist=["x"])
    data[mod] = [[n, enc(getattr(m, n))] for n in g.module_data_names(mod)]
G["data"] = data

# ---- divisional --------------------------------------------------------------
lons = floats(150, -720, 720)
ns = sorted(divisional.DISPATCH) + [0, 13, 17, 100, 299, 301, -9]
G["divisional"] = [[enc(x), n, err(lambda: divisional.divisional(x, n))] for n in ns for x in lons]

# ---- aspects -------------------------------------------------------------------
NODE_MODES = ["none", "7_only", "5_7_9", "jyotistattva_full", "bogus"]
asp = []
for _ in range(300):
    p = chart(drop=0.1, extra=rng.random() < 0.2)
    asc = rng.randint(0, 11)
    h = rng.randint(1, 12)
    t = rng.choice(GRAHAS + ["Uranus"])
    a = rng.choice(GRAHAS)
    q = chart(drop=0.3)
    mo = rng.choice([8.0, 6.0, 2.5, 0.0])
    asp.append({
        "p": enc(p), "q": enc(q), "asc": asc, "h": h, "t": t, "a": a, "mo": enc(mo),
        "houses": err(lambda: aspects.get_aspects_to_house(h, asc, p)),
        "toPlanet": err(lambda: aspects.get_aspects_to_planet(t, p)),
        "mutual": err(lambda: aspects.has_mutual_aspect(a, t, p)),
        "byPlanet": err(lambda: aspects.check_aspect_by_planet(a, p, t, q)),
        "western": err(lambda: aspects.calculate_western_aspects(p, mo)),
        "wtype": err(lambda: aspects.get_western_aspect_type(rng_d, mo)) if (rng_d := rng.uniform(0, 180)) is not None else None,
        "wd": enc(rng_d),
        "nm": NODE_MODES[len(asp) % len(NODE_MODES)],
    })
    nm = asp[-1]["nm"]
    asp[-1]["housesNm"] = err(lambda: aspects.get_aspects_to_house(h, asc, p, nm))
    asp[-1]["toPlanetNm"] = err(lambda: aspects.get_aspects_to_planet(t, p, nm))
G["aspects"] = asp
G["aspects_static"] = {
    "drishti": [[pl, enc(aspects.get_graha_drishti_houses(pl))] for pl in GRAHAS + ["X"]],
    "rashi": [[s, err(lambda: aspects.get_rashi_aspects(s))] for s in range(-2, 14)],
    "drishtiModes": [[pl, m, k, err(lambda: aspects.get_graha_drishti_houses(pl, m, k))]
                     for pl in GRAHAS + ["X"] for m in NODE_MODES + [None]
                     for k in (None, True, False)],
}

# ---- utils ---------------------------------------------------------------------
u = []
SYS = ["parashari", "jaimini", "nadi", "other"]
for _ in range(400):
    p = chart(drop=0.1)
    d9 = chart(drop=0.1)
    pl = rng.choice(GRAHAS + ["Uranus"])
    p2 = rng.choice(GRAHAS)
    s = rng.randint(-1, 12)
    h = rng.randint(0, 13)
    x = lon()
    y = lon()
    orb = rng.choice([None, 5, 8.0, 0.5])
    strict = rng.random() < 0.5
    sysn = rng.choice(SYS)
    pll = {k: (None if rng.random() < 0.05 else v) for k, v in p.items()}
    u.append({
        "p": enc(p), "d9": enc(d9), "pl": pl, "p2": p2, "s": s, "h": h, "x": enc(x), "y": enc(y),
        "orb": enc(orb), "strict": strict, "sys": sysn, "pll": enc(pll),
        "rel": err(lambda: utils.get_planetary_relationship(pl, p2)),
        "node": err(lambda: utils.get_node_sign_quality_bphs(pl, s, strict)),
        "enemySign": err(lambda: utils.is_enemy_sign(pl, s)),
        "yoga": err(lambda: utils.check_yoga_condition(pl, s, h)),
        "signRel": err(lambda: utils.get_sign_relationship_for_planet(pl, s)),
        "houses": [err(lambda: f(h)) for f in [utils.check_kendra, utils.check_trikona, utils.check_panapara,
                                               utils.check_apoklima, utils.check_dusthana, utils.check_trik,
                                               utils.check_upachaya, utils.check_trishadaya, utils.check_maraka,
                                               utils.is_enemy_house, utils.check_purushartha]],
        "badhaka": err(lambda: utils.check_badhaka(h, s)),
        "signs": [err(lambda: f(s)) for f in [utils.check_chara_rashi, utils.check_sthira_rashi,
                                              utils.check_dwiswabhava_rashi, utils.get_sign_lord,
                                              utils.get_rashi_aspects]],
        "nak": err(lambda: utils.get_nakshatra(x)),
        "nakLord": err(lambda: utils.get_nakshatra_lord(x)),
        "disp": err(lambda: utils.get_dispositor(pl, p, sysn)),
        "dignity": err(lambda: utils.get_planet_dignity(pl, x)),
        "conj": err(lambda: utils.is_conjunct(pl, p2, p, orb, strict)),
        "inHouse": err(lambda: utils.get_planet_in_house(h, s, p)),
        "mt": err(lambda: utils.get_moolatrikona_status(pl, x)),
        "func": err(lambda: utils.get_functional_nature(pl, s)),
        "chain": err(lambda: utils.get_dispositor_chain(pl, p, sysn)),
        "houseLord": err(lambda: utils.get_house_lord(h, s)),
        "varg": err(lambda: utils.is_vargottama(pl, p, d9)),
        "nav": err(lambda: utils.get_navamsa_sign(x)),
        "aspBy": err(lambda: utils.check_aspect_by_planet(pl, p, p2, d9)),
        "trine": err(lambda: utils.check_nadi_trine_connection(pl, p2, p)),
        "opp": err(lambda: utils.check_nadi_opposition(pl, p2, p)),
        "tajAsp": err(lambda: utils.get_tajika_aspect(x, y)),
        "tajOrb": err(lambda: utils.check_tajika_orb(pl, x, p2, y)),
        "tajOrbDiff": err(lambda: utils.check_tajika_orb_diff(pl, p2, abs(x - y) % 30)),
        "faster": err(lambda: utils.get_faster_planet(pl, p2)),
        "ith": err(lambda: utils.check_ithasala(pl, p2, pll)),
        "esh": err(lambda: utils.check_eshapha(pl, p2, pll)),
    })
G["utils"] = u

from astrology.enums import Nakshatra  # noqa: E402
names = [n.name for n in Nakshatra] + [n.name.title() for n in Nakshatra] + ["Purva Phalguni", "xyz", ""]
G["moorthy"] = [[n, err(lambda: utils.calculate_transit_moorthy(n))] for n in names]
G["panchaka"] = []
for _ in range(300):
    a = [rng.randint(-3, 30), rng.randint(-1, 7), rng.randint(-1, 28), rng.randint(-1, 13)]
    G["panchaka"].append([a, err(lambda: utils.calculate_panchaka_dosha(*a)),
                          err(lambda: utils.calculate_dagdha_tithi(a[0], a[3])),
                          err(lambda: utils.calculate_bhadra_status(a[3]))])


def jd():
    return rng.choice([2460000.5, 2460000.25]) + rng.uniform(-3, 3)


G["viddha"] = []
G["ekadashi"] = []
for _ in range(1500):
    sr = jd()
    a = [rng.randint(1, 30), jd(), jd(), sr, sr + rng.uniform(0.98, 1.02), jd()]
    a[2] = a[1] + rng.uniform(0.7, 1.2)
    G["viddha"].append([enc(a), err(lambda: utils.determine_viddha_tithi(*a))])
    e_start = sr + rng.uniform(-1.5, 0.8)
    e_end = e_start + rng.uniform(0.75, 1.2)
    nsr = sr + rng.uniform(0.99, 1.01)
    kw = {}
    for k in ["previous_sunrise_jd", "dvadashi_end_jd", "third_sunrise_jd", "dashami_start_jd"]:
        if rng.random() < 0.6:
            kw[k] = {"previous_sunrise_jd": sr - rng.uniform(0.99, 1.01),
                     "dvadashi_end_jd": e_end + rng.uniform(0.75, 1.2),
                     "third_sunrise_jd": nsr + rng.uniform(0.99, 1.01),
                     "dashami_start_jd": e_start - rng.uniform(0.75, 1.2)}[k]
    if rng.random() < 0.5:
        kw["following_paksha_end_vriddhi"] = rng.choice([True, False, None])
    pos = [e_start, e_end, e_start + rng.uniform(-0.3, 0.3), e_end, sr, nsr]
    trad = rng.choice(["Vaishnava", "Smarta", "Other"])
    G["ekadashi"].append([enc(pos), trad, [[k, enc(v)] for k, v in kw.items()],
                          err(lambda: utils.determine_ekadashi(*pos, tradition=trad, **kw))])

from astrology.panchanga.kala_nirnaya import KalaNirnayaEngine  # noqa: E402
G["punya"] = []
for name in list(KalaNirnayaEngine.SANKRANTI_PUNYA_KAAL) + ["Unknown"]:
    for _ in range(20):
        sr = jd()
        a = [name, sr + rng.uniform(-1, 1.5), sr, sr + rng.uniform(0.4, 0.6)]
        G["punya"].append([enc(a), err(lambda: utils.calculate_punya_kaal(*a))])
G["abhijit"] = []
for _ in range(300):
    sr = rng.uniform(4, 7)
    a = [sr, sr + rng.uniform(10, 14), rng.randint(0, 6), rng.uniform(10, 14)]
    G["abhijit"].append([enc(a), err(lambda: utils.calculate_abhijit_cancellation(*a))])

# ---- constants functions -----------------------------------------------------
cf = []
for i in range(80):
    bd = birth()
    p = bd["planets"]
    occ = {}
    for k, v in p.items():
        occ.setdefault(int(v / 30), []).append(k)
    s = rng.randint(0, 11)
    md = rng.choice([1, 2])
    if i < 1:
        md = 3
    sd = rdate()
    sun, moon = lon(), lon()
    ent = {"bd": enc(bd), "occ": enc(occ), "s": s, "md": md, "sd": enc(sd), "sun": enc(sun), "moon": enc(moon)}
    ent["strength"] = err(lambda: [constants.get_planet_strength_score(n, p, occ) for n in GRAHAS])
    ent["stronger"] = err(lambda: constants.get_stronger_lord_sign(s, p, occ))
    ent["charaYears"] = err(lambda: constants.calculate_chara_years(s, p, occ))
    ent["charaSub"] = err(lambda: constants.generate_chara_sub_periods(sd, s, 9.0, 1, md, p, occ))
    ent["charaSeq"] = err(lambda: constants.get_chara_dasha_sequence(bd, md))
    ent["narayanaPeriod"] = err(lambda: constants.get_narayana_period(s, p))
    ent["narayana"] = err(lambda: constants.calculate_narayana_dasha(s, p))
    ent["rashiAsp"] = err(lambda: constants.get_rashi_aspects(s))
    ent["drig"] = err(lambda: constants.calculate_drig_dasha(s, p))
    ent["shoola"] = err(lambda: constants.calculate_shoola_dasha(s, p))
    ent["kaala"] = err(lambda: constants.calculate_kaala_chakra_dasha(moon))
    ent["cond"] = err(lambda: constants.check_condition_dashas(bd, p, s, sun, moon))
    ent["sthira"] = err(lambda: constants.get_sthira_dasha(bd))
    ent["navamsha"] = err(lambda: constants.calculate_navamsha_dasha(bd["ascendant"], p))
    ent["mandooka"] = err(lambda: constants.calculate_mandooka_dasha(s, p))
    for k, fn in [("ashtottari", constants.calculate_ashtottari_dasha),
                  ("shodashottari", constants.calculate_shodashottari_dasha),
                  ("dwisaptati", constants.calculate_dwisaptati_dasha),
                  ("dwadashottari", constants.calculate_dwadashottari_dasha),
                  ("shatTrimshat", constants.calculate_shat_trimshat_dasha),
                  ("panchottari", constants.calculate_panchottari_dasha),
                  ("shatabdika", constants.calculate_shatabdika_dasha),
                  ("chaturashiti", constants.calculate_chaturashiti_dasha)]:
        ent[k] = err(lambda fn=fn: fn(bd))
    cf.append(ent)
G["constants_fns"] = cf

with gzip.GzipFile(OUT, "wb", mtime=0) as fh:
    fh.write(json.dumps(G, separators=(",", ":")).encode())
print(OUT, os.path.getsize(OUT))
