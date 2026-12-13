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


# --- exporters/json_exporter.py --------------------------------------------
def _run_export(fn):
    import contextlib
    import io
    import tempfile
    with tempfile.TemporaryDirectory() as td:
        real = os.path.realpath(td)
        out = io.StringIO()
        try:
            with contextlib.redirect_stdout(out):
                fn(real)
            e = None
        except Exception as ex:  # noqa: BLE001
            e = {"error": type(ex).__name__}
        files = []
        for root, _, names in os.walk(real):
            for n in names:
                fp = os.path.join(root, n)
                with open(fp, encoding="utf-8") as f:
                    files.append([os.path.relpath(fp, real), f.read()])
        files.sort()
        return {"files": files, "stdout": out.getvalue().replace(real, "<T>"), "err": e}


def _rand_value(depth=0):
    r = rng.random()
    if depth > 2 or r < 0.5:
        return rng.choice([
            rng.randint(-10**6, 10**6), rng.uniform(-1e3, 1e3), True, False, None,
            "plain", "Ṛṣi ñāṇa \"q\" \\ \n\t\x01\x7f é 😀", float("nan"), float("inf"),
            -float("inf"), 1e-300, 1e22, 0.1, -0.0, 10**20,
            datetime.datetime(2001, 2, 3, 4, 5, 6, rng.choice([0, 123456])),
        ])
    if r < 0.7:
        return [_rand_value(depth + 1) for _ in range(rng.randint(0, 4))]
    if r < 0.8:
        return tuple(_rand_value(depth + 1) for _ in range(rng.choice([2, 3])))
    d = {}
    for _ in range(rng.randint(0, 4)):
        k = rng.choice(["k%d" % rng.randint(0, 9), rng.randint(-5, 5), rng.uniform(0, 9), True, None, "ünï"])
        d[k] = _rand_value(depth + 1)
    return d


def enct(v):
    """enc keeping tuples apart from lists."""
    if isinstance(v, tuple):
        return {"tuple": [enct(x) for x in v]}
    if isinstance(v, list):
        return [enct(x) for x in v]
    if isinstance(v, dict):
        return {"map": [[enct(k), enct(x)] for k, x in v.items()]}
    return enc(v)


