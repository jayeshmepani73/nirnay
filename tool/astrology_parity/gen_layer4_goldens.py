"""Golden fixtures for modules ported after layer 3:
astrology/astronomy/surya_siddhanta.py, astrology/panchanga/dharma_sindhu.py,
mahadiksha_guidance.py and shraddha/{shannavati_category,
shannavati_tradition_profile, shraddha_kala_calculator}.py and
muhurta_chintamani.py, festival_engine.py, pc_string_en.py,
festival_family_orchestrator.py and shraddha/shannavati_catalog.py (no kernel) and astronomy/service.py and
astronomy/retro_combust.py (need de440.bsp, astrology's default kernel).

The panchanga/muhurta/* calculators go to one gzip file per module under
test/fixtures/astrology/muhurta/ (the lagna table needs de440.bsp); the rest
goes to layer4_goldens.json.gz. gzip is lossless and written with mtime 0.

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_layer4_goldens.py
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

from astrology.astronomy import surya_siddhanta as ss  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "layer4_goldens.json.gz")
rng = random.Random(20261021)


def enc(v):
    if isinstance(v, bool) or v is None or isinstance(v, (int, str)):
        return v
    if isinstance(v, float):
        return {"f": repr(v)}
    if isinstance(v, (list, tuple)):
        return [enc(x) for x in v]
    if isinstance(v, (set, frozenset)):
        return {"set": sorted((enc(x) for x in v), key=lambda x: json.dumps(x, sort_keys=True))}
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
        return {"error": type(e).__name__}


G = {}

# ---- astrology/astronomy/surya_siddhanta.py --------------------------------
e = ss.SuryaSiddhantaEngine()
vj = ss.VedangaJyotishaEngine()
G["ss_consts"] = enc({"REVOLUTIONS_MAHAYUGA": e.REVOLUTIONS_MAHAYUGA, "MANDOCCA": e.MANDOCCA,
                      "DAYS_IN_MAHAYUGA": e.DAYS_IN_MAHAYUGA, "MANDA_PARIDHI": e.MANDA_PARIDHI,
                      "SHIGHRA_PARIDHI": e.SHIGHRA_PARIDHI, "KALI_EPOCH_JD": e.KALI_EPOCH_JD,
                      "JYA_TABLE": e.JYA_TABLE})
G["vj_consts"] = enc([vj.SOLAR_YEARS_PER_YUGA, vj.CIVIL_DAYS_PER_YUGA, vj.LUNAR_MONTHS_PER_YUGA,
                      vj.TITHIS_PER_YUGA, vj.SIDEREAL_MONTHS_PER_YUGA, vj.NAKSHATRA_SECTORS_MOON,
                      vj.NAKSHATRA_SECTORS_SUN, vj.ADHIKA_MASA_PER_YUGA, vj.TITHI_DURATION_DAYS,
                      vj.KSHAYA_TITHI_INTERVAL, vj.NAKSHATRA_DURATION_DAYS])
angles = [0.0, -0.0, 3.75, 3.7499999999999996, 90.0, 89.99999999999999, 90.00000000000001, 180.0,
          270.0, 360.0, -90.0, 1e-300, -1e-300, 1e16, 1e300, 359.99999999999994, 225 / 60.0]
angles += [k * 3.75 + d for k in range(-100, 100) for d in (0.0, 1e-12, -1e-12)]
angles += [rng.uniform(-1e4, 1e4) for _ in range(800)]
G["jya"] = [[enc(a), err(lambda: e._get_jya(a))] for a in angles]
names = list(e.REVOLUTIONS_MAHAYUGA) + ["Rahu", "Pluto", ""]
ahs = [0.0, 1.0, -1.0, 1830.0, 1829.9999999999998, 1e-300, 1.8e6, 1.86e6, 1.9e6, -1e5, 1e9]
ahs += [rng.uniform(1.0e6, 2.1e6) for _ in range(300)] + [rng.uniform(-1e7, 1e7) for _ in range(100)]
mlon = []
for a in ahs:
    mlon.append([enc(a), enc(e.calculate_ahargana(a)),
                 [[n, err(lambda: e.calculate_mean_longitude(n, a)),
                   err(lambda: e.calculate_true_longitude(n, a))] for n in names],
                 err(lambda: vj.generate_full_report(a))])
G["ss_ahargana"] = mlon
eq = []
for _ in range(500):
    n = rng.choice(names)
    x, y = rng.uniform(-720, 720), rng.uniform(-720, 720)
    eq.append([n, enc(x), enc(y), err(lambda: e._manda_equation(n, x, y)),
               err(lambda: e._shighra_equation(n, x, y)),
               err(lambda: e._interpolate_paridhi(x, y, x - y))])
G["ss_eq"] = eq
dts = [datetime.datetime(2026, 10, 21, 12, 0, 0), datetime.datetime(1, 1, 1),
       datetime.datetime(9999, 12, 31, 23, 59, 59), datetime.datetime(500, 2, 28, 6, 30),
       datetime.datetime(1582, 10, 15), datetime.datetime(1582, 10, 4, 23, 59, 59),
       datetime.datetime(2000, 1, 1, 12, tzinfo=datetime.timezone.utc),
       datetime.datetime(2000, 2, 29, 18, 45, 30, 999999)]
dts += [datetime.datetime(rng.randint(1, 9999), rng.randint(1, 12), rng.randint(1, 28),
                          rng.randint(0, 23), rng.randint(0, 59), rng.randint(0, 59),
                          rng.choice([0, rng.randint(0, 999999)])) for _ in range(300)]
G["ss_ephemeris"] = [[enc(d), err(lambda: ss.generate_ancient_ephemeris(d))] for d in dts]

# ---- astronomy/service.py --------------------------------------------------
from astronomy.service import AstronomyService  # noqa: E402

ZONES = ["Asia/Kolkata", "UTC", "America/New_York", "Europe/London", "Australia/Lord_Howe",
         "Asia/Kathmandu", "Pacific/Chatham", "America/St_Johns", "Europe/Moscow", "Asia/Calcutta"]


def svc_birth():
    y = rng.randint(1600, 2600)
    b = {"year": y, "month": rng.randint(1, 12), "day": rng.randint(1, 28),
         "hour": rng.randint(0, 23), "minute": rng.randint(0, 59), "second": rng.randint(0, 59),
         "timezone": rng.choice(ZONES), "latitude": rng.uniform(-66, 66),
         "longitude": rng.uniform(-180, 180)}
    r = rng.random()
    if r < 0.1:
        b["year"] = str(b["year"])
        b["latitude"] = repr(b["latitude"])
    elif r < 0.2:
        b["hour"] = float(b["hour"]) + 0.75
        b["latitude"] = rng.randint(-60, 60)
    return b


svc = []
fixed = [
    {"year": 2002, "month": 9, "day": 16, "hour": 23, "minute": 55, "second": 40,
     "timezone": "Asia/Kolkata", "latitude": 23.25, "longitude": 69.666667},
    {"year": 2026, "month": 3, "day": 8, "hour": 2, "minute": 30, "second": 0,
     "timezone": "America/New_York", "latitude": 40.7, "longitude": -74.0},
    {"year": 2026, "month": 11, "day": 1, "hour": 1, "minute": 30, "second": 0,
     "timezone": "America/New_York", "latitude": 40.7, "longitude": -74.0},
    {"year": 2000, "month": 1, "day": 1, "hour": 12, "minute": 0, "second": 0,
     "timezone": "UTC", "latitude": 78.2, "longitude": 15.6},
    {"year": 2000, "month": 1, "day": 1, "hour": 12, "minute": 0, "second": 0,
     "timezone": "UTC", "latitude": 89.9, "longitude": 0.0},
    {"year": 1549, "month": 6, "day": 1, "hour": 0, "minute": 0, "second": 0,
     "timezone": "UTC", "latitude": 0.0, "longitude": 0.0},
    {"year": 2026, "month": 2, "day": 30, "hour": 0, "minute": 0, "second": 0,
     "timezone": "UTC", "latitude": 0.0, "longitude": 0.0},
    {"year": 2026, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": 0,
     "timezone": "UTC", "longitude": 0.0},
]
for b in fixed + [svc_birth() for _ in range(160)]:
    s = AstronomyService()
    mode = rng.choice(["mean", "MEAN", "true", "True", "other"])
    tol = rng.choice([1e-6, 0.0, 0.5, 1.0, 1e-12, 0.1234567890123456])
    svc.append([enc(b), mode, enc(tol), err(lambda: s.to_julian_day_utc(b)),
                err(lambda: s.get_planets(b)), err(lambda: s.get_planetary_states(b, mode, tol)),
                err(lambda: s.get_ascendant(b)), err(lambda: s._birth_cache_key(b)),
                enc(list(s.planetary_state_cache.keys())), enc(list(s.ayanamsa_cache.keys()))])
G["svc"] = svc
s = AstronomyService()
seq = []
for i in range(2101):
    b = {"year": 2000, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": i % 60,
         "timezone": "UTC", "latitude": float(i), "longitude": 0.0}
    seq.append(enc(b))
    s.to_julian_day_utc(b)
G["svc_trim"] = [seq, len(s.julian_day_cache), list(s.julian_day_cache.keys())[:3],
                 list(s.julian_day_cache.keys())[-1]]

# ---- astronomy/retro_combust.py --------------------------------------------
from astronomy import jme_compat as jmc  # noqa: E402
from astronomy import retro_combust as rc  # noqa: E402

G["rc_planet_ids"] = enc(rc.PLANET_IDS)
G["rc_sep"] = [[enc(a), enc(b), enc(rc.minimal_angular_separation(a, b))]
               for a, b in [(0.0, 180.0), (-0.0, 360.0), (359.99999999999994, 0.0), (1e300, 5.0)]
               + [(rng.uniform(-1e4, 1e4), rng.uniform(-1e4, 1e4)) for _ in range(500)]]
rcs = []
flag_opts = [None, jmc.FLG_JME | jmc.FLG_SIDEREAL | jmc.FLG_SPEED, jmc.FLG_JME | jmc.FLG_SPEED,
             jmc.FLG_JME | jmc.FLG_SIDEREAL]
jds = [2451545.0, 2268923.5, 2268923.4, 2670000.5, 2670700.5] + [rng.uniform(2305447.5, 2670000.5) for _ in range(400)]
for jd in jds:
    un = rng.choice(["mean", "true", "MEAN", ""])
    tol = rng.choice([1e-6, 0.0, 0.05, 1.0])
    fl = rng.choice(flag_opts)
    mode = rng.choice([jmc.SIDM_LAHIRI, jmc.SIDM_TRUE_CITRA])
    jmc.set_sid_mode(mode)
    rcs.append([enc(jd), un, enc(tol), fl, mode,
                err(lambda: rc.compute_retrograde_and_combust(jd, un, tol, fl))])
G["rc"] = rcs

# ---- astrology/panchanga/dharma_sindhu.py ----------------------------------
from astrology.panchanga import dharma_sindhu as ds  # noqa: E402

K = ds.KalaNirnayaEngine
G["ds_consts"] = enc([K.GHATI_IN_MINUTES, K.PALA_IN_SECONDS, K.GHATIKA_PER_DAY, K.ARUNODAYA_GHATIKAS,
                      K.ARUNODAYA_MINUTES, K.SANKRANTI_PUNYA_KAAL, K.TITHI_NAMES, K.FESTIVAL_RULES])


def jd_near(base):
    return base + rng.choice([0.0, 0.0, -0.0667, 0.0667, -1.0, 1.0, rng.uniform(-2, 2), -0.06666666666666667])


def opt(v):
    return None if rng.random() < 0.3 else v


ds_rows = []
for _ in range(1500):
    eng = K() if rng.random() < 0.5 else K(rng.uniform(-90, 90), rng.uniform(-180, 180))
    sr = rng.uniform(2400000, 2500000)
    nsr = sr + rng.choice([1.0, 0.99, 1.01, 0.0, -0.5, rng.uniform(0.9, 1.1)])
    ts, te = jd_near(sr), jd_near(nsr)
    pe, ps = jd_near(sr), opt(jd_near(sr - 1))
    ss = sr + rng.uniform(0.3, 0.7)
    psr = opt(sr - rng.choice([1.0, 0.98]))
    de, tsr = opt(jd_near(nsr)), opt(jd_near(nsr + 1))
    fv = rng.choice([None, True, False])
    tn = rng.choice([11, 11, 11, rng.randint(-20, 40)])
    trad = rng.choice(["Vaishnava", "Smarta", "Other"])
    sname = rng.choice(list(K.SANKRANTI_PUNYA_KAAL) + ["Unknown"])
    fname = rng.choice(list(K.FESTIVAL_RULES) + ["Unknown"])
    sj = sr + rng.uniform(-0.6, 1.2)
    mins = rng.choice([rng.uniform(0, 5000), rng.uniform(-500, 0), 0.0, 24.0, 23.999999999999996])
    ins = [eng.latitude, eng.longitude, tn, ts, te, pe, sr, ss, nsr, psr, de, tsr, ps, fv, trad, sname, sj,
           fname, mins]
    ds_rows.append([enc(ins),
                    err(lambda: eng._minutes_to_ghati_pala(mins)),
                    err(lambda: eng.determine_ekadashi(ts, te, pe, te, sr, nsr, trad, psr, de, tsr, ps, fv)),
                    err(lambda: eng.calculate_punya_kaal(sname, sj, sr, ss)),
                    err(lambda: eng.resolve_festival_date(fname, ts, te, sr, ss, nsr, psr, de, tsr, ps)),
                    err(lambda: eng.generate_kala_nirnaya_report(tn, ts, te, pe, sr, ss, nsr, psr, de, tsr, ps, fv))])
G["ds"] = ds_rows

# ---- panchanga/mahadiksha_guidance.py, panchanga/shraddha/* -----------------
import itertools  # noqa: E402

from astrology.panchanga.mahadiksha_guidance import MahadikshaGuidance  # noqa: E402
from astrology.panchanga.shraddha.shannavati_category import ShannavatiCategory  # noqa: E402
from astrology.panchanga.shraddha.shannavati_tradition_profile import (  # noqa: E402
    ShannavatiTraditionProfile,
)
from astrology.panchanga.shraddha.shraddha_kala_calculator import ShraddhaKalaCalculator  # noqa: E402

G["mg_rules"] = enc(MahadikshaGuidance.rules())
keys = ["guru_asta", "shukra_asta", "adhika_masa", "varsha_ritu",
        "eclipse_exception_for_eclipse_related_diksha"]
mg = []
for bits in itertools.product([None, False, True], repeat=5):
    ctx = {k: b for k, b in zip(keys, bits) if b is not None}
    mg.append([enc(ctx), enc(MahadikshaGuidance.evaluate(ctx))])
for ctx in [{"guru_asta": 1, "eclipse_exception_for_eclipse_related_diksha": "yes"},
            {"shukra_asta": 0.0, "adhika_masa": "", "varsha_ritu": [1],
             "eclipse_exception_for_eclipse_related_diksha": 0}, {"other": True}]:
    mg.append([enc(ctx), enc(MahadikshaGuidance.evaluate(ctx))])
G["mg_eval"] = mg
G["enums_shr"] = {
    "ShannavatiCategory": [[m.name, m.value, str(m)] for m in ShannavatiCategory],
    "ShannavatiTraditionProfile": [[m.name, m.value, str(m)] for m in ShannavatiTraditionProfile],
}
G["enums_shr_of"] = [[v, err(lambda: ShannavatiCategory(v)), err(lambda: ShannavatiTraditionProfile(v))]
                     for v in ["amavasya", "purvedyu", "dharma_sindhu", "modern_named", "AMAVASYA", ""]]
calc = ShraddhaKalaCalculator()
vals = [None, True, False, 0, 1, 2451545, 2451545.25, "2451545.5", " 2451545.75\n", "2_451_545.0",
        "1.", ".5", "1e5", "1.E5", "inf", "-Infinity", "nan", "NaN", "abc", "", "1__0", "_1",
        "1_", "0x10", "١٢٣", [], {}]
sk = []
for _ in range(600):
    r = rng.random()
    if r < 0.05:
        det = {}
    elif r < 0.1:
        det = {"Resolution_Context": rng.choice([None, {}, 0, "", False])}
    else:
        ctx = {}
        if rng.random() < 0.9:
            ctx["sunrise_jd"] = rng.choice(vals) if rng.random() < 0.3 else rng.uniform(2.3e6, 2.6e6)
        if rng.random() < 0.9:
            sr0 = ctx.get("sunrise_jd")
            ctx["sunset_jd"] = (rng.choice(vals) if rng.random() < 0.3 or not isinstance(sr0, float)
                                else sr0 + rng.choice([0.0, -0.1, rng.uniform(0.2, 0.8)]))
        det = {"Resolution_Context": ctx}
    sk.append([enc(det), err(lambda: calc.kutapa(det)), err(lambda: calc.rauhina(det)),
               err(lambda: calc.aparahna(det)), err(lambda: calc.shraddha_muhurta_panchaka(det))])
G["shr_kala"] = sk
G["py_float"] = [[enc(v), err(lambda: float(v))] for v in vals[:-2] + [
    "+1.5e-3", "  -0  ", "1e400", "-1e400", "4.9e-324", "2.4703282292062328e-324", "0.1",
    "1.7976931348623157e308", "infinity", "+inf", "iNF", "-nan", "1e", "e5", ".", "+.e1", "1.5_0",
    "1_0.5", "1e1_0", "\t3\r", "\u20093"]]

# ---- panchanga/muhurta_chintamani.py ---------------------------------------
from astrology.panchanga import muhurta_chintamani as mc  # noqa: E402

A, H = mc.AshtakootaEngine, mc.HemadriRemedialEngine
G["mc_consts"] = enc([A.NAKSHATRA_RASHI, A.NAKSHATRA_TO_RASHI, A.RASHI_VARNA, A.RASHI_VASHYA,
                      A.NAKSHATRA_YONI, [list(p) for p in sorted(A.YONI_ENEMY_PAIRS)], A.NAKSHATRA_GANA,
                      A.NAKSHATRA_NADI, A.RASHI_LORD, [[list(k), v] for k, v in A.GRAHA_MAITRI.items()],
                      sorted(A.BHAKOOT_DOSHA_OFFSETS), H.SHADBALA_THRESHOLDS, sorted(H.DUSTHANA_HOUSES),
                      H.DANA_PRESCRIPTIONS, [[k, v] for k, v in H.TITHI_VRATAS.items()]])
ae = A()
G["mc_ashta"] = [[b, gr, err(lambda: ae._get_rashi(b)), err(lambda: ae.calculate_ashtakoota(b, gr))]
                 for b in range(-29, 30) for gr in range(-29, 30)]
he = H()
planets = list(H.SHADBALA_THRESHOLDS) + ["Rahu", ""]
hr = []
for _ in range(400):
    pdata = [{"planet": rng.choice(planets),
              "shadbala": rng.choice([rng.uniform(200, 500), rng.randint(200, 500), 390, 390.0, 299.99999999999994]),
              "house": rng.choice([rng.randint(0, 13), 6.0, 8.0, 7.5, -6])} for _ in range(rng.randint(0, 4))]
    t = rng.choice([rng.randint(-2, 17), 11.0, 4.5])
    hr.append([enc(pdata), enc(t), err(lambda: he.generate_full_remedial_report(pdata, t))])
G["mc_hemadri"] = hr

# ---- panchanga/festival_engine.py ------------------------------------------
from astrology.panchanga.festival_engine import FestivalRuleEngine  # noqa: E402

fe = FestivalRuleEngine()
KK = ["sunrise", "madhyahna", "aparahna", "pradosha", "nishitha", "midnight", "moonrise", "other"]
NAKS = ["Rohini", "rohini", "Shravana", "Ashwini", ""]


def fe_day(sr):
    ctx = {}
    for k, v in [("sunrise_jd", sr), ("sunset_jd", sr + rng.uniform(0.4, 0.6)),
                 ("next_sunrise_jd", sr + 1.0), ("prev_tithi_end_jd", sr + rng.uniform(-0.5, 0.5)),
                 ("moonrise_jd", sr + rng.uniform(0, 1))]:
        if rng.random() < 0.9:
            ctx[k] = rng.choice([v, v, v, int(v)])
    ints = []
    t = sr - rng.uniform(0, 1)
    for _ in range(rng.randint(0, 3)):
        e = t + rng.uniform(0.6, 1.2)
        ints.append({"index": rng.randint(1, 30), "start_jd": t, "end_jd": e})
        t = e
    if rng.random() < 0.2 and ints:
        ints.append(dict(ints[0]))
    ctx["tithi_intervals"] = ints
    d = {"Resolution_Context": ctx}
    if rng.random() < 0.8:
        d["Nakshatra"] = {"name": rng.choice(NAKS)}
    return d


fe_rows = []
for _ in range(1500):
    sr = rng.uniform(2400000, 2500000)
    today, tomorrow = fe_day(sr), fe_day(sr + 1.0)
    if rng.random() < 0.05:
        today = {}
    pool = [i["index"] for i in today.get("Resolution_Context", {}).get("tithi_intervals", [])]
    rule = {}
    if rng.random() < 0.95:
        rule["tithi"] = rng.choice(pool + [rng.randint(1, 30)]) if pool else rng.randint(1, 30)
    for k, opts in [("paksha", ["Shukla", "Krishna", "Both"]), ("karmakala_type", KK),
                    ("vriddhi_preference", ["first", "last"]), ("kshaya_preference", ["first", "last"]),
                    ("prefer_first_karmakala", [True, False, 0, 1]), ("nakshatra", NAKS),
                    ("weekday", [0, 1, 6, "3", 3.0])]:
        if rng.random() < 0.5:
            rule[k] = rng.choice(opts)
    date = datetime.date(rng.randint(1, 9998), rng.randint(1, 12), rng.randint(1, 28))
    fe_rows.append([enc(rule), [date.year, date.month, date.day], enc(today), enc(tomorrow),
                    err(lambda: fe.resolve_major_festival("Fest", rule, date, today, tomorrow)),
                    err(lambda: fe.resolve_nakshatra_based_festival("Fest", rule, date, today, tomorrow))])
G["festival_engine"] = fe_rows

# ---- panchanga/pc_string_en.py ---------------------------------------------
from astrology.panchanga.pc_string_en import PC_STRING_EN  # noqa: E402

G["pc_string_en"] = enc(PC_STRING_EN)

# ---- panchanga/festival_family_orchestrator.py ------------------------------
from astrology.panchanga.festival_family_orchestrator import FestivalFamilyOrchestrator  # noqa: E402


def errm(fn):
    try:
        return enc(fn())
    except (Exception, SystemExit) as e:  # noqa: BLE001
        return {"error": type(e).__name__, "message": str(e)}


# Rules for the rule-carrying variant (the shipped class has none).
FFO_RULES = {
    "holika_dahan": {"tithi": 15, "paksha": "Shukla", "karmakala_type": "night"},
    "holi": {"tithi": 1, "paksha": "Krishna"},
    "janmashtami": {"tithi": 8, "paksha": "Krishna"},
    "dahi_handi": {},
    "dhanteras": {"tithi": "13", "paksha": "Krishna", "karmakala_type": "pradosha"},
    "diwali": {"tithi": 15.0, "paksha": "Krishna"},
    "chhath_day1": {"paksha": "Shukla"},
}


class FfoWithRules(FestivalFamilyOrchestrator):
    def get_event_rule(self, rule_key, tradition, region):
        return FFO_RULES.get(rule_key)

    def get_default_rule_for_tradition(self, rule_key, tradition):
        return {"tithi": 8} if tradition == "Bengali" else None


def ffo_sunrise():
    roll = rng.random()
    if roll < 0.7:
        h = rng.randint(1, 12)
        return (f"{rng.randint(1, 28):02d}/{rng.randint(1, 12):02d}/{rng.randint(1000, 9999)} "
                f"{h:02d}:{rng.randint(0, 59):02d}:{rng.randint(0, 59):02d} {rng.choice(['AM', 'PM', 'am', 'Pm'])}")
    return rng.choice([
        "5/3/2026 6:41:2 pm", " 5/03/2026 06:41:02 AM", "31/02/2026 06:41:02 AM",
        "29/02/2024 12:00:00 PM", "29/02/2023 12:00:00 PM", "05/03/2026 06:41:02 AMx",
        "05/03/2026  06:41:60 PM", "05/03/2026 06:41:61 AM", "05/03/2026 06:41:62 AM",
        "x", "05/03/26 06:41:02 AM", "05/03/2026\t12:00:00 am", "\u0665/03/2026 06:41:02 AM",
        "05/03/2026 06:41:02\u2003AM", "05/03/\uff12\uff10\uff12\uff16 06:41:02 AM",
        "05/03/2026 0\u0665:41:02 AM", "05/03/2026 00:41:02 AM", "05/13/2026 06:41:02 AM",
        "05/03/0000 06:41:02 AM", "05/03/2026 6:41:02AM", "05/03/2026 06:41:02 PM \U0001F600",
        "\U0001F600", "31/12/9999 11:59:59 PM", "01/01/0001 12:00:00 AM", 2026, 1.5,
    ])


def ffo_day():
    if rng.random() < 0.03:
        return None
    d = {}
    if rng.random() < 0.9:
        t = {}
        if rng.random() < 0.9:
            t["index"] = rng.choice([1, 8, 13, 15, 15, 15, 30, "15", 15.0, True])
        if rng.random() < 0.8:
            t["paksha"] = rng.choice(["Shukla", "Shukla", "Krishna", "shukla"])
        d["Tithi"] = t
    if rng.random() < 0.9:
        c = {}
        jd = rng.uniform(2400000, 2500000)
        for k in ["tithi_end_jd", "tithi_start_jd", "sunset_jd"]:
            if rng.random() < 0.85:
                c[k] = rng.choice([jd + rng.uniform(-0.5, 0.5), int(jd), str(jd)])
        if rng.random() < 0.95:
            c["sunrise_iso"] = ffo_sunrise()
        d["Resolution_Context"] = c
    return d


ffo_rows = []
for i in range(1500):
    obj = FfoWithRules() if i % 3 else FestivalFamilyOrchestrator()
    fam = rng.choice(list(FestivalFamilyOrchestrator.FESTIVAL_FAMILIES) + ["unknown"])
    days = [ffo_day() for _ in range(rng.choice([0, 1, 2, 3, 5, 9, 15]))]
    if fam == "pitru_paksha" and days:
        days = [x for x in days if x is not None]
    tradition = rng.choice([None, "", "Smarta", "Vaishnava", "Bengali"])
    region = rng.choice([None, "", "North", "South"])
    ffo_rows.append([i % 3 != 0, fam, enc(days), tradition, region,
                     errm(lambda: obj.resolve_festival_family(fam, {}, days, tradition, region))])
G["ffo_family"] = ffo_rows

ffo = FestivalFamilyOrchestrator()
ffo_misc = []
for _ in range(600):
    a, b = ffo_day() or {}, ffo_day() or {}
    ti, tt = rng.choice([1, 14, 15]), rng.choice([1, 15])
    pk = rng.choice(["Shukla", "Krishna"])
    ca, cb = a.get("Resolution_Context", {}), b.get("Resolution_Context", {})
    rule = {k: v for k, v in [("tithi", rng.choice([None, 8, "8", 9.0])), ("paksha", rng.choice([None, "Shukla", "Krishna"]))]
            if rng.random() < 0.7}
    evs = [{"observance_date": rng.choice(["2026-03-05", "2026-03-04", "2025-12-31", "\U0001F600", "\uffff"]),
            "event_name": rng.choice(["A", "B"])} for _ in range(rng.randint(0, 4))]
    ffo_misc.append([ti, tt, pk, enc(ca), enc(cb), enc(rule), enc(evs),
                     errm(lambda: ffo.is_purnima_active_during_night(ti, tt, pk, ca, cb)),
                     errm(lambda: ffo.check_tithi_match(rule, 8, "Krishna")),
                     errm(lambda: ffo.build_celebration_summary(evs)),
                     errm(lambda: ffo.get_panchang_for_offset([1, 2, 3], ti - 15))])
G["ffo_misc"] = ffo_misc
G["ffo_consts"] = [enc(FestivalFamilyOrchestrator.FESTIVAL_FAMILIES), enc(FestivalFamilyOrchestrator.EXCEPTION_LOGIC)]

# ---- panchanga/muhurta/chogadiya_calculator.py -------------------------------
import pytz  # noqa: E402

from astrology.panchanga.muhurta.chogadiya_calculator import ChogadiyaCalculator  # noqa: E402

cc = ChogadiyaCalculator()
CC_ZONES = [None, None, "Asia/Kolkata", "America/New_York", "Europe/London", "UTC", "Australia/Lord_Howe"]


def cc_dt(zone, base):
    if zone is None:
        return base
    return pytz.timezone(zone).localize(base)


CC_DT = {}

cc_rows = []
for _ in range(1500):
    zone = rng.choice(CC_ZONES)
    year = rng.choice([rng.randint(1880, 1950), rng.randint(1950, 2100), rng.randint(2, 9997)])
    base = datetime.datetime(year, rng.randint(1, 12), rng.randint(1, 28), rng.randint(4, 7),
                             rng.randint(0, 59), rng.randint(0, 59), rng.choice([0, rng.randint(0, 999999)]))
    day = datetime.timedelta(seconds=rng.uniform(30000, 50000), microseconds=rng.randint(0, 999999))
    if rng.random() < 0.02:
        day = datetime.timedelta(0)
    night = datetime.timedelta(seconds=86400) - day + datetime.timedelta(seconds=rng.uniform(-300, 300))
    sr = cc_dt(zone, base)
    ss = cc_dt(zone, base + day)
    nsr = cc_dt(zone, base + day + night)
    cur = cc_dt(zone if rng.random() < 0.98 else (None if zone else "UTC"),
                base + datetime.timedelta(seconds=rng.uniform(-20000, 110000)))
    vara = rng.choice([0, 1, 2, 3, 4, 5, 6, 6, 7, -1])
    for x in (sr, ss, nsr, cur):
        CC_DT[json.dumps(enc(x))] = x
    cc_rows.append([enc(sr), enc(ss), enc(nsr), enc(cur), vara,
                    errm(lambda: cc.calculate_chogadiya(sr, ss, nsr, cur, vara)),
                    errm(lambda: cc.calculate_chogadiya_table(sr, ss, nsr, vara))])
G["chogadiya"] = cc_rows

# ---- panchanga/muhurta/daily_periods_calculator.py --------------------------
from astrology.panchanga.muhurta.daily_periods_calculator import DailyPeriodsCalculator  # noqa: E402

dp = DailyPeriodsCalculator()
dp_rows = []
for _ in range(600):
    zone = rng.choice(CC_ZONES)
    year = rng.choice([rng.randint(1880, 1950), rng.randint(1950, 2100), rng.randint(2, 9997)])
    base = datetime.datetime(year, rng.randint(1, 12), rng.randint(1, 28), rng.randint(4, 7),
                             rng.randint(0, 59), rng.randint(0, 59), rng.choice([0, rng.randint(0, 999999)]))
    day = datetime.timedelta(seconds=rng.choice([rng.uniform(30000, 50000), 43200, 45000, 0, -100]),
                             microseconds=rng.choice([0, rng.randint(0, 999999)]))
    night = datetime.timedelta(seconds=rng.choice([86400 - day.total_seconds() + rng.uniform(-300, 300), 43200, 0]))
    prev_night = datetime.timedelta(seconds=rng.choice([rng.uniform(30000, 50000), 45000, 0, -50]))
    sr = cc_dt(zone, base)
    ss = cc_dt(zone, base + day)
    nsr = cc_dt(zone, base + day + night)
    pss = cc_dt(zone if rng.random() < 0.98 else (None if zone else "UTC"), base - prev_night)
    noon = cc_dt(zone, base + day / 2 + datetime.timedelta(seconds=rng.uniform(-100, 100)))
    vara = rng.choice([0, 1, 2, 3, 4, 5, 6, 7, -1])
    dp_rows.append([enc(sr), enc(ss), enc(nsr), enc(pss), enc(noon), vara, [
        errm(lambda: dp.calculate_abhijit_muhurta(sr, ss)),
        errm(lambda: dp.calculate_brahma_muhurta(pss, sr)),
        errm(lambda: dp.calculate_muhurta_table(sr, ss, nsr)),
        errm(lambda: dp.calculate_dur_muhurta(sr, ss, nsr, vara)),
        errm(lambda: dp.calculate_nishita_muhurta(ss, nsr)),
        errm(lambda: dp.calculate_vijaya_muhurta(sr, ss)),
        errm(lambda: dp.calculate_godhuli_muhurta(ss, nsr)),
        errm(lambda: dp.calculate_sandhya(sr, ss, nsr, noon)),
        errm(lambda: dp.calculate_daylight_fivefold_division(sr, ss)),
        errm(lambda: dp.calculate_nighttime_fivefold_division(ss, nsr)),
        errm(lambda: dp.calculate_ten_kala_division(sr, ss, nsr)),
        errm(lambda: dp.calculate_prahara(sr, ss, nsr)),
    ]])
G["daily_periods"] = dp_rows

# ---- panchanga/muhurta/hora_calculator.py ------------------------------------
from astrology.panchanga.muhurta.hora_calculator import HoraCalculator  # noqa: E402

hc = HoraCalculator()


def dec_dt(e):
    return CC_DT[json.dumps(e)]


G["hora"] = [[r[0], r[1], r[2], r[3], r[4],
              errm(lambda r=r: hc.calculate_hora(*[dec_dt(x) for x in r[:4]], r[4])),
              errm(lambda r=r: hc.calculate_hora_table(*[dec_dt(x) for x in r[:3]], r[4]))]
             for r in cc_rows]

# ---- panchanga/muhurta/inauspicious_periods_calculator.py --------------------
from astrology.panchanga.muhurta.inauspicious_periods_calculator import (  # noqa: E402
    InauspiciousPeriodsCalculator,
)

ipc = InauspiciousPeriodsCalculator()
ip_rows = []
for r in cc_rows[:600]:
    sr, ss, nsr = (dec_dt(x) for x in r[:3])
    vara = r[4]
    tithi = rng.choice([13, 12, 14])
    ip_rows.append([r[0], r[1], r[2], vara, tithi,
                    errm(lambda: ipc.calculate_bad_times(sr, ss, vara)),
                    errm(lambda: ipc.calculate_pradosha_kaal(ss, nsr, tithi))])
G["inauspicious_times"] = ip_rows

IP_ZONES = ["Asia/Kolkata", "America/New_York", "Europe/London", "UTC", "Australia/Lord_Howe", "Asia/Kathmandu"]
ip_win = []
for _ in range(1500):
    zone = rng.choice(IP_ZONES)
    roll = rng.random()
    if roll < 0.9:
        st = rng.uniform(1721426.0, 5373484.0) if rng.random() < 0.3 else rng.uniform(2400000.0, 2500000.0)
        en = st + rng.choice([rng.uniform(0.7, 1.2), rng.uniform(-0.5, 0.0), 0.0])
    else:
        st = rng.choice([1721425.0, 1721424.4, 5373484.6, 1e12, -1e12, 1e15, 2451545.0])
        en = st + rng.choice([1.0, 1e10, 2e12, float("inf")])
    sc_s = st + rng.uniform(-0.5, 0.8)
    sc_e = sc_s + rng.uniform(-0.1, 1.0)
    nak = rng.randint(-60, 60)
    typ = rng.choice(["amrita_kaal", "varjyam", "other"])
    partial = rng.choice([True, False])
    ip_win.append([nak, enc(st), enc(en), zone, enc(sc_s), enc(sc_e), typ, partial,
                   errm(lambda: ipc.calculate_varjyam(nak, st, en, zone)),
                   errm(lambda: ipc.calculate_nakshatra_period_windows(typ, nak, st, en, zone, sc_s, sc_e, partial))])
G["inauspicious_windows"] = ip_win
G["inauspicious_consts"] = [InauspiciousPeriodsCalculator.PERIOD_GHATIS,
                            enc(InauspiciousPeriodsCalculator.NAKSHATRA_AMRITA_VARJYAM_OFFSETS)]

# ---- panchanga/muhurta/lagna_table_calculator.py (de440.bsp loaded) ----------
from astrology.panchanga.muhurta.lagna_table_calculator import LagnaTableCalculator  # noqa: E402

ltc = LagnaTableCalculator(jmc)
LT_TZ = [("pytz", "Asia/Kolkata"), ("pytz", "America/New_York"), ("pytz", "Europe/London"),
         ("pytz", "UTC"), ("pytz", "Australia/Lord_Howe"), ("naive", None), ("fixed", 19800), ("fixed", -12600)]


def lt_make(kind, z, naive):
    if kind == "pytz":
        return pytz.timezone(z).localize(naive)
    if kind == "fixed":
        return naive.replace(tzinfo=datetime.timezone(datetime.timedelta(seconds=z)))
    return naive


lt_rows = []
for i in range(260):
    kind, z = rng.choice(LT_TZ)
    year = rng.choice([rng.randint(1890, 1950), rng.randint(1950, 2100), rng.randint(2, 9997)])
    base = datetime.datetime(year, rng.randint(1, 12), rng.randint(1, 28), rng.randint(4, 7),
                             rng.randint(0, 59), rng.randint(0, 59), rng.choice([0, rng.randint(0, 999999)]))
    day = datetime.timedelta(seconds=rng.uniform(30000, 50000))
    nxt = datetime.timedelta(seconds=86400 + rng.uniform(-300, 300)) if rng.random() < 0.95 else datetime.timedelta(0)
    naive = [base, base + day, base + nxt, base + datetime.timedelta(seconds=rng.uniform(-5000, 90000))]
    lat = rng.choice([rng.uniform(-60, 60), rng.uniform(-60, 60), 0.0, 66.5, 70.0, -80.0])
    lon = rng.uniform(-180, 180)
    ayan = rng.choice([rng.uniform(20, 26), 0.0, -3.5, 400.0])
    dts = [lt_make(kind, z, x) for x in naive]
    row = [kind, z, [enc(x) for x in naive], enc(lat), enc(lon), enc(ayan),
           errm(lambda: ltc.calculate_lagna(dts[3], ayan, lat, lon))]
    row.append(errm(lambda: ltc.calculate_lagna_table(dts[0], dts[1], dts[2], ayan, lat, lon))
               if i % 2 == 0 else None)
    lt_rows.append(row)
G["lagna_table"] = lt_rows

# ---- panchanga/muhurta/panchaka_rahita_table_calculator.py ------------------
from astrology.panchanga.muhurta.panchaka_rahita_table_calculator import (  # noqa: E402
    PanchakaRahitaTableCalculator,
)

prc = PanchakaRahitaTableCalculator()


def pr_intervals(lo, hi, keys):
    out = []
    t = lo - rng.uniform(0, 0.4)
    while t < hi and len(out) < 20:
        e = t + rng.uniform(0.00001, 0.4)
        d = {}
        for k, v in keys(t, e):
            if rng.random() < 0.95:
                d[k] = v
        out.append(d)
        t = e if rng.random() < 0.9 else e + rng.uniform(0, 0.00005)
    return out


def pr_num(v):
    return rng.choice([v, v, v, int(v), repr(v)])


pr_rows = []
for i in range(500):
    kind, z = rng.choice(LT_TZ)
    year = rng.choice([rng.randint(1890, 1950), rng.randint(1950, 2100), rng.randint(2, 9997)])
    base = datetime.datetime(year, rng.randint(1, 12), rng.randint(1, 28), rng.randint(4, 7),
                             rng.randint(0, 59), rng.randint(0, 59), rng.choice([0, rng.randint(0, 999999)]))
    day = datetime.timedelta(seconds=rng.uniform(30000, 50000))
    nxt = datetime.timedelta(seconds=86400 + rng.uniform(-300, 300)) if rng.random() < 0.96 else datetime.timedelta(0)
    naive = [base, base + day, base + nxt]
    dts = [lt_make(kind, z, x) for x in naive]
    j0 = prc._datetime_to_jd(dts[0])
    j1 = prc._datetime_to_jd(dts[2])
    lag = pr_intervals(j0, j1, lambda s, e: [
        ("visible_start_jd" if rng.random() < 0.8 else "start_jd", pr_num(s)),
        ("visible_end_jd" if rng.random() < 0.8 else "end_jd", pr_num(e)),
        ("lagna_number", rng.choice([rng.randint(1, 12), str(rng.randint(1, 12))])),
        ("sign_name", rng.choice(["Aries", "Leo", ""]))])
    tit = pr_intervals(j0, j1, lambda s, e: [("start_jd", pr_num(s)), ("end_jd", pr_num(e)),
                                              ("index", rng.choice([rng.randint(1, 30), -3, "7"])),
                                              ("name", rng.choice(["Pratipada", "Ashtami"]))])
    nak = pr_intervals(j0, j1, lambda s, e: [("start_jd", pr_num(s)), ("end_jd", pr_num(e)),
                                              ("index", rng.choice([rng.randint(0, 26), 27, -1])),
                                              ("name", rng.choice(["Ashwini", "Rohini"]))])
    if rng.random() < 0.05:
        lag = []
    if rng.random() < 0.05:
        tit = [{}] + tit
    tzk = rng.choice(["str", "pytz", "fixed", "none"])
    tzn = rng.choice(IP_ZONES)
    off = rng.choice([19800, -12600, 0])
    tz = {"str": tzn, "pytz": pytz.timezone(tzn) if tzk == "pytz" else None,
          "fixed": datetime.timezone(datetime.timedelta(seconds=off), "FIX"), "none": None}[tzk]
    vara = rng.randint(-10, 10)
    pr_rows.append([kind, z, [enc(x) for x in naive], vara, enc(lag), enc(tit), enc(nak), tzk, tzn, off,
                    errm(lambda: prc.calculate_panchaka_rahita_table(dts[0], dts[1], dts[2], vara, lag, tit,
                                                                      nak, tz))])
G["panchaka_rahita"] = pr_rows
G["panchaka_consts"] = enc(PanchakaRahitaTableCalculator.PANCHAKA_DEFS)

# ---- panchanga/shraddha/shannavati_catalog.py --------------------------------
from astrology.panchanga.shraddha.shannavati_catalog import ShannavatiCatalog as SCat  # noqa: E402

G["shannavati_catalog"] = [
    [enc(getattr(SCat, a)) for a in ["NOMINAL_COUNTS", "AMAVASYA_MONTHS", "NITYA_YOGA_WINDOW_INDICES", "SANKRANTIS",
                                     "YUGADI_DHARMA_SINDHU", "MANVADI_DHARMA_SINDHU", "MANVADI_MODERN_NAMED",
                                     "ASHTAKA_MONTHS"]],
    SCat.nominal_count(), SCat.nominal_canonical_ids(),
    [enc(SCat.manvadi_rules(p)) for p in [ShannavatiTraditionProfile.DHARMA_SINDHU, "dharma_sindhu",
                                         ShannavatiTraditionProfile.MODERN_NAMED, "other", None]],
]

# ---- panchanga/muhurta/gowri_panchangam_calculator.py ------------------------
from astrology.panchanga.muhurta.gowri_panchangam_calculator import GowriPanchangamCalculator  # noqa: E402

gpc = GowriPanchangamCalculator()
G["gowri"] = [[r[0], r[1], r[2], v,
               errm(lambda r=r, v=v: gpc.calculate_gowri_panchangam(*[dec_dt(x) for x in r[:3]], v)),
               errm(lambda r=r, v=v: gpc.calculate_kala_vela(*[dec_dt(x) for x in r[:3]], v))]
              for r, v in ((r, rng.choice([r[4], -1, -7, -8, 7, 3])) for r in cc_rows[:700])]
G["gowri_consts"] = GowriPanchangamCalculator.WEEKDAY_PLANET_ORDER

MUHURTA_MODULES = {
    "chogadiya_calculator": ["chogadiya"],
    "daily_periods_calculator": ["daily_periods"],
    "hora_calculator": ["hora"],
    "inauspicious_periods_calculator": ["inauspicious_times", "inauspicious_windows", "inauspicious_consts"],
    "lagna_table_calculator": ["lagna_table"],
    "panchaka_rahita_table_calculator": ["panchaka_rahita", "panchaka_consts"],
    "gowri_panchangam_calculator": ["gowri", "gowri_consts"],
}


def write_gz(path, cases):
    raw = json.dumps({"cases": cases}, separators=(",", ":")).encode()
    with open(path, "wb") as fh:
        with gzip.GzipFile(fileobj=fh, mode="wb", mtime=0, filename="") as gz:
            gz.write(raw)
    print(path, len(raw), os.path.getsize(path))


MUHURTA_DIR = os.path.join(os.path.dirname(OUT), "muhurta")
os.makedirs(MUHURTA_DIR, exist_ok=True)
for mod, keys in MUHURTA_MODULES.items():
    write_gz(os.path.join(MUHURTA_DIR, mod + ".json.gz"), {k: G.pop(k) for k in keys})
write_gz(OUT, G)
