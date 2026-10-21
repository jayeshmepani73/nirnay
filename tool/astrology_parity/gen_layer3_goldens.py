"""Golden fixtures for astronomy/sun_times.py, horoscope/points.py,
advanced_transit_dasha.py and constants.calculate_varnada_dasha (needs the
ephemeris kernel).

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_layer3_goldens.py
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
from astrology import advanced_transit_dasha as atd  # noqa: E402
from astrology import constants  # noqa: E402
from astrology.horoscope import points  # noqa: E402
from astronomy import ephemeris, sun_times  # noqa: E402
from astronomy import jme_compat as jme  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "layer3_goldens.json.gz")
rng = random.Random(20261021)


def enc(v):
    if isinstance(v, bool) or v is None or isinstance(v, (int, str)):
        return v
    if isinstance(v, float):
        return {"f": repr(v)}
    if isinstance(v, (list, tuple)):
        return [enc(x) for x in v]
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
    except jme.EphemerisError as e:
        return {"error": type(e).__name__, "message": str(e)}
    except (Exception, SystemExit) as e:  # noqa: BLE001
        return {"error": type(e).__name__}


def lon():
    r = rng.random()
    if r < 0.1:
        return float(rng.randint(0, 11) * 30)
    if r < 0.15:
        return rng.randint(0, 11) * 30 + 29.999999999999996
    if r < 0.2:
        return rng.choice([0.0, 359.99999999999994, 13.333333333333334, 276.666666667,
                           280.888888889, 276.66666666699996, 280.88888888900004])
    return rng.uniform(0, 360)


ZONES = ["Asia/Kolkata", "America/New_York", "Europe/London", "Australia/Sydney",
         "America/Los_Angeles", "Asia/Tokyo", "UTC", "America/Sao_Paulo", "Asia/Kathmandu"]

births = [dict(config.BIRTH)]
births.append(dict(config.BIRTH, hour=5, minute=10, second=0))      # before sunrise
births.append(dict(config.BIRTH, hour=12, minute=0, second=0))      # day
births.append(dict(config.BIRTH, time_system="LMT", utc_offset_seconds=19773))
births.append(dict(config.BIRTH, utc_offset_seconds=19773.6))
births.append(dict(config.BIRTH, elevation=1500))
b = dict(config.BIRTH)
b.pop("altitude")
births.append(b)
births.append({"year": 1992, "month": 3, "day": 14, "hour": 6, "minute": 30, "second": 0,
               "timezone": "Asia/Kolkata", "latitude": 23.2472446, "longitude": 69.668339})
births.append({"year": 1995, "month": 8, "day": 2, "hour": 21, "minute": 15, "second": 0,
               "timezone": "Asia/Kolkata", "latitude": 28.6139, "longitude": 77.2090})
births.append({"year": 2026, "month": 3, "day": 8, "hour": 2, "minute": 30, "second": 0,
               "timezone": "America/New_York", "latitude": 40.7128, "longitude": -74.006})
births.append({"year": 2026, "month": 11, "day": 1, "hour": 1, "minute": 30, "second": 0,
               "timezone": "America/New_York", "latitude": 40.7128, "longitude": -74.006})
births.append({"year": 2026, "month": 6, "day": 21, "hour": 12, "minute": 0, "second": 0,
               "timezone": "UTC", "latitude": 78.2, "longitude": 15.6})       # polar day
births.append({"year": 2026, "month": 12, "day": 21, "hour": 12, "minute": 0, "second": 0,
               "timezone": "UTC", "latitude": 78.2, "longitude": 15.6})       # polar night
births.append({"year": 2026, "month": 12, "day": 31, "hour": 23, "minute": 59, "second": 59,
               "timezone": "Asia/Tokyo", "latitude": 35.68, "longitude": 139.69})
births.append({"year": 1600, "month": 1, "day": 1, "hour": 3, "minute": 0, "second": 0,
               "timezone": "Asia/Kolkata", "latitude": 23.25, "longitude": 69.666667})
births.append({"year": 1550, "month": 1, "day": 1, "hour": 3, "minute": 0, "second": 0,
               "timezone": "Asia/Kolkata", "latitude": 23.25, "longitude": 69.666667})
for _ in range(70):
    births.append({"year": rng.randint(1800, 2120), "month": rng.randint(1, 12),
                   "day": rng.randint(1, 28), "hour": rng.randint(0, 23),
                   "minute": rng.randint(0, 59), "second": rng.randint(0, 59),
                   "timezone": rng.choice(ZONES), "latitude": rng.uniform(-66, 66),
                   "longitude": rng.uniform(-180, 180),
                   **({"altitude": rng.uniform(0, 3000)} if rng.random() < 0.3 else {})})

rows = []
for b in births:
    planets = err(lambda: ephemeris.get_planets(b))
    p = ephemeris.get_planets(b) if "error" not in planets else None
    asc_r = err(lambda: ephemeris.get_ascendant(b))
    asc = ephemeris.get_ascendant(b) if p and "error" not in asc_r else lon()
    sun = p["Sun"] if p else lon()
    moon = p["Moon"] if p else lon()
    pp = lon()
    gul = lon()
    row = {"birth": enc(b), "asc": enc(asc), "sun": enc(sun), "moon": enc(moon), "pp": enc(pp),
           "gul": enc(gul), "planets": planets}
    row["sunrise_sunset"] = err(lambda: sun_times.get_sunrise_sunset(b))
    row["birth_dt"] = err(lambda: sun_times.get_birth_datetime(b))
    row["is_day"] = err(lambda: sun_times.is_day_birth(b))
    row["interval"] = err(lambda: sun_times.get_interval_and_start(b))
    row["ishta"] = err(lambda: points.get_ishta_ghati(b))
    row["hora"] = err(lambda: points.hora_lagna(b, sun))
    row["ghati"] = err(lambda: points.ghati_lagna(b, sun))
    row["vighati"] = err(lambda: points.vighati_lagna(b, sun))
    row["bhava"] = err(lambda: points.bhava_lagna(b, sun))
    row["sree"] = err(lambda: points.sree_lagna(b, moon, asc))
    row["prana_natal"] = err(lambda: points.compute_pranapada(b))
    row["prana_sunrise"] = err(lambda: points.compute_pranapada(b, "sunrise"))
    row["upagrahas"] = err(lambda: points.compute_all_upagrahas(sun, b))
    row["special_raw"] = err(lambda: points.get_all_special_lagnas_raw(b, sun, moon, asc, pp))
    row["special"] = err(lambda: points.get_all_special_lagnas(b, sun, moon, asc, pp))
    if p:
        bd = dict(b, planets=p, ascendant=asc, date=sun_times.get_birth_datetime(b).replace(tzinfo=None))
        row["varnada_dasha"] = err(lambda: constants.calculate_varnada_dasha(bd))
        bd2 = dict(bd, date=sun_times.get_birth_datetime(b))
        row["varnada_dasha_aware"] = err(lambda: constants.calculate_varnada_dasha(bd2))
    rows.append(row)

pure = []
for _ in range(600):
    a, m, r, h = lon(), lon(), lon(), lon()
    pl = {n: lon() for n in ["Sun", "Moon", "Mars", "Jupiter", "Venus", "Rahu", "Saturn"]
          if rng.random() > 0.1}
    name = rng.choice(["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn",
                       "Rahu", "Ketu", "Uranus"])
    si = rng.choice([None, None, rng.randint(-2, 13)])
    pure.append({"a": enc(a), "m": enc(m), "r": enc(r), "h": enc(h), "pl": enc(pl), "name": name,
                 "si": si,
                 "indu": err(lambda: points.indu_lagna(a, m)),
                 "varnada": err(lambda: points.varnada_lagna(a, h)),
                 "sree": err(lambda: points.sree_lagna({}, m, a)),
                 "bindu": err(lambda: points.calculate_bhrigu_bindu(m, r)),
                 "bindu_info": err(lambda: points.get_bhrigu_bindu_info(r, a)),
                 "sphutas": err(lambda: points.calculate_sphutas(pl, a, h)),
                 "fsphutas": err(lambda: points.get_formatted_sphutas(pl, a, h)),
                 "mrityu": err(lambda: points.check_mrityu_bhaga(name, a, si)),
                 "pushkara": err(lambda: points.check_pushkara_status(a)),
                 "nak28": err(lambda: points.get_28_nakshatra(a)),
                 "yantra": err(lambda: points.generate_navagraha_yantra(name)),
                 "sudarshana": err(lambda: points.get_sudarshana_chakra(a, pl)),
                 "sbc": err(lambda: points.calculate_sarvatobhadra_chakra(pl)),
                 "kota": err(lambda: points.calculate_kota_chakra(m, pl))})
# exact table hits for Mrityu Bhaga and Pushkara Bhaga
for s, tab in constants.MRITYU_BHAGA_TABLE.items():
    for name, deg in tab.items():
        for e in (-1.0, -0.9999999999999, 0.0, 0.5, 0.9999999999999, 1.0):
            x = s * 30 + deg + e
            pure.append({"a": enc(float(x)), "name": name, "si": None,
                         "mrityu": err(lambda: points.check_mrityu_bhaga(name, float(x))),
                         "pushkara": err(lambda: points.check_pushkara_status(float(x)))})
# varnada lagna over every sign pair, including out-of-range sign values
vl = []
for a in [s * 30.0 + 1 for s in range(-2, 15)]:
    for h in [s * 30.0 + 2 for s in range(-2, 15)]:
        vl.append([enc(a), enc(h), err(lambda: points.varnada_lagna(a, h))])

# ---- advanced_transit_dasha.py ----------------------------------------------
PLANETS = ["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Rahu", "Ketu", "Uranus"]
A = {"consts": enc({"SBC_NAKSHATRAS": atd.SarvatobhadraChakra.SBC_NAKSHATRAS,
                    "SBC_VOWELS": atd.SarvatobhadraChakra.SBC_VOWELS,
                    "SBC_CONSONANTS": atd.SarvatobhadraChakra.SBC_CONSONANTS,
                    "SBC_VEDHA_MAP": atd.SarvatobhadraChakra.SBC_VEDHA_MAP,
                    "ZONE_OFFSETS": atd.KotaChakra.ZONE_OFFSETS,
                    "ZONE_MEANINGS": atd.KotaChakra.ZONE_MEANINGS,
                    "SHOOLA_SEQUENCE": atd.NiryanaShoolaDasha.SHOOLA_SEQUENCE,
                    "JUPITER_ASPECTS": atd.DoubleTransitAnalyzer.JUPITER_ASPECTS,
                    "SATURN_ASPECTS": atd.DoubleTransitAnalyzer.SATURN_ASPECTS})}
sbc = []
for j in list(range(-3, 31)):
    c = atd.SarvatobhadraChakra(j)
    ent = {"j": j, "janma": c.janma_nakshatra_idx, "grid": enc(c.chakra_grid), "checks": []}
    for t in range(-30, 30, 3):
        n = rng.randint(-29, 29)
        pl = rng.choice(PLANETS)
        ent["checks"].append([t, n, pl, err(lambda: c.check_vedha(t, n)),
                              err(lambda: c.analyze_planet_transit(pl, t, n))])
    ent["names"] = [[nm, c.get_nakshatra_index(nm)] for nm in ["Ashwini", "Abhijit", "Revati", "X", ""]]
    sbc.append(ent)
A["sbc"] = sbc
kota = []
for j in range(-3, 31):
    k = atd.KotaChakra(j)
    ent = {"j": j, "janma": k.janma_nakshatra_idx, "zones": enc(k.zones),
           "ingress": k.ingress_rel, "egress": k.egress_rel, "rows": []}
    for t in range(-29, 31):
        pl = rng.choice(PLANETS)
        rt = rng.random() < 0.3
        ent["rows"].append([t, pl, rt, k.get_zone(t), err(lambda: k.analyze_transit(pl, t, rt)),
                            err(lambda: k.get_kota_swami_paala(t))])
    kota.append(ent)
A["kota"] = kota
ages = [0, 1, 11, 12, 13, 24, 31, 32, 33, 64, 100, -1, -13, 0.0, 0.5, 11.999999999999998, 12.0,
        31.999999999999996, 32.0, -0.5, 1e-300, 123.456] + [rng.uniform(-50, 150) for _ in range(40)]
scd = []
for _ in range(60):
    li, mi, si = rng.randint(-14, 25), rng.randint(-14, 25), rng.randint(-14, 25)
    pp = rng.choice([None, {}, {n: lon() for n in PLANETS if rng.random() > 0.2}])
    tp = {n: rng.randint(-2, 13) for n in PLANETS if rng.random() > 0.3}
    d = atd.SudarshanaChakraDasha(li, mi, si, pp)
    age_rows = []
    for a in rng.sample(ages, 8):
        age_rows.append([enc(a), err(lambda: d.get_current_dasha(a)),
                         err(lambda: d.get_annual_prediction(a, tp))])
    scd.append({"args": [li, mi, si], "pp": enc(pp), "tp": enc(tp),
                "wheels": err(lambda: d.build_wheels()), "ages": age_rows})
A["scd"] = scd
nsd = []
for li in range(-13, 25):
    sv = rng.randint(-13, 25)
    d = atd.NiryanaShoolaDasha(li, sv)
    nsd.append({"args": [li, sv], "seq": d.dasha_sequence, "start": d.starting_house,
                "seventh": d.seventh_house_idx, "longevity": enc(d.get_longevity_indicators()),
                "ages": [[enc(a), err(lambda: d.get_current_dasha(a))] for a in rng.sample(ages, 10)]})
A["nsd"] = nsd
dta = []
for jv in range(-1, 13):
    for sv in range(-1, 13):
        d = atd.DoubleTransitAnalyzer(jv, sv)
        lg = rng.randint(-13, 25)
        lord = rng.choice(PLANETS)
        ls = rng.randint(-13, 25)
        dta.append({"args": [jv, sv, lg, lord, ls], "jup": d.jupiter_aspected_houses,
                    "sat": d.saturn_aspected_houses, "common": d.common_aspected_houses,
                    "conj": d.is_conjunction, "double": enc(d.analyze_double_transit(lg)),
                    "with_dasha": enc(d.analyze_with_dasha(lord, ls))})
A["dta"] = dta

G = {"rows": rows, "pure": pure, "varnada_pairs": vl, "atd": A}
with gzip.GzipFile(OUT, "wb", mtime=0) as fh:
    fh.write(json.dumps({"cases": G}, separators=(",", ":")).encode())
print(OUT, os.path.getsize(OUT))