def sec_exporters():
    from exporters import json_exporter as je
    ups = ["Mandi", "Gulika", "Parivesha", "Indrachapa", "Dhuma", "Upagrahas", "Foo"]
    charts = []
    for k in range(120):
        pl = planets(rng.sample(ups, rng.randint(0, 4)))
        asc = lonv()
        div = rng.choice([1, 2, 3, 4, 7, 9, 10, 12, 16, 20, 24, 27, 30, 40, 45, 60, 13, 81, 150])
        states = None
        if k % 3 == 1:
            states = {p: {"is_retrograde": rng.random() < 0.4, "speed": rng.uniform(-1, 1)} for p in pl}
        d1 = planets() if k % 4 == 2 else None
        d9 = planets() if k % 4 == 2 else None
        yogas = rng.choice([None, [], ["Gaja Kesari"], {"a": 1}])
        fname = rng.choice([None, "", "Custom/Chart_X"])
        cname = rng.choice([None, "", "Rasi"])
        args = dict(pl=pl, asc=asc, div=div, states=states, d1=d1, d9=d9, yogas=yogas, fname=fname, cname=cname)
        res = _run_export(lambda td: je.export_chart(div, pl, asc, planetary_states=states, d1_planets=d1,
                                                     d9_planets=d9, yogas=yogas, out_dir=td, filename=fname,
                                                     chart_name=cname))
        charts.append({"args": enc(args), "res": res})
    bhava = []
    for k in range(80):
        cusps = sorted(lonv() for _ in range(12))
        if k % 10 == 3:
            cusps[5] = 360.0
        mids = [lonv() for _ in range(12)] if k % 3 else rng.choice([None, []])
        pl = planets()
        mapping = {p: rng.choice([-1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]) for p in pl}
        if k % 17 == 4:
            mapping["Sun"] = 13
        res = _run_export(lambda td: je.export_bhava_chart(cusps, mapping, pl, midpoints=mids, out_dir=td))
        bhava.append({"args": enc({"cusps": cusps, "mapping": mapping, "pl": pl, "mids": mids}), "res": res})
    shad = []
    keys = ["Breakdown", "Totals", "Analysis", "Shodashvarga", "Shodashvarga_Bhav", "Friendship_Compound",
            "Friendship_Permanent", "Friendship_Temporal", "Friendship", "Bhava_Bala"]
    for k in range(40):
        data = {}
        for key in rng.sample(keys, rng.randint(0, len(keys))):
            if key == "Shodashvarga":
                data[key] = {"D%d" % v: {p: rng.randint(-1, 14) for p in PLANETS[:7]} for v in (1, 9, 60)}
            else:
                data[key] = {p: _rand_value(1) for p in PLANETS[:4]}
        res = _run_export(lambda td: je.export_shadbala(data, out_dir=td))
        shad.append({"args": enct(data), "res": res})
    names = ["Vimsottari_Dasha", "a/b/c", "x\\y.z", "../up/./v", "@@/q", "only@@", "tar.gz/a.b.c", "ü-ñ é_1",
             "/abs/p", "trail/", "x/..", "x/.", " sp ace /n"]
    gen = []
    for k in range(90):
        data = _rand_value()
        fname = rng.choice(names)
        which = k % 6
        if which == 0:
            fn = lambda td: je.export_dasha_timeline(data, filename=fname, out_dir=td)
        elif which == 1:
            fn = lambda td: je.export_generic_data(fname, data, out_dir=os.path.join(td, "o"))
        elif which == 2:
            fn = lambda td: je.export_sudarshana(data, out_dir=td)
        elif which == 3:
            fn = lambda td: je.export_tripataki(data, out_dir=td)
        elif which == 4:
            fn = lambda td: je.export_argala(data, out_dir=td)
        else:
            md = {"Metadata": data, "x": _rand_value()} if k % 2 else {"Part_12_Master_Synthesis": data}
            data = md
            fn = lambda td: je.export_marriage_analysis(md, out_dir=td)
        gen.append({"which": which, "fname": fname, "data": enct(data), "res": _run_export(fn)})
    OUTD["exporters"] = {"charts": charts, "bhava": bhava, "shad": shad, "gen": gen}


# --- lalkitab/debts.py, nadi/panchapakshi.py -------------------------------
def sec_debts_panchapakshi():
    from astrology.lalkitab.debts import LalKitabDebtEngine
    from astrology.nadi import panchapakshi as pp
    eng = LalKitabDebtEngine()
    debts = []
    for k in range(600):
        m = {}
        for p in PLANETS:
            r = rng.random()
            if r < 0.1:
                continue
            m[p] = rng.choice([rng.randint(1, 12), rng.randint(1, 12), rng.randint(1, 12), 5.0, None, 0, 13])
        debts.append({"in": enc(m), "out": err(lambda: eng.get_debts(m))})
    jan = [[n, s, err(lambda: pp.get_janma_pakshi(n, s))] for n in range(-2, 31) for s in (True, False)]
    base = datetime.datetime(2026, 1, 1, 6, 30)
    rows = []
    for k in range(1500):
        sr = base + datetime.timedelta(days=rng.randint(0, 400), seconds=rng.randint(-3600, 3600),
                                       microseconds=rng.randint(0, 999999))
        ss = sr + datetime.timedelta(seconds=rng.uniform(9 * 3600, 14 * 3600))
        nsr = ss + datetime.timedelta(seconds=rng.uniform(9 * 3600, 14 * 3600))
        if k % 97 == 5:
            ss = sr
        if k % 89 == 7:
            nsr = ss
        dtv = sr + datetime.timedelta(seconds=rng.uniform(-6 * 3600, 30 * 3600))
        if k % 50 == 3:
            dtv = ss
        nak = rng.randint(-1, 29)
        bs = rng.random() < 0.5
        wd = rng.randint(-8, 8)
        cs = rng.choice([None, True, False])
        rows.append({"a": enc([dtv, sr, ss, nsr, nak, bs, wd, cs]),
                     "out": err(lambda: pp.calculate_panchapakshi(dtv, sr, ss, nsr, nak, bs, wd, cs))})
    OUTD["debts_panchapakshi"] = {"debts": debts, "jan": jan, "rows": rows}


