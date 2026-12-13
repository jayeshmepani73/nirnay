"""Golden fixtures for the kernel-backed astrology modules ported after the
exporters (chart generation onward), one section per module. The astrology
checkout must have data/de440.bsp, its default kernel.

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_layer10_goldens.py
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

import config  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "layer10_goldens.json.gz")
rng = random.Random(20261031)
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
    if type(v).__name__ == "Fraction":
        return enc({"frac": [v.numerator, v.denominator]})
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


def births(n):
    base = [dict(config.BIRTH),
            {"year": 1995, "month": 8, "day": 2, "hour": 21, "minute": 15, "second": 0,
             "timezone": "Asia/Kolkata", "latitude": 28.6139, "longitude": 77.2090},
            {"year": 2026, "month": 3, "day": 8, "hour": 2, "minute": 30, "second": 0,
             "timezone": "America/New_York", "latitude": 40.7128, "longitude": -74.006},
            {"year": 2026, "month": 6, "day": 21, "hour": 12, "minute": 0, "second": 0,
             "timezone": "UTC", "latitude": 78.2, "longitude": 15.6}]
    while len(base) < n:
        base.append({"year": rng.randint(1800, 2200), "month": rng.randint(1, 12), "day": rng.randint(1, 28),
                     "hour": rng.randint(0, 23), "minute": rng.randint(0, 59), "second": rng.randint(0, 59),
                     "timezone": rng.choice(["Asia/Kolkata", "UTC", "Europe/London", "Australia/Sydney"]),
                     "latitude": rng.uniform(-60, 60), "longitude": rng.uniform(-180, 180)})
    return base[:n]


OUTD = {}


# --- astrology/chart_generation.py -----------------------------------------
def sec_chart_generation():
    from astrology import chart_generation as cg
    rows = []
    for k, b in enumerate(births(8)):
        divs = rng.sample([1, 2, 3, 4, 7, 9, 10, 12, 16, 20, 24, 27, 30, 40, 45, 60], rng.randint(0, 4))
        if k == 0:
            divs = [9, 1, 60, 10]
        rows.append({"birth": enc(b), "divs": divs, "out": err(lambda: cg.generate_main_equivalent_charts(b, divs))})
    OUTD["chart_generation"] = rows


def lonv():
    r = rng.random()
    if r < 0.12:
        return float(rng.randint(0, 11) * 30)
    return rng.uniform(0, 360)


# --- astrology/satyacharya/engine.py ----------------------------------------
def sec_satyacharya():
    from astrology.satyacharya import engine as se
    from astrology.strengths.shadbala import ShadbalaCalculator
    star = []
    for k, b in enumerate(births(10)):
        pl = {p: lonv() for p in PLANETS}
        asc = lonv()
        jd = rng.uniform(2378496.5, 2524593.5)
        if k == 1:
            pl["Moon"] = rng.uniform(0, 360)
        star.append({"pl": enc(pl), "asc": enc(asc), "jd": enc(jd), "birth": enc(b),
                     "out": err(lambda: se.determine_satyacharya_birth_star(
                         pl, asc, ShadbalaCalculator(pl, asc, jd, b)))})
    pure = []
    for k in range(400):
        pl = {p: lonv() for p in PLANETS if rng.random() > 0.04}
        asc = lonv()
        st = None
        if k % 3:
            st = {p: {"is_retrograde": rng.choice([True, False, 0, 1, "", "y"])} for p in PLANETS
                  if rng.random() < 0.6}
            if k % 7 == 1:
                st = {}
        pure.append({"pl": enc(pl), "asc": enc(asc), "st": enc(st),
                     "ra": err(lambda: se.calculate_rashmi(pl, asc, st)),
                     "lg": err(lambda: se.calculate_satyacharya_longevity(pl, asc, st))})
    OUTD["satyacharya"] = {"star": star, "pure": pure}


# --- astrology/kp/engine.py --------------------------------------------------
def sec_kp_engine():
    from astrology.kp import engine as ke
    subs = []
    for k in range(3000):
        l = rng.choice([lonv(), rng.uniform(-720, 720), rng.randint(0, 26) * (360 / 27),
                        rng.randint(0, 248) * 1.4458 + rng.uniform(-1e-6, 1e-6), 359.99999999999994])
        subs.append([enc(l), err(lambda: ke.kp_sub_and_sublord(l))])
    sig = []
    for k in range(150):
        pl = {p: rng.uniform(0, 359.9) for p in PLANETS if rng.random() > 0.05}
        if k % 5 == 1:
            pl["Rahu"] = (pl.get("Sun", 10.0) + rng.uniform(-2, 2)) % 360
        cusps = sorted(rng.uniform(0, 359.9) for _ in range(12))
        hm = {p: rng.choice([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 3.0]) for p in pl}
        hs = ke.calculate_all_kp_significators(pl, cusps, hm)
        hn = rng.choice([1, 5, 12, 13, 0])
        fa = [rng.uniform(-400, 400) for _ in range(3)]
        sig.append({"pl": enc(pl), "cusps": enc(cusps), "hm": enc(hm), "hn": hn,
                    "na": err(lambda: ke.get_node_agents(pl, hm)),
                    "all": err(lambda: {str(k2): v for k2, v in hs.items()}),
                    "hs": err(lambda: ke.get_house_significators(hn, hm, pl, cusps)),
                    "ps": err(lambda: ke.get_planetary_significators(hs)),
                    "fa": enc(fa), "fo": err(lambda: ke.calculate_fortuna(*fa))})
    table = ke.generate_kp_horary_table()
    tz = datetime.timezone(datetime.timedelta(hours=5, minutes=30))
    rps = []
    for k in range(40):
        pl = {p: rng.uniform(0, 359.9) for p in PLANETS}
        if k % 3 == 0:
            pl["Rahu"] = (pl["Moon"] + rng.uniform(-3, 3)) % 360
            pl["Ketu"] = (pl["Rahu"] + 180) % 360
        asc = rng.uniform(0, 359.9)
        d = datetime.datetime(rng.randint(1950, 2050), rng.randint(1, 12), rng.randint(1, 28),
                              rng.randint(0, 23), rng.randint(0, 59), rng.randint(0, 59))
        if k % 4 != 3:
            d = d.replace(tzinfo=rng.choice([datetime.timezone.utc, tz]))
        la, lo = rng.uniform(-60, 60), rng.uniform(-180, 180)
        retro = rng.choice([None, [], ["Mars", "Saturn", "Rahu", "Ketu"], ["Moon"]])
        data = {"date": d, "latitude": la, "longitude": lo, "planets": pl, "ascendant": asc}
        rps.append({"pl": enc(pl), "asc": enc(asc), "d": enc(d), "la": enc(la), "lo": enc(lo),
                    "retro": retro,
                    "out": err(lambda: ke.calculate_kp_ruling_planets(pl, asc, d, la, lo, retro)),
                    "ker": err(lambda: ke.get_kerala_ruling_planets(data))})
    hor = []
    for k in range(10):
        seed = rng.choice([1, 249, 250, 0, rng.randint(1, 249)])
        d = datetime.datetime(rng.randint(1950, 2050), rng.randint(1, 12), rng.randint(1, 28),
                              rng.randint(0, 23), rng.randint(0, 59), rng.randint(0, 59))
        la, lo = rng.uniform(-60, 60), rng.uniform(-180, 180)
        hor.append({"seed": seed, "d": enc(d), "la": enc(la), "lo": enc(lo),
                    "out": err(lambda: ke.calculate_kp_horary_chart(seed, d, la, lo))})
    OUTD["kp_engine"] = {"subs": subs, "sig": sig, "table": enc(table), "rps": rps, "hor": hor}


# --- astrology/nadi/timing.py -----------------------------------------------
def sec_nadi_timing():
    from astrology.nadi import timing as nt
    tz = datetime.timezone(datetime.timedelta(hours=5, minutes=30))
    hits = []
    for k in range(24):
        p = rng.choice(["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn",
                        "Rahu", "Ketu", "Pluto"])
        tgt = rng.choice([rng.uniform(0, 360), rng.randint(0, 359), 359.9, 0.0])
        d = datetime.datetime(rng.randint(1950, 2050), rng.randint(1, 12), rng.randint(1, 28),
                              rng.randint(0, 23), rng.randint(0, 59), rng.randint(0, 59),
                              rng.randint(0, 999999))
        if k % 2:
            d = d.replace(tzinfo=rng.choice([datetime.timezone.utc, tz]))
        yrs = rng.choice([1, 2, 5, 0])
        hits.append({"p": p, "t": enc(tgt), "d": enc(d), "y": yrs,
                     "out": err(lambda: nt.find_next_transit_hits(p, tgt, d, yrs))})
    rep = []
    for k in range(4):
        pl = {p: rng.uniform(0, 360) for p in ["Sun", "Moon", "Jupiter"] if k != 3 or p != "Moon"}
        d = datetime.datetime(rng.randint(1950, 2050), rng.randint(1, 12), rng.randint(1, 28))
        rep.append({"pl": enc(pl), "d": enc(d), "out": err(lambda: nt.calculate_nadi_timings(pl, d))})
    OUTD["nadi_timing"] = {"hits": hits, "rep": rep}


# --- astrology/nadi_systems/sage_nadi.py ------------------------------------
def sec_sage_nadi():
    from astrology.nadi_systems.sage_nadi import SageNadi
    import astrology.nadi_systems as ns
    from astrology.nadi_systems.non_sage_nadi import NonSageNadi
    sn = SageNadi()
    nsn = NonSageNadi()
    out = []
    for k in range(300):
        pl = {p: rng.choice([rng.uniform(0, 360), rng.uniform(0, 360), rng.randint(0, 359),
                             rng.choice([0.0, 29.999999, 30.0, 359.99, 149.5, 204.2, 13.3333333333])])
              for p in PLANETS if rng.random() > 0.08}
        asc = rng.choice([rng.uniform(0, 360), rng.uniform(0, 360), 0.0, 359.99, 60.0, rng.randint(0, 359)])
        bd = {"planets": pl, "ascendant": asc}
        if k % 3 == 1:
            bd["ayanamsa_value"] = rng.choice([rng.uniform(22, 25), 24, 0.0])
        sage = rng.choice(["Atri", "Garga", "Vasistha"])
        piv = rng.choice(PLANETS)
        out.append({"bd": enc(bd), "sage": sage,
                    "gen": err(lambda: sn.calculate_generic_sage_nadi(sage, bd)),
                    "ag": err(lambda: sn.calculate_agastya_nadi(bd)),
                    "bh": err(lambda: sn.calculate_bhrigu_nadi(bd)),
                    "sp": err(lambda: sn.calculate_saptarishi_nadi(bd)),
                    "dh": err(lambda: sn.calculate_dhruva_nadi(bd)),
                    "ka": err(lambda: sn.calculate_kaushika_nadi(bd)),
                    "sh": err(lambda: sn.calculate_shuka_nadi(bd)),
                    "cn": err(lambda: nsn.calculate_chandra_kala_nadi(bd)),
                    "pn": err(lambda: nsn.calculate_planetary_nadi(piv, bd)), "piv": piv,
                    "all": err(lambda: ns.calculate_all_nadi_systems(bd))})
    OUTD["sage_nadi"] = out


# --- astrology/tajika/engine.py --------------------------------------------
def sec_tajika_engine():
    from astrology.constants import SAHAMS
    from astrology.tajika import engine as te
    tz = datetime.timezone(datetime.timedelta(hours=5, minutes=30))
    tzm = datetime.timezone(datetime.timedelta(hours=-4))

    def tlon():
        return rng.choice([rng.uniform(0, 360), rng.uniform(0, 360), rng.uniform(0, 360),
                           rng.randint(0, 359), rng.choice([0.0, 29.99, 30.0, 359.999, 3.333333333,
                                                            190.0, 20, 360.5, -5.0])])
    pure = []
    for k in range(500):
        pl = {p: tlon() for p in PLANETS if rng.random() > 0.08}
        asc = tlon()
        isd = rng.choice([True, False, 0, 1, None, "x"])
        nm = rng.choice(list(SAHAMS) + ["Nope"])
        pure.append({"pl": enc(pl), "asc": enc(asc), "isd": isd, "nm": nm,
                     "pb": err(lambda: te.calculate_panchavargiya_bala(pl, asc)),
                     "ss": err(lambda: te.calculate_sahams(pl, asc, isd)),
                     "s1": err(lambda: te.calculate_saham(nm, pl, asc, isd)),
                     "ty": err(lambda: te.calculate_tajika_yogas(pl)),
                     "hb": err(lambda: te.calculate_harsha_bala(pl, asc, isd)),
                     "yd": err(lambda: te.calculate_yogini_annual_dasha(asc))})
    rel = []
    for _ in range(300):
        a, b = rng.choice(PLANETS), rng.choice(PLANETS + ["X"])
        la, lb = tlon(), tlon()
        rel.append([a, b, enc(la), enc(lb), te.get_temporal_relationship(a, la, b, lb),
                    te.get_natural_relationship(a, b), te.get_compound_relationship(a, la, b, lb)])
    tri = []
    for k in range(200):
        nat = {p: rng.choice([rng.randint(0, 11), rng.uniform(0, 12)]) for p in
               ["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Rahu"]
               if rng.random() > 0.15}
        by = rng.randint(1900, 2030)
        cy = by + rng.randint(-3, 100)
        al = rng.choice([rng.randint(0, 11), rng.uniform(0, 12)])
        tri.append({"by": by, "cy": cy, "nat": enc(nat), "al": enc(al),
                    "out": err(lambda: te.calculate_tripataki_vedha(by, cy, nat, al)),
                    "mu": enc(te.calculate_muntha(rng.choice([al, by % 12]), cy - by))})
    vp = []
    for k in range(12):
        d = datetime.datetime(rng.randint(1950, 2030), rng.randint(1, 12), rng.randint(1, 28),
                              rng.randint(0, 23), rng.randint(0, 59), rng.randint(0, 59),
                              rng.randint(0, 999999))
        if k == 3:
            d = datetime.datetime(2000, 2, 29, 10, 0)
        if k % 5 != 4:
            d = d.replace(tzinfo=rng.choice([datetime.timezone.utc, tz, tzm]))
        bd = {"planets": {"Sun": rng.uniform(0, 360)}, "date": d}
        ty = d.year + rng.randint(0, 40)
        vp.append({"bd": enc(bd), "ty": ty, "out": err(lambda: te.calculate_varshpravesh(bd, ty))})
    yl = []
    for k in range(30):
        d = datetime.datetime(rng.randint(1950, 2030), rng.randint(1, 12), rng.randint(1, 28),
                              rng.randint(0, 23), rng.randint(0, 59), rng.randint(0, 59))
        if k % 6 != 5:
            d = d.replace(tzinfo=datetime.timezone.utc)
        vd = {"ascendant": rng.uniform(0, 360), "date": d, "latitude": rng.uniform(-55, 55),
              "longitude": rng.uniform(-180, 180),
              "planets": {p: rng.uniform(0, 360) for p in PLANETS if rng.random() > 0.05}}
        nal = rng.choice(PLANETS[:7] + [None, ""])
        ms = rng.randint(-3, 20)
        yl.append({"vd": enc(vd), "nal": nal, "ms": ms,
                   "out": err(lambda: te.determine_year_lord(vd, nal, ms))})
    OUTD["tajika_engine"] = {"pure": pure, "rel": rel, "tri": tri, "vp": vp, "yl": yl}


# --- astrology/lalkitab/engine.py -------------------------------------------
def sec_lalkitab_engine():
    from astrology.lalkitab import engine as le
    tz = datetime.timezone(datetime.timedelta(hours=5, minutes=30))
    ch = []
    for k in range(400):
        pl = {p: rng.choice([rng.uniform(0, 360), rng.uniform(0, 360), rng.randint(0, 359), 360.0, -10.0])
              for p in PLANETS if rng.random() > 0.1}
        asc = rng.randint(-2, 13)
        pos = le.calculate_lk_chart(pl, asc)
        if k % 4 == 3:
            pos = {p: rng.choice([1, 2, 4, 7, 8, 9, 10, 2, 4]) for p in PLANETS if rng.random() > 0.4}
        if k % 9 == 5:
            pos = {p: rng.randint(7, 12) for p in PLANETS if rng.random() > 0.3}
        if k % 9 == 6:
            pos = {p: rng.randint(1, 6) for p in PLANETS if rng.random() > 0.3}
        ch.append({"pl": enc(pl), "asc": asc, "pos": pos,
                   "lk": err(lambda: le.calculate_lk_chart(pl, asc)),
                   "ap": err(lambda: le.detect_artificial_planets(pos)),
                   "bl": err(lambda: le.check_blind_horoscope(pos)),
                   "dt": err(lambda: le.check_dharmi_teva(pos)),
                   "sl": err(lambda: le.check_sleeping_planets_and_houses(pos))})
    cyc = []
    for v in [0, 1, 34, 35, 36, 69, 70, 105, -1, -36, 2, 5.5, 34.999, 35.0, 0.0, 77.25]:
        cyc.append([enc(v), err(lambda: le.calculate_lk_35_year_cycle(v))])
    for _ in range(200):
        v = rng.choice([rng.uniform(-40, 150), rng.randint(-40, 150)])
        cyc.append([enc(v), err(lambda: le.calculate_lk_35_year_cycle(v))])
    rem = [[p, le.get_remedies_for_planet(p)] for p in PLANETS + ["X", "Mercury"]]
    vp = []
    for k in range(6):
        d = datetime.datetime(rng.randint(1950, 2030), rng.randint(1, 12), rng.randint(1, 28),
                              rng.randint(0, 23), rng.randint(0, 59), rng.randint(0, 59),
                              tzinfo=rng.choice([datetime.timezone.utc, tz]))
        bd = {"planets": {"Sun": rng.uniform(0, 360)}, "date": d,
              "latitude": rng.uniform(-55, 55), "longitude": rng.uniform(-180, 180)}
        if k == 5:
            del bd["latitude"]
        ty = d.year + rng.randint(0, 40)
        vp.append({"bd": enc(bd), "ty": ty, "out": err(lambda: le.calculate_lk_varshphal(bd, ty))})
    OUTD["lalkitab_engine"] = {"ch": ch, "cyc": cyc, "rem": enc(rem), "vp": vp}


# --- astrology/divination/anka_yantra.py ------------------------------------
def sec_anka_yantra():
    from astrology.constants import KATAPAYADI_MAP
    from astrology.divination.anka_yantra import AnkaYantraEngine
    ae = AnkaYantraEngine()
    sq = []
    for n in range(-5, 23):
        # Results are wrapped in a list: a returned {"error": ...} dict is a
        # value here, not a raised exception.
        sq.append([n, [ae.generate_magic_square(n)], [ae.generate_odd_magic_square(n)],
                   [ae.generate_doubly_even_magic_square(n)], [ae.generate_singly_even_magic_square(n)]])
    py = [[p, [ae.generate_planetary_yantra(p)]] for p in PLANETS + ["Pluto", ""]]
    letters = list(KATAPAYADI_MAP) + list("aअआ ि्ंः123x")
    kp = []
    for k in range(200):
        t = "".join(rng.choice(letters) for _ in range(rng.randint(0, 22 if k % 10 else 3)))
        kp.append([t, ae.katapayadi_encode(t)])
    kp = [r for r in kp if r[1]["katapayadi_value"] < 2 ** 63]
    fr = [[n, p, [ae.generate_full_report(n, p)]] for n, p in [(3, "Saturn"), (4, "Sun"), (2, "X"), (10, "Moon")]]
    OUTD["anka_yantra"] = {"sq": enc(sq), "py": enc(py), "kp": enc(kp), "fr": enc(fr),
                           "def": enc(ae.generate_full_report())}


def sec_prashna():
    from astrology.divination.prashna import (calculate_arudha_rashi, calculate_chhatra_rashi,
                                              calculate_prashna_analysis)
    from astrology.constants import DIRECTIONAL_SIGNIFICATORS, MOOK_PRASHNA_RULES
    ar = [[n, err(lambda n=n: calculate_arudha_rashi(n))] for n in range(-30, 120)]
    ch = [[n, err(lambda n=n: calculate_chhatra_rashi(n))] for n in range(-14, 14)]
    dirs = [None, "", "Q"] + list(DIRECTIONAL_SIGNIFICATORS)
    nadis = [None, "", "Ida", "xPingalax"] + list(MOOK_PRASHNA_RULES)
    lists = [None, [], ["Jupiter"], ["Venus", "Mercury"]]
    an = []
    for _ in range(400):
        a = [rng.randint(-13, 13), rng.randint(-13, 13), rng.choice([None, 0, rng.randint(-20, 120)]),
             rng.choice(dirs), rng.choice(nadis), rng.choice(lists), rng.choice(lists), rng.choice(lists),
             rng.choice([None, rng.randint(-13, 13)])]
        an.append([a, err(lambda a=a: calculate_prashna_analysis(*a))])
    # err() already encodes its result.
    OUTD["prashna"] = {"ar": ar, "ch": ch, "an": [[enc(a), o] for a, o in an]}


def sec_samudrika():
    from astrology.constants import IDEAL_PROPORTIONS
    from astrology.medical.samudrika import evaluate_samudrika_traits
    parts = list(IDEAL_PROPORTIONS) + ["other_angulas"]
    words = ["elephant", "Lion", "BULL", "swan", "fast", "erratic", "shuffling", "slow", "golden glow",
             "Glowing", "clear", "dull", "PALE skin", "deep", "resonant", "cloud-like", "broken", "harsh",
             "shrill", "large eyes", "small", "", "ǅemal straße", "x1y'z"]
    rows = []
    for k in range(400):
        m = {}
        for p in parts:
            if rng.random() < 0.6:
                m[p] = rng.choice([rng.randint(0, 15), round(rng.uniform(0, 15), rng.randint(0, 3)),
                                   rng.uniform(0, 15), IDEAL_PROPORTIONS.get(p, 4.0) * rng.uniform(0.94, 1.06)])
        if k % 5 == 0:
            n = rng.uniform(0, 6)
            m["nose_length_angulas"], m["face_length_angulas"] = n, n * 3 + rng.uniform(-0.6, 0.6)
        t = {key: rng.choice(words) for key in ["gait", "complexion", "voice", "eyes"] if rng.random() < 0.7}
        rows.append([enc(m), t, err(lambda m=m, t=t: evaluate_samudrika_traits(m, t))])
    OUTD["samudrika"] = rows


def sec_svara():
    from astrology.medical.svara import calculate_svara_shastra
    tz = datetime.timezone(datetime.timedelta(hours=5, minutes=30))
    dirs = [None, "", "East", "West", "North", "South", "NE"]
    rows = []
    for k in range(600):
        sr = datetime.datetime(rng.randint(1950, 2050), rng.randint(1, 12), rng.randint(1, 28),
                               rng.randint(4, 7), rng.randint(0, 59), rng.randint(0, 59),
                               rng.choice([0, rng.randint(0, 999999)]))
        delta = rng.choice([rng.uniform(-3600, 86400), rng.randint(0, 24) * 3600 + 58 * 60,
                            rng.randint(0, 24) * 3600 + rng.choice([0, 20, 36, 48, 56, 60]) * 60,
                            rng.randint(0, 24) * 3600 + rng.choice([20, 36, 48, 56]) * 60 - 1e-6])
        cur = sr + datetime.timedelta(seconds=delta)
        if k % 5:
            z = rng.choice([datetime.timezone.utc, tz])
            sr = sr.replace(tzinfo=z)
            cur = cur.replace(tzinfo=rng.choice([z, datetime.timezone.utc, tz]) if k % 7 else None)
        a = [sr, cur, rng.randint(-5, 35), rng.choice(["Shukla", "Krishna", "shukla"]), rng.choice(dirs)]
        rows.append([enc(a), err(lambda a=a: calculate_svara_shastra(*a))])
    OUTD["svara"] = rows


def sec_gemology():
    from astrology.medical.gemology import calculate_comprehensive_gemstones
    from astrology.constants import SIGN_LORDS
    rows = []
    for k in range(500):
        pl = {p: rng.uniform(0, 359.99) for p in PLANETS if k % 9 or rng.random() < 0.7}
        if k % 4 == 0 and "Sun" in pl:
            for p in ["Mercury", "Venus", "Mars"]:
                if p in pl:
                    pl[p] = (pl["Sun"] + rng.uniform(-12, 12)) % 360
        asc = rng.choice([rng.uniform(0, 359.99)] * 6 + [rng.uniform(-70, 0), rng.uniform(360, 380)])
        sig = int(asc / 30) % 12
        hl = rng.choice([{i + 1: SIGN_LORDS[(sig + i) % 12] for i in range(12)}, {}, {1: rng.choice(PLANETS)}])
        rows.append([enc(pl), enc(asc), enc(hl), err(lambda pl=pl, asc=asc, hl=hl: calculate_comprehensive_gemstones(pl, asc, hl))])
    OUTD["gemology"] = rows


def sec_ayurveda():
    from astrology.medical.ayurveda import analyze_vitality_planet, calculate_ayurvedic_profile
    rows, vit = [], []
    for k in range(500):
        pl = {p: rng.uniform(0, 359.99) for p in PLANETS if k % 9 or rng.random() < 0.7}
        if k % 4 == 0 and "Sun" in pl:
            for p in ["Mercury", "Venus", "Moon"]:
                if p in pl:
                    pl[p] = (pl["Sun"] + rng.uniform(-14, 14)) % 360
        asc = rng.choice([rng.uniform(0, 359.99)] * 6 + [rng.uniform(-70, 0), rng.uniform(360, 380)])
        sb = rng.choice([None, {}, {"Rahu": 3.0}, {p: rng.choice([rng.uniform(1, 9), 5.0]) for p in PLANETS[:7] if rng.random() < 0.8}])
        rows.append([enc(pl), enc(asc), enc(sb), err(lambda pl=pl, asc=asc, sb=sb: calculate_ayurvedic_profile(pl, asc, sb))])
        if k < 150:
            a = [rng.choice(PLANETS), rng.uniform(0, 359.99), rng.randint(0, 11), pl.get("Sun", 0.0), pl]
            vit.append([enc(a), err(lambda a=a: analyze_vitality_planet(*a))])
    OUTD["ayurveda"] = {"p": rows, "v": vit}


def sec_longevity():
    from astrology.medical import longevity as lg
    rows = []
    for k in range(400):
        pl = {p: rng.uniform(0, 359.99) for p in PLANETS if k % 7 or rng.random() < 0.8}
        if k % 3 == 0 and "Sun" in pl:
            for p in ["Mercury", "Venus", "Moon", "Mars", "Jupiter"]:
                if p in pl and rng.random() < 0.6:
                    pl[p] = (pl["Sun"] + rng.uniform(-18, 18)) % 360
        if k % 5 == 0:
            for p in pl:
                if rng.random() < 0.4:
                    pl[p] = rng.randint(0, 35) * 10.0 + rng.choice([0.0, 3.0, 20.0])
        asc = rng.choice([rng.uniform(0, 359.99)] * 5 + [rng.randint(0, 11) * 30.0, rng.uniform(-40, 0)])
        sun, moon = pl.get("Sun", 0.0), pl.get("Moon", 0.0)
        st = rng.choice([None, {}, {p: {"is_retrograde": rng.choice([True, False, 1, 0, "", None])} for p in PLANETS},
                         {p: "x" for p in PLANETS}])
        sb = rng.choice([None, {}, {"Sun": 400.0, "Moon": 400.0}, {"Sun": rng.uniform(200, 600), "Moon": rng.uniform(200, 600)},
                         {"Sun": True, "Moon": 3}, {"Sun": 5, "Moon": 5.00005}, {"Sun": "a", "Moon": 2.0}])
        lb = rng.choice([None, 400.0, 400, 400.00005, False, rng.uniform(200, 600), 5.0])
        a = [pl, asc, sun, moon, st]
        r = {"a": enc(a),
             "p": err(lambda: lg.calculate_pindayu(*a)),
             "am": err(lambda: lg.calculate_amsayu(pl, asc)),
             }
        sl = rng.choice([None, sun])
        r["sl"] = enc(sl)
        r["n"] = err(lambda: lg.calculate_nisargayu(pl, asc, sun_lon=sl, planetary_states=st))
        pr = rng.choice([None, {}, {"Total_Years": 30}, {"Total_Years": 41.5, "x": 1}, {"y": 2}])
        r["sb"], r["lb"], r["pr"], r["odd"] = enc(sb), enc(lb), enc(pr), bool(k % 2)
        r["v"] = err(lambda: lg.calculate_varahamihira_ayurdaya(pl, asc, sun, moon, planetary_states=st, shadbala=sb,
                                                              lagna_bala=lb, pindayu_result=pr,
                                                              amsayu_result=pr if k % 2 else None))
        rows.append(r)
    OUTD["longevity"] = rows


def sec_death_prediction():
    from astrology.medical.death_prediction import DeathPredictionEngine
    from astrology.constants import SIGN_LORDS
    rows = []

    def ds(y, mo, d, h, mi, se, style):
        base = f"{y:04d}-{mo:02d}-{d:02d} {h:02d}:{mi:02d}:{se:02d}"
        return [base + "+05:30", base, base + ".123456+05:30", base + ".5",
                f"{y}-{mo}-{d} {h}:{mi}:{se}", " " + base + " ", f"{y:04d}-{mo:02d}-{d:02d}",
                base + "-05:00", base + "x", f"{y:04d}-02-30 01:00:00", base[:-2] + "61"][style]

    bad = [False]

    def style():
        return 0 if not bad[0] or rng.random() < 0.97 else rng.randint(1, 10)

    for k in range(300):
        bad[0] = k % 5 == 0
        pl = {p: rng.uniform(0, 359.99) for p in PLANETS if k % 10 or rng.random() < 0.7}
        if k % 4 == 0 and "Sun" in pl:
            for p in ["Mercury", "Venus", "Mars", "Saturn", "Jupiter"]:
                if p in pl and rng.random() < 0.5:
                    pl[p] = (pl["Sun"] + rng.uniform(-12, 12)) % 360
        asc = rng.choice([rng.uniform(0, 359.99)] * 9 + [rng.uniform(-30, 0)])
        moon = pl.get("Moon", rng.uniform(0, 359.99)) if rng.random() < 0.8 else rng.uniform(0, 359.99)
        by = rng.randint(1940, 2010)
        bm, bd = rng.randint(1, 12), rng.choice([1, 15, 28, 29, 30, 31])
        birth = None
        if rng.random() < 0.85:
            try:
                birth = datetime.datetime(by, bm, bd, rng.randint(0, 23), rng.randint(0, 59))
            except ValueError:
                birth = datetime.datetime(by, 2, 29) if rng.random() < 0.5 and by % 4 == 0 else datetime.datetime(by, bm, 1)
        vd = None
        if rng.random() < 0.85:
            vd = []
            y = by
            for _ in range(rng.randint(3, 9)):
                md = {"lord": rng.choice(PLANETS + [None]), "sub_periods": []}
                if rng.random() < 0.3:
                    md["lord"] = SIGN_LORDS[(int(asc / 30) + 1) % 12]
                if rng.random() < 0.1:
                    del md["sub_periods"]
                yy = y
                for _ in range(rng.randint(2, 9)):
                    ad = {"lord": rng.choice(PLANETS), "sub_periods": []}
                    if not bad[0] or rng.random() < 0.95:
                        ad["start"] = ds(yy, rng.randint(1, 12), rng.randint(1, 28), rng.randint(0, 23), rng.randint(0, 59), rng.randint(0, 59), style())
                        ad["end"] = ds(yy + 1, rng.randint(1, 12), rng.randint(1, 28), 0, 0, 0, style())
                    for _ in range(rng.randint(0, 9)):
                        pd = {"lord": rng.choice(PLANETS),
                              "start": ds(yy, rng.randint(1, 12), rng.randint(1, 28), 1, 2, 3, style()),
                              "end": ds(yy, rng.randint(1, 12), rng.randint(1, 28), 4, 5, 6, style())}
                        ad["sub_periods"].append(pd)
                    if "sub_periods" in md:
                        md["sub_periods"].append(ad)
                    yy += rng.randint(1, 4)
                vd.append(md)
                y += rng.randint(5, 20)
        yd = rng.choice([None, [], [{"lord": rng.choice(PLANETS), "start": "2001-01-01", "end": "2005-01-01"} for _ in range(5)],
                         [{"lord": rng.choice(PLANETS)} for _ in range(4)]])
        sel = rng.choice([None, {}] + [{"Selected_Years": rng.choice([rng.uniform(10, 110)] * 4 + [rng.randint(5, 100)] * 3 + [31.9999, 64, 2.5, True, "70", None]),
                                     "Method_Selected": rng.choice(["Pindayu", "Amsayu", None, 3]),
                                     "Strengths_Virupas": rng.choice([None, {"Lagna": 400.5}]),
                                     "Tied_Methods": rng.choice([None, [], ["Pindayu"], ["Pindayu", "Amsayu"]])}] * 6)
        lr = rng.choice([None, {}, {"x": 1}] + [
                         {"Pindayu": rng.choice([{"Total_Years": rng.uniform(20, 100)}, 55.5, 60, True, "x", {}, None]),
                          "Amsayu": rng.choice([{"Total_Years": rng.randint(20, 100)}, 44.25, {"y": 1}]),
                          "Nisargayu": rng.choice([{"Total_Years": 72.0}, 70]),
                          "Jaimini_Lung_Factors": rng.choice([{}, {"Brahma": "Jupiter", "Maheshwara": {"planet": "Saturn"}, "Rudra": {"planet": "Mars", "x": 1}},
                                                              {"Maheshwara": {"y": 2}, "Rudra": "Mars"}]),
                          "BPHS_Selection": sel,
                          "Shadbala_Virupas": rng.choice([None, {}, {p: rng.uniform(200, 600) for p in PLANETS},
                                                          {p: rng.choice([400, 400.0, True, "a", None]) for p in PLANETS}])}] * 6)
        nt = rng.choice([None, {}, {"Marriage": [{"planet": rng.choice(PLANETS), "date": "2020-01-01"} for _ in range(4)],
                                    "Career": [{"planet": "Saturn"}]}])
        args = dict(vimsottari_dasha=vd, yogini_dasha=yd, longevity_report=lr, nadi_transits=nt, birth_datetime=birth)
        def run(pl=pl, asc=asc, moon=moon, args=args):
            return DeathPredictionEngine(pl, asc, moon, **args).generate_full_death_synthesis()
        rows.append({"pl": enc(pl), "asc": enc(asc), "moon": enc(moon), "vd": enc(vd), "yd": enc(yd), "lr": enc(lr),
                     "nt": enc(nt), "birth": enc(birth), "out": err(run)})
    OUTD["death_prediction"] = rows


def sec_vastu():
    from astrology.mundane import vastu as v
    rows = []
    for k in range(600):
        def dim():
            return rng.choice([rng.uniform(1, 200), rng.randint(1, 120), round(rng.uniform(1, 90), 2),
                               rng.uniform(-50, 0), 0, 0.0, rng.randint(-20, 0), 37.5, 12.25])
        a, b = dim(), dim()
        d = rng.choice(["E", "W", "N", "S", "NE", "SW", "SE", "NW", "X", "e", ""])
        rows.append([enc(a), enc(b), d, err(lambda a=a, b=b: v.calculate_ayadi_vargas(a, b)),
                     err(lambda a=a, b=b, d=d: v.calculate_vastu_purusha_analysis(a, b, d)),
                     err(lambda a=a, b=b: v.calculate_vastu_purusha_analysis(a, b))])
    OUTD["vastu"] = rows


def sec_samhita():
    from astrology.mundane import samhita as sm
    from astrology import runtime_clock
    runtime_clock.configure_run(["x", "--now", "2026-03-04T05:06:07.123456Z"])
    rows = []
    for k in range(500):
        pl = {p: rng.uniform(0, 359.99) for p in PLANETS if k % 5 or rng.random() < 0.6}
        if k % 3 == 0 and "Mars" in pl:
            for p in ["Mercury", "Jupiter", "Venus", "Saturn"]:
                if p in pl and rng.random() < 0.6:
                    pl[p] = (pl["Mars"] + rng.choice([rng.uniform(-5.5, 5.5), rng.uniform(-0.6, 0.6)])) % 360
        if k % 4 == 0 and "Sun" in pl and "Rahu" in pl:
            pl["Rahu"] = (pl["Sun"] + rng.uniform(-20, 20)) % 360
        if k % 7 == 0 and "Venus" in pl:
            pl["Venus"] = rng.uniform(158, 175)
        lat = rng.choice([None, {}, {p: rng.uniform(-3, 3) for p in pl}, {"Mars": 1, "Venus": -1}])
        sp = rng.choice([None, {}, {p: rng.uniform(-1, 2) for p in pl}, {"Mars": -1}])
        rows.append([enc(pl), enc(lat), enc(sp), err(lambda pl=pl, lat=lat, sp=sp: sm.calculate_global_world_status(pl, lat, sp)),
                     err(lambda pl=pl: sm.calculate_samhita_analysis(pl))])
    OUTD["samhita"] = rows


def sec_sakuna():
    from astrology.mundane import sakuna as sk
    rows = []
    omens = ["dog", "cow", "Jackal ", "snake", "cat", "weapon", "milk", "fire", "bell", "unknown", "mongoose", "horse"]
    dirs = ["East", "south", " west", "NORTH", "Left", "right", "Up", ""]
    tzs = ["UTC", "Asia/Kolkata", "America/New_York", "Europe/London", "Australia/Sydney"]
    for k in range(120):
        snap = {"year": rng.randint(1950, 2040), "month": rng.randint(1, 12), "day": rng.randint(1, 28),
                "hour": rng.randint(0, 23), "minute": rng.randint(0, 59), "second": rng.randint(0, 59),
                "timezone": rng.choice(tzs), "latitude": rng.uniform(-50, 60), "longitude": rng.uniform(-150, 150)}
        if k % 30 == 7:
            del snap["minute"]
        if k % 30 == 13:
            snap["day"] = 31; snap["month"] = 2
        o, d = rng.choice(omens), rng.choice(dirs)
        rows.append([o, d, enc(snap), err(lambda o=o, d=d, snap=snap: sk.evaluate_omen(o, d, snap))])
    OUTD["sakuna"] = rows


def sec_transit_vedha():
    from astrology import transit_vedha as tv
    from astrology.constants import NAKSHATRA_NAMES
    rows = []

    def lon():
        r = rng.random()
        if r < 0.15:
            return rng.randint(0, 359)
        if r < 0.2:
            return rng.uniform(-40, 0)
        return rng.uniform(0, 359.999)

    names = PLANETS + ["Rahu", "Ketu"]
    for k in range(400):
        pp = {p: lon() for p in names if rng.random() < 0.7}
        np_ = {p: lon() for p in names if rng.random() < 0.7}
        pl = rng.choice(names)
        h = rng.randint(0, 13)
        si = rng.randint(-3, 13)
        a, b, c = lon(), lon(), lon()
        if k % 3 == 0:
            for q in np_:
                np_[q] = int(a // 30) * 30 + rng.uniform(0, 30)
        nak = rng.choice(NAKSHATRA_NAMES + ["Nothing"])
        bc = rng.choice([rng.randint(-1, 9), rng.uniform(0, 9)])
        rows.append([enc(pp), enc(np_), pl, h, si, enc(a), enc(b), enc(c), nak, enc(bc),
                     err(lambda: tv.check_moon_lagna_vedha(h, pp, si)),
                     err(lambda: tv.check_lagna_vedha(h, pl, pp, si)),
                     err(lambda: tv.check_dual_reference_transit(pl, a, b, c)),
                     err(lambda: tv.calculate_saptashalaka_chakra(a, pp)),
                     err(lambda: tv.check_prasna_gochara(a, pp)),
                     err(lambda: tv.get_transit_moorthy(nak)),
                     err(lambda: tv.check_kakshya_transit(pl, a, np_)),
                     err(lambda: tv.check_ashtakavarga_transit_strength(bc)),
                     err(lambda: tv.check_saturn_destruction_transit(a, b, c))])
    OUTD["transit_vedha"] = rows


def sec_matchmaking():
    from astrology.matchmaking import engine as mm
    rows = []
    signs = mm.R + ["Bogus", None]

    def person():
        r = rng.random()
        p = {"nakshatra": rng.randint(1, 27), "pada": rng.randint(1, 4)}
        if r < 0.04:
            p["nakshatra"] = rng.choice([0, 28, 5.0, True, None, "3"])
        elif r < 0.08:
            p["pada"] = rng.choice([0, 5, 2.0, False, None])
        elif r < 0.12:
            p["rashi"] = rng.choice([1, 5, 12, 3.0, "Mesha", None])
        if rng.random() < 0.85:
            k = {"mars_sign": rng.choice(signs) if rng.random() < 0.1 else rng.choice(mm.R)}
            for ref in ("lagna", "moon", "venus"):
                if rng.random() < 0.8:
                    k["house_from_" + ref] = rng.choice([rng.randint(1, 12)] * 8 + [0, 13, 2.0, True, "7"])
            for key in ("conj_jupiter", "conj_moon", "benefic_aspect"):
                if rng.random() < 0.3:
                    k[key] = rng.choice([True, False, 1, 0, None])
            p["kuja"] = k
        for key in ("navamsha_lord_strong", "mutual_love"):
            if rng.random() < 0.25:
                p[key] = rng.choice([True, False, 1, "yes"])
        return p

    def cfg():
        c = {}
        for key, ch in mm.CONFIG_CHOICES.items():
            if rng.random() < 0.3:
                c[key] = rng.choice(ch)
        for key, sub in mm.CONFIG_SUBSETS.items():
            if rng.random() < 0.3:
                c[key] = rng.sample(list(sub), rng.randint(0, len(sub)))
        r = rng.random()
        if r < 0.03:
            c["BOGUS"] = 1
        elif r < 0.06:
            c["MODE"] = rng.choice(["NOPE", 1, True])
        elif r < 0.09:
            c["VARNA_LORD_EXCEPTION"] = rng.choice([1, "yes", None])
        elif r < 0.12:
            c["GANA_CANCELLATIONS"] = rng.choice(["GARGA", ["X"], None])
        elif r < 0.15:
            c["DK_MIN_AGREEMENTS"] = rng.choice([5.0, 11, True])
        elif r < 0.17:
            c["PM_STREE_DEERGHA"] = 9.0
        return c

    for k in range(1500):
        b, g, c = person(), person(), cfg()
        if k % 10 == 0:
            g["nakshatra"] = b["nakshatra"]
        rows.append([enc(b), enc(g), enc(c),
                     err(lambda: mm.evaluate(b, g, c)),
                     err(lambda: mm.evaluate_single(b, g, c)),
                     # ashtakoota is only reached after validate(); call it
                     # directly only on inputs that pass validation.
                     err(lambda: mm.ashtakoota(b, g, mm.resolve_config(c)))
                     if mm.validate(b, "boy")["valid"] and mm.validate(g, "girl")["valid"]
                     else None])
    OUTD["matchmaking"] = rows


def sec_chart_input():
    from astrology.matchmaking import chart_input as ci
    rows = []
    for k in range(800):
        pl = {}
        for name in ("Moon", "Mars", "Venus", "Jupiter"):
            if rng.random() < (0.95 if name == "Moon" else 0.7):
                r = rng.random()
                if r < 0.1:
                    v = rng.randint(0, 107) * (10.0 / 3.0)
                elif r < 0.15:
                    v = rng.choice([0.0, 359.9999999999, 360.0, -0.5, 720.25])
                else:
                    v = rng.uniform(0, 360)
                pl[name] = v
        asc = rng.uniform(0, 360) if rng.random() < 0.7 else None
        opts = [rng.choice([None, True, False]) for _ in range(3)]
        rows.append([enc(pl), asc, enc(opts),
                     err(lambda: ci.person_from_chart(pl, asc, benefic_aspect_on_mars=opts[0],
                                                      navamsha_lord_strong=opts[1], mutual_love=opts[2]))])
    OUTD["chart_input"] = rows


def sec_master_engine():
    import datetime as _dt
    from astrology.relationship import master_engine as me
    from astrology import runtime_clock
    runtime_clock.configure_run(["x", "--now", "2026-03-04T05:06:07.123456Z"])
    LORDS = ["Ketu", "Venus", "Sun", "Moon", "Mars", "Rahu", "Jupiter", "Saturn", "Mercury"]
    YRS = [7, 20, 6, 10, 7, 18, 16, 19, 17]
    SIGNS = ["Aries", "Taurus", "Gemini", "Cancer", "Leo", "Virgo", "Libra", "Scorpio", "Sagittarius", "Capricorn", "Aquarius", "Pisces"]

    def fmt(d, k):
        if k == 0:
            return d.isoformat()
        if k == 1:
            return d.strftime("%Y-%m-%d %H:%M:%S")
        if k == 2:
            return d.strftime("%Y-%m-%d")
        return d

    def vim(start, depth, total_years, first, k):
        out = []
        t = start
        for i in range(9):
            j = (first + i) % 9
            span = _dt.timedelta(days=total_years * 365.25 * YRS[j] / 120.0)
            node = {"lord": LORDS[j], "start": fmt(t, k), "end": fmt(t + span, k)}
            if depth > 1:
                node["sub_periods"] = vim(t, depth - 1, total_years * YRS[j] / 120.0, j, k)
            out.append(node)
            t = t + span
        return out

    def generic(start, names, depth, k):
        out = []
        t = start
        for i in range(rng.randint(3, 8)):
            span = _dt.timedelta(days=rng.uniform(200, 3000))
            key = rng.choice(["lord", "sign", "planet", "rasi"])
            node = {key: rng.choice(names), "start": fmt(t, k), "end": fmt(t + span, k)}
            if depth > 1:
                node[rng.choice(["sub_periods", "antardashas"])] = generic(t, names, depth - 1, k)
            out.append(node)
            t = t + span
        return out

    rows = []
    for k in range(70):
        heavy = k < 4
        pl = {p: rng.uniform(0, 359.99) for p in PLANETS}
        if k % 3 == 0:
            pl["Venus"] = (pl["Sun"] + rng.uniform(-8, 8)) % 360
        d9 = {p: rng.uniform(0, 359.99) for p in PLANETS}
        asc = rng.uniform(0, 359.99)
        d9asc = rng.uniform(0, 359.99)
        by = 2001 if heavy else rng.choice([1960, 1975, 1990, 2003, 2015])
        tz = rng.choice(["Asia/Kolkata", "UTC", "America/New_York"])
        bd = {"year": by, "month": rng.randint(1, 12), "day": rng.randint(1, 28), "hour": rng.randint(0, 23),
              "minute": rng.randint(0, 59), "second": rng.randint(0, 59), "timezone": tz}
        if k % 9 == 4:
            bd = {"date": f"{by}-05-06T07:08:09+05:30"}
        bstart = _dt.datetime(by, 1, 1, tzinfo=_dt.UTC)
        fk = k % 4
        dasha = vim(bstart, 2 if heavy else rng.choice([1, 2, 3]), 120, k % 9, fk)
        names = LORDS + SIGNS
        kar = {}
        for i, r in enumerate(["AK", "AmK", "BK", "MK", "PK", "GK", "DK"]):
            if rng.random() < 0.85:
                kar[r] = rng.choice(PLANETS[:7])
        aru = {}
        u = rng.random()
        if u < 0.3:
            aru["UL"] = rng.uniform(0, 359.99)
        elif u < 0.5:
            aru["12"] = rng.uniform(0, 359.99)
        elif u < 0.6:
            aru["UL"] = rng.choice(SIGNS)
        elif u < 0.7:
            aru["A12"] = rng.uniform(0, 359.99)
        for h in range(1, 12):
            if rng.random() < 0.3:
                aru[f"A{h}"] = rng.uniform(0, 359.99)
        jai = {"Chara_Karakas": kar, "Arudha_Lagnas": aru}
        if rng.random() < 0.5:
            jai["Chara_Dasha"] = generic(bstart, SIGNS, 2, fk)
        cusps = [(asc + 30 * i + rng.uniform(-6, 6)) % 360 for i in range(12)]
        det = [{"sub_lord": rng.choice(LORDS), "star_lord": rng.choice(LORDS), "sub_sub_lord": rng.choice(LORDS)} for _ in range(12)]
        hs = {}
        for h in range(1, 13):
            if rng.random() < 0.7:
                lv = rng.choice([("A", "B", "C", "D"), ("I", "II", "III", "IV")])
                hs[str(h)] = {x: rng.sample(LORDS, rng.randint(0, 3)) for x in lv}
        kp = {"Cusps": cusps if k % 11 else cusps[:5], "Cusps_Detailed": det if k % 7 else [], "House_Significators": hs,
              "Ruling_Planets": rng.choice([{"ordered_candidates": rng.sample(LORDS, 4)}, rng.sample(LORDS, 3), {}])}
        tj = rng.choice([{}, {"Sahams": {"Vivaha": rng.uniform(0, 360)}}, {"Vivaha_Saham": rng.uniform(0, 360)}])
        ps = {p: {"is_retrograde": rng.random() < 0.3, "is_combust": rng.random() < 0.2} for p in PLANETS if rng.random() < 0.7}
        kw = dict(birth_data=bd, planets=pl, asc_lon=asc, moon_lon=pl["Moon"], d9_planets=d9, d9_asc_lon=d9asc,
                  dasha_data=dasha, jaimini_data=jai, tajika_data=tj, kp_data=kp, planetary_states=ps,
                  current_year_age=25 if heavy else rng.choice([10, 20, 30, 40, 50]))
        if not heavy and kw["current_year_age"] <= 35:
            kw["current_year_age"] = 40
        if k % 5 == 1:
            kw["current_mundane_planets"] = {p: rng.uniform(0, 360) for p in PLANETS}
        if k % 2 == 0:
            ad = {}
            for nm in ["Kaala_Chakra_Dasha", "Yogini_Dasha", "Narayana_Dasha", "Jaimini_Sthira_Dasha", "Ashtakavarga_Dasha"]:
                if rng.random() < 0.6:
                    g = generic(bstart, names, 2, fk)
                    ad[nm] = rng.choice([g, {"periods": g}, {"timeline": g}])
            kw["additional_dashas"] = ad
        if k % 3 == 1:
            st = _dt.datetime(2027, 1, 1, tzinfo=_dt.UTC)
            kw["system_context"] = {
                "prashna_report": {"system_6_prashna_verdict": {"v": "Yes"}, "system_4_mook_prashna": {"q": 7}},
                "nadi_timings": [{"start": "2028-01-01T00:00:00+00:00", "end": "2029-06-01T00:00:00+00:00"}],
                "transit_vedha_report": {"windows": [{"Start": (st).isoformat(), "End": (st + _dt.timedelta(days=90)).isoformat()}]},
            }
        if k % 13 == 6:
            kw["analysis_start_dt"] = _dt.datetime(2026, 6, 1, tzinfo=_dt.UTC)
            kw["analysis_window_days"] = 200
        # constructor-error variants
        if k in (60, 61, 62, 63, 64, 65):
            drop = ["planets", "d9_planets", "dasha_data", "jaimini_data", "kp_data", "birth_data"][k - 60]
            kw[drop] = {} if drop != "dasha_data" else []
        ekw = enc(kw)

        def build(kw=kw):
            return me.MasterMarriageEngine(**kw)
        try:
            eng = build()
        except Exception as e:
            rows.append([ekw, err(build), None])
            continue
        meths = ["analyze_parashari", "analyze_jaimini", "analyze_nadi", "analyze_tajika", "analyze_kp",
                 "analyze_horary_prasna", "analyze_core_classics", "analyze_additional_classics", "analyze_specific_nadis",
                 "analyze_sage_texts", "analyze_biological_medical", "analyze_spatial_architectural", "analyze_dharma_smriti",
                 "analyze_samudrika_nimitta", "analyze_affair_index", "analyze_esoteric_remedial", "analyze_practical_synthesis",
                 "analyze_scholarly_notes"]
        per = {}
        if not heavy:
            for m in meths:
                per[m] = err(lambda m=m: getattr(me.MasterMarriageEngine(**kw), m)())
        full = err(lambda: me.MasterMarriageEngine(**kw).generate_complete_analysis())
        rows.append([ekw, {"map": [[m, v] for m, v in per.items()]}, full])
    OUTD["master_engine"] = rows


def sec_eclipse():
    from astronomy.eclipse_service import EclipseService
    svc = EclipseService()
    locs = [(28.6139, 77.209, "Asia/Kolkata"), (40.7128, -74.006, "America/New_York"),
            (-33.8688, 151.2093, "Australia/Sydney"), (51.5074, -0.1278, "Europe/London"),
            (64.1466, -21.9426, "Atlantic/Reykjavik"), (19.076, 72.8777, "Asia/Kolkata"),
            (35.6762, 139.6503, "Asia/Tokyo"), (-1.2921, 36.8219, "Africa/Nairobi")]
    years = [2024, 2025, 2026, 2027]
    rows = []
    for k, (la, lo, tz) in enumerate(locs):
        for y in years[k % 2::2] if k > 1 else years:
            rows.append(["year", y, {"f": repr(la)}, {"f": repr(lo)}, tz,
                         err(lambda y=y, la=la, lo=lo, tz=tz: svc.get_eclipses_for_year(y, la, lo, tz))])
    for k in range(12):
        la, lo, tz = locs[k % len(locs)]
        jd = rng.uniform(2451545.0, 2470000.0)
        rows.append(["lunar", {"f": repr(jd)}, {"f": repr(la)}, {"f": repr(lo)}, tz,
                     err(lambda jd=jd, la=la, lo=lo, tz=tz: svc.next_lunar_eclipse(jd, la, lo, tz))])
        rows.append(["solar", {"f": repr(jd)}, {"f": repr(la)}, {"f": repr(lo)}, tz,
                     err(lambda jd=jd, la=la, lo=lo, tz=tz: svc.next_solar_eclipse(jd, la, lo, tz))])
    OUTD["eclipse"] = rows

# --- main.py inline calculations (tool/astrology_parity/main_inline_ref.py) --
def sec_main_inline():
    import pytz
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import main_inline_ref as mr
    from astronomy.ephemeris import to_jd_utc
    from astronomy.sun_times import get_birth_datetime
    out = {}
    rows = []
    for k, b in enumerate(births(7)):
        jd = to_jd_utc(b)[0]
        bdt = get_birth_datetime(b)
        retro = rng.sample(PLANETS, rng.randint(0, 3))
        ay = "TRUE_LAHIRI" if k != 5 else "nope"
        rows.append([enc(jd), enc(b["latitude"]), enc(b["longitude"]), enc(bdt), retro, ay,
                     err(lambda: mr.kp_new_system(jd, b["latitude"], b["longitude"], bdt, retro, ay))])
    out["kp_new"] = rows
    rows = []
    for k, b in enumerate(births(8)):
        y = rng.randint(1900, 2100)
        tz = pytz.timezone(rng.choice(["Asia/Kolkata", "UTC", "America/New_York", "Australia/Sydney"]))
        dtv = tz.localize(datetime.datetime(y, rng.randint(1, 12), rng.randint(1, 28), rng.randint(0, 23),
                                            rng.randint(0, 59), rng.randint(0, 59), rng.randint(0, 999999)))
        bb = {"latitude": b["latitude"], "longitude": b["longitude"], "timezone": b["timezone"]}
        rows.append([enc(dtv), enc(bb), err(lambda: mr.get_varsha_chart(dtv, bb))])
    out["varsha"] = rows
    rows = []
    for k in range(40):
        vals = [rng.choice([1.0, 2.5, 3.0]) if k % 3 == 0 else rng.uniform(0, 600) for _ in range(12)]
        if k % 5 == 1:
            vals[3] = 7
        houses = {h: {"bhava_bala_total": vals[h - 1], "x": h} for h in rng.sample(range(1, 13), 12)}
        bbv = {"houses": houses}
        rows.append([enc(bbv), err(lambda: mr.add_bhava_bala_ranks(bbv))])
    out["bhava_ranks"] = rows
    rows = []
    for k in range(150):
        pl = {p: lonv() for p in PLANETS if rng.random() > 0.05}
        if k % 9 == 2:
            pl["Uranus"] = lonv()
        asc = lonv()
        st = None
        if k % 3:
            st = {p: {"is_retrograde": rng.choice([True, False]), "is_combust": rng.choice([True, False])}
                  for p in PLANETS if rng.random() < 0.7}
        pt = None
        if k % 4:
            pt = {**pl, "Ascendant": lonv()} if k % 11 == 3 else pl
        rows.append([enc(pl), enc(asc), enc(st),
                     err(lambda: mr.dispositor_chains(pl)),
                     err(lambda: mr.argala_report(pl)),
                     err(lambda: mr.planetary_analysis(pl, asc, st)),
                     err(lambda: mr.house_lords_table(pl, asc)),
                     err(lambda: mr.aspect_tables(pl, asc)),
                     err(lambda: mr.nadi_connections(pl)),
                     err(lambda: mr.tajika_aspect_pairs(pl)),
                     err(lambda: mr.nakshatra_attributes(pt if pt is not None else pl, asc)),
                     err(lambda: mr.sign_attributes(pt if pt is not None else pl, asc)),
                     enc(pt)])
    out["tables"] = rows
    rows = []
    for k in range(30):
        m = lonv() if k % 4 else rng.choice([0.0, 359.999999, 123.456789, 0.000249])
        now = datetime.datetime(rng.randint(1950, 2100), rng.randint(1, 12), rng.randint(1, 28),
                                rng.randint(0, 23), rng.randint(0, 59), rng.randint(0, 59), tzinfo=pytz.UTC)
        la, lo = rng.uniform(-60, 60), rng.uniform(-180, 180)
        rows.append([enc(m), enc(now), enc(la), enc(lo), err(lambda: mr.kp_horary_from_moon(m, now, la, lo))])
    out["horary"] = rows
    OUTD["main_inline"] = out


SECTIONS = [sec_chart_generation, sec_satyacharya, sec_kp_engine, sec_nadi_timing,
            sec_sage_nadi, sec_tajika_engine, sec_lalkitab_engine, sec_anka_yantra,
            sec_prashna, sec_samudrika, sec_svara, sec_gemology, sec_ayurveda, sec_longevity, sec_death_prediction, sec_vastu, sec_samhita, sec_sakuna, sec_transit_vedha, sec_matchmaking, sec_chart_input, sec_master_engine, sec_eclipse, sec_main_inline]

if __name__ == "__main__":
    only = set(sys.argv[1:])
    prev = {}
    if only and os.path.exists(OUT):
        with gzip.open(OUT, "rt", encoding="utf-8") as f:
            prev = json.load(f)
    for s in SECTIONS:
        name = s.__name__[4:]
        if only and name not in only:
            continue
        rng.seed("layer10:" + name)
        s()
    merged = {**prev, **OUTD}
    with gzip.open(OUT, "wt", encoding="utf-8") as f:
        json.dump(merged, f, separators=(",", ":"))
    print(OUT, os.path.getsize(OUT))