# --- tajika/yogas.py ---------------------------------------------------------
def _sort_contacts(v):
    """Kuttha contact lists come from set iteration (hash-seed order) in
    Python; they are stored sorted and the Dart test sorts them too."""
    if isinstance(v, dict):
        return {k: (sorted(x) if k in ("benefic_contacts", "malefic_contacts") and isinstance(x, list)
                    else _sort_contacts(x)) for k, x in v.items()}
    if isinstance(v, list):
        return [_sort_contacts(x) for x in v]
    return v


def sec_tajika_yogas():
    from astrology.tajika.yogas import TajikaYogaEngine
    eng = TajikaYogaEngine()
    seven = PLANETS[:7]
    pairs_m = ["check_ithasala", "check_easarpha", "check_nakta", "check_yamaya", "check_manau",
               "check_kamboola", "check_gairi_kamboola", "check_rudda", "check_duhphali_kutth",
               "check_dutthota_davira", "check_tambira", "check_kutta", "check_durapha",
               "calculate_all_yogas"]
    rows = []
    for k in range(300):
        pl = planets()
        if k % 3 == 0:  # tight clusters so orbs bind
            base = rng.uniform(0, 360)
            for p in seven:
                pl[p] = (base + rng.uniform(-20, 20)) % 360
        if k % 11 == 4:
            pl["Moon"] = rng.randint(0, 11) * 30 + 29.5
        if k % 13 == 6:
            del pl[rng.choice(seven)]
        ctx = {"planets": pl}
        if k % 2:
            ctx["houses"] = {p: rng.choice([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, None]) for p in pl}
            if k % 10 == 1:
                ctx["houses"] = {p: rng.choice([3, 6, 9, 12]) for p in pl}
            if k % 10 == 3:
                ctx["houses"] = {p: rng.choice([1, 2, 4, 5, 7, 8, 10, 11]) for p in pl}
        if k % 4 == 1:
            ctx["retrograde_list"] = rng.sample(seven, rng.randint(0, 3))
        if k % 5 == 2:
            ctx["asc_lon"] = lonv()
        if k % 7 == 3:
            ctx["planetary_states"] = {p: {"is_retrograde": rng.random() < 0.3} for p in seven}
        prs = [tuple(rng.sample(seven, 2)) for _ in range(3)] + [("Moon", rng.choice(seven)),
                                                                 (rng.choice(seven), "Rahu")]
        out = []
        for L, K in prs:
            res = {m: err(lambda: getattr(eng, m)(L, K, ctx)) for m in pairs_m}
            if k % 6 == 0:
                res["analyze"] = err(lambda: _sort_contacts(eng.analyze(L, K, ctx)))
            out.append([L, K, res])
        glob = {"khallasara": err(lambda: eng.check_khallasara(ctx)),
                "ikkavala": err(lambda: eng.check_ikkavala(ctx)),
                "induvara": err(lambda: eng.check_induvara(ctx))}
        rows.append({"ctx": enc(ctx), "pairs": out, "glob": glob})
    misc = {"aspect": [[a, b, eng.get_tajika_aspect(a, b)] for a in range(-2, 14) for b in range(-2, 14)],
            "rank": [[p, eng.get_planet_speed_rank(p)] for p in PLANETS + ["Foo"]],
            "orb": [[a, b, enc(eng.get_mean_deeptamsha(a, b))] for a in PLANETS + ["Foo"] for b in PLANETS],
            "kh_none": [err(lambda: eng.check_khallasara()), err(lambda: eng.check_khallasara({}))]}
    OUTD["tajika_yogas"] = {"rows": rows, "misc": misc}


# --- bhrigu/engine.py, jaimini/lagnas.py, kp/aspects.py, non_sage_nadi.py ---
def sec_small4():
    from astrology.bhrigu import engine as be
    from astrology.jaimini import lagnas as jg
    from astrology.kp import aspects as ka
    from astrology.nadi_systems.non_sage_nadi import NonSageNadi
    bh = []
    for k in range(400):
        pl = {p: lonv() for p in PLANETS if rng.random() > 0.1}
        if k % 9 == 4:
            pl = {p: (v + 360 * rng.choice([-1, 1, 2])) for p, v in pl.items()}
        asc = lonv()
        bh.append({"pl": enc(pl), "asc": enc(asc), "out": err(lambda: be.get_bhrigu_permutation_keys(pl, asc))})
    bcp = []
    for a in range(-3, 15):
        for age in [-13.5, -0.5, 0.0, 0.99, 11.999, 12.0, 37.4, 100.0, rng.uniform(0, 120),
                    float("nan"), float("inf")]:
            bcp.append([a, enc(age), err(lambda: be.calculate_bhrigu_chakra_paddhati(a, age))])
    vl = [[a, b, jg.get_varnada_lagna_sign(a, b)] for a in range(-13, 26) for b in range(-13, 26)]
    lg = []
    base = datetime.datetime(2026, 3, 1, 6, 0)
    for k in range(600):
        L, S, M = lonv(), lonv(), lonv()
        if k % 10 == 3:
            L, S, M = L - 360, S + 720, -M
        sr = base + datetime.timedelta(days=rng.randint(0, 300), microseconds=rng.randint(0, 10**12))
        bd = sr + datetime.timedelta(microseconds=rng.randint(-10**11, 10**11))
        lg.append({"a": enc([L, S, M, bd, sr]),
                   "out": err(lambda: jg.calculate_all_jaimini_lagnas(L, S, M, bd, sr))})
    tb = []
    for k in range(300):
        s0, d, r = lonv() * rng.choice([1, -1, 3]), rng.uniform(-3000, 3000), rng.choice([0.5, 1.25, 75.0, 0.25, -2.0])
        tb.append([enc(s0), enc(d), enc(r), err(lambda: jg.calculate_time_based_lagna(s0, d, r)),
                   err(lambda: jg.calculate_pranapada_lagna_longitude(s0, d)),
                   err(lambda: jg.calculate_sree_lagna_proportional(s0, d)),
                   err(lambda: jg.calculate_indu_lagna(s0, d)),
                   jg.is_odd_sign(int(d) % 50 - 25)])
    kp = []
    for k in range(300):
        pl = {p: lonv() for p in PLANETS if rng.random() > 0.15}
        if k % 3 == 0:
            b = rng.uniform(0, 360)
            for p in list(pl):
                pl[p] = (b + rng.choice([0, 60, 90, 120, 180, 240]) + rng.uniform(-9, 9)) % 360
        cusps = [lonv() for _ in range(rng.choice([12, 12, 0, 5]))]
        orb = rng.choice([6.0, 8.0, 0.0, 12.5])
        kp.append({"pl": enc(pl), "cusps": enc(cusps), "orb": enc(orb),
                   "pa": err(lambda: ka.calculate_planetary_aspects(pl)),
                   "pao": err(lambda: ka.calculate_planetary_aspects(pl, orb)),
                   "ha": err(lambda: ka.calculate_house_aspects(cusps, pl)),
                   "hao": err(lambda: ka.calculate_house_aspects(cusps, pl, orb))})
    nn = NonSageNadi()
    ns = []
    for k in range(300):
        pl = {p: lonv() for p in PLANETS if rng.random() > 0.15}
        bd = {"ascendant": lonv() * rng.choice([1, 1, 2, -1]), "planets": pl}
        tgt = rng.choice(PLANETS + ["Foo"])
        ns.append({"bd": enc(bd), "t": tgt, "ck": err(lambda: nn.calculate_chandra_kala_nadi(bd)),
                   "pn": err(lambda: nn.calculate_planetary_nadi(tgt, bd))})
    ns.append({"bd": enc({}), "t": "Sun", "ck": err(lambda: nn.calculate_chandra_kala_nadi({})),
               "pn": err(lambda: nn.calculate_planetary_nadi("Sun", {}))})
    OUTD["small4"] = {"bh": bh, "bcp": bcp, "vl": vl, "lg": lg, "tb": tb, "kp": kp, "ns": ns}


# --- nadi/transits.py, jaimini/transits.py ----------------------------------
def sec_transits():
    from astrology.nadi import transits as nt
    from astrology.jaimini import transits as jt
    extra = ["Ascendant", "Uranus", "Neptune", "Pluto"]
    rows = []
    for k in range(500):
        def pls(drop):
            m = {p: lonv() for p in PLANETS if rng.random() > drop}
            for e in extra:
                if rng.random() < 0.15:
                    m[e] = lonv()
            if k % 17 == 5:
                m = {p: v + 360 * rng.choice([-1, 1]) for p, v in m.items()}
            return m
        nat, tr, d9 = pls(0.05), pls(0.1), pls(0.1)
        if k % 4 == 0:  # tight amsha matches
            for p in ("Jupiter", "Saturn", "Rahu", "Ketu"):
                if p in tr and nat:
                    q = rng.choice(list(nat))
                    tr[p] = (nat[q] + rng.choice([0, 120, 240]) + rng.uniform(-0.04, 0.04)) % 360
        asc, ascd9 = lonv(), lonv()
        age = rng.choice([rng.uniform(0, 100), -5.5, 0.0, 12.0, float("nan")])
        g = rng.choice(["Male", "Female", "x"])
        rows.append({"nat": enc(nat), "tr": enc(tr), "d9": enc(d9), "asc": enc(asc), "ascd9": enc(ascd9),
                     "age": enc(age), "g": g,
                     "bnn": err(lambda: nt.analyze_bnn_transits(nat, tr)),
                     "dir": err(lambda: nt.check_directional_transit(tr, nat)),
                     "ntr": err(lambda: nt.check_navamsa_tulya_rasi_transit(tr, nat, d9, asc)),
                     "a600": err(lambda: nt.check_600_amsha_transit(tr, nat)),
                     "prog": err(lambda: nt.check_bhrigu_progression(nat, age)),
                     "al": err(lambda: jt.check_arudha_lagna_transit(tr, nat, asc)),
                     "kl": err(lambda: jt.check_karakamsha_transit(tr, nat, d9)),
                     "ul": err(lambda: jt.check_upapada_transit(tr, nat, asc)),
                     "am": err(lambda: jt.check_amsha_lagna_transit(tr, ascd9)),
                     "tri": err(lambda: jt.check_trinity_transit(tr, nat, asc)),
                     "trig": err(lambda: jt.check_trinity_transit(tr, nat, asc, g))})
    dirs = [[i, nt.get_direction(i)] for i in range(-2, 14)]
    OUTD["transits"] = {"rows": rows, "dirs": dirs}


# --- nadi/engine.py ----------------------------------------------------------
def sec_nadi_engine():
    from astrology.nadi import engine as ne
    prog = []
    for k in range(300):
        n, l, a = rng.choice(PLANETS + ["Foo"]), lonv(), rng.choice([rng.uniform(-10, 100), 0.0, float("nan")])
        prog.append([n, enc(l), enc(a), err(lambda: ne.calculate_nadi_progression(n, l, a))])
    d150 = []
    for k in range(1500):
        l = rng.choice([lonv(), lonv() + 360, -lonv(), rng.randint(0, 11) * 30 + 15.0,
                        rng.randint(0, 11) * 30 + rng.randint(0, 149) * 0.2, float("inf")])
        d150.append([enc(l), err(lambda: ne.calculate_d150_nadiamsa(l))])
    p600 = []
    for k in range(200):
        bd = {"planets": {p: lonv() for p in PLANETS if rng.random() > 0.1}}
        a = rng.choice([rng.uniform(-10, 100), 0.0, 33.0])
        p600.append([enc(bd), enc(a), err(lambda: ne.calculate_nadiamsa_600_progression(bd, a))])
    p600.append([enc({}), enc(1.0), err(lambda: ne.calculate_nadiamsa_600_progression({}, 1.0))])
    OUTD["nadi_engine"] = {"prog": prog, "d150": d150, "p600": p600}


SECTIONS = [sec_jaimini_yogas, sec_jaimini_strength_longevity, sec_dasha_engine,
            sec_tajika_small, sec_numerology_nadi_core, sec_exporters,
            sec_debts_panchapakshi, sec_tajika_yogas, sec_small4,
            sec_transits, sec_nadi_engine]
for s in SECTIONS:
    s()
with gzip.open(OUT, "wt") as fh:
    json.dump(OUTD, fh)
print(OUT, os.path.getsize(OUT))
