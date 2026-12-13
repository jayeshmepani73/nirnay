"""Golden fixtures for the astrology base-layer port.

Runs the real astrology Python code and records inputs and outputs so the
Dart tests can compare bit for bit. Floats are stored as their repr, which
round-trips exactly, under {"f": "..."} so they never mix with ints.

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_base_goldens.py

The astrology checkout must have data/de440.bsp (its default kernel).
"""

from __future__ import annotations

import datetime
import gzip
import json
import math
import os
import random
import sys

ASTRO = os.environ.get("ASTROLOGY_DIR", "../astrology")
sys.path.insert(0, os.path.abspath(ASTRO))
os.chdir(os.path.abspath(ASTRO))

import _pydatetime  # noqa: E402
import pytz  # noqa: E402

import config  # noqa: E402
from astrology import core, enums, runtime_clock  # noqa: E402
from astronomy import ephemeris  # noqa: E402
from astronomy import jme_compat as jme  # noqa: E402

OUT = os.environ.get("GOLDENS_OUT") or os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "..", "..",
    "test", "fixtures", "astrology", "base_goldens.json.gz")

rng = random.Random(20261020)


def enc(v):
    if isinstance(v, bool):
        return v
    if isinstance(v, float):
        return {"f": repr(v)}
    if isinstance(v, int):
        return v
    if isinstance(v, str):
        return v
    if isinstance(v, (list, tuple)):
        return [enc(x) for x in v]
    if isinstance(v, dict):
        return {"map": [[enc(k), enc(x)] for k, x in v.items()]}
    if isinstance(v, datetime.datetime):
        off = v.utcoffset()
        return {"dt": [v.year, v.month, v.day, v.hour, v.minute, v.second,
                       v.microsecond,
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


def floats(n, lo=-1000.0, hi=1000.0):
    vals = [0.0, -0.0, 1e-300, -1e-300, 5e-324, 359.99999999999994, 360.0,
            -360.0, 720.0, -1e-15, 1e-15, 29.999999999999996, 30.0, 0.5, 1.5,
            2.5, -0.5, -2.5, 12.0, 180.0, -180.0, 1e16, 1e22, 123456.789,
            0.1, 0.2, 0.3, 1 / 3, 2 / 3, math.pi, 1e-5, 1e-4, 9.5, 10.5,
            0.125, 0.375, 2.675, 1.005]
    vals += [rng.uniform(lo, hi) for _ in range(n)]
    vals += [rng.uniform(-1, 1) * 10 ** rng.randint(-20, 20) for _ in range(n)]
    return vals


G = {}

# ---- python semantics ------------------------------------------------------
fv = floats(300)
G["py_mod"] = [[enc(a), enc(b), err(lambda: a % b)]
               for a in fv for b in (360.0, 30.0, 12.0, 360.0 / 27.0, -7.0, 0.1)]
G["py_floordiv"] = [[enc(a), enc(b), err(lambda: a // b)]
                    for a in fv for b in (12.0, 360.0 / 27.0, 3.3333333333333335, -7.0, 0.1)]
G["py_round"] = [[enc(a), err(lambda: round(a))] for a in fv if abs(a) < 1e15]
G["py_round_digits"] = [[enc(a), d, err(lambda: round(a, d))]
                        for a in fv[:200] for d in (0, 2, 6, 9)]
G["fmt"] = [[enc(a), f"{a:.2f}", f"{a:.6f}", f"{a:.14g}", f"{a:.6g}", f"{a:.3e}",
             repr(a)] for a in fv]
G["timedelta_days"] = [
    [enc(a), _pydatetime.timedelta(days=a) // _pydatetime.timedelta(microseconds=1),
     datetime.timedelta(days=a) // datetime.timedelta(microseconds=1)]
    for a in [rng.uniform(-40000, 40000) for _ in range(500)] + [0.5e-11, 1 / 86400e6 * 0.5, 2.5e-11]
]
assert all(x[1] == x[2] for x in G["timedelta_days"])
G["timedelta_seconds"] = [
    [enc(a), datetime.timedelta(seconds=a) // datetime.timedelta(microseconds=1)]
    for a in [rng.uniform(-1e6, 1e6) for _ in range(300)] + [19773.0, 19773.5, -0.0000005]
]

# ---- core.py ---------------------------------------------------------------
# Dart ints are 64-bit. Inputs whose Python int() result needs more bits are
# recorded separately; Dart must refuse them instead of saturating.
fi = [a for a in fv if abs(a * 9) < 2**63]
G["int_overflow"] = [enc(a) for a in fv if abs(a) >= 2**63]
G["core_to_dms"] = [[enc(a), err(lambda: core.to_dms(a))] for a in fi]
G["core_normalize"] = [[enc(a), err(lambda: core.normalize(a))] for a in fv]
G["core_get_angular_distance"] = [[enc(a), enc(b), err(lambda: core.get_angular_distance(a, b))]
                                  for a, b in zip(fv, reversed(fv))]
G["core_get_sign"] = [[enc(a), err(lambda: core.get_sign(a))] for a in fi]
G["core_get_sign_lon"] = [[enc(a), err(lambda: core.get_sign_lon(a))] for a in fv]
G["core_count_signs"] = [[t, s, f, core.count_signs(t, s, f)]
                         for t in range(-3, 15) for s in range(-3, 15) for f in (True, False)]
G["core_get_house_num_from_lagna"] = [[t, s, core.get_house_num_from_lagna(t, s)]
                                      for t in range(12) for s in range(12)]
G["core_get_navamsa_sign"] = [[enc(a), err(lambda: core.get_navamsa_sign(a))] for a in fi]
G["core_get_duration_ymd"] = [[enc(a), enc(b), err(lambda: core.get_duration_ymd(a, b))]
                              for a in [rng.uniform(0, 120) for _ in range(100)] + [7.0, 20.0, 6.0]
                              for b in (1.0, 0.3333333333333333, 0.123456789)]
G["core_signed_diff"] = [[enc(a), enc(b), err(lambda: core.signed_diff(a, b))]
                         for a, b in zip(fv, fv[1:] + fv[:1])]
G["core_minimal_angular_separation"] = [[enc(a), enc(b), err(lambda: core.minimal_angular_separation(a, b))]
                                        for a, b in zip(fv, fv[2:] + fv[:2])]
G["core_format_duration"] = [[enc(a), err(lambda: core.format_duration(a))]
                             for a in [rng.uniform(0, 3000) for _ in range(200)] + [0.0, 59.999999, 60.0, 61.5, 1439.9999999]]
G["core_format_angle"] = [[enc(a), err(lambda: core.format_angle(a, "dms")), err(lambda: core.format_angle(a))]
                          for a in fv if abs(a) < 1e12]


def rdt(aware=False):
    y = rng.randint(1800, 2200)
    m = rng.randint(1, 12)
    d = rng.randint(1, 28)
    tz = None
    if aware:
        tz = datetime.timezone(datetime.timedelta(minutes=rng.choice([0, 330, -300, 345, 570])))
    return datetime.datetime(y, m, d, rng.randint(0, 23), rng.randint(0, 59),
                             rng.randint(0, 59), rng.choice([0, rng.randint(0, 999999)]),
                             tzinfo=tz)


dts = [rdt() for _ in range(200)] + [datetime.datetime(2000, 2, 29, 12, 0, 0, 500000),
                                      datetime.datetime(2024, 1, 31, 0, 0)]
G["core_add_period"] = [[enc(dt), y, m, enc(df), err(lambda: core.add_period(dt, y, m, df))]
                        for dt in dts for (y, m, df) in [(rng.randint(0, 40), rng.randint(0, 30), rng.uniform(0, 31)), (1, 0, 0.0), (0, 1, 29.999999999)]]
G["core_add_period"] += [[enc(dts[-2]), 1, 0, 3, err(lambda: core.add_period(dts[-2], 1, 0, 3))]]
G["core_time"] = [[enc(dt), core.to_decimal_hours(dt), core.format_time(dt), core.format_time(dt, "24h"),
                   core.format_date_time(dt), core.format_date_time(dt, "indian_24h"),
                   core.format_date_time(dt, "iso8601")] for dt in dts]
G["core_time"] = [[r[0]] + [enc(x) for x in r[1:]] for r in G["core_time"]]
G["core_diff"] = [[enc(a), enc(b), enc(core.get_time_diff_minutes_precise(a, b)),
                   enc(core.to_decimal_hours_from_base(a, b))] for a, b in zip(dts, dts[1:])]
adts = [rdt(True) for _ in range(100)]
G["core_diff_aware"] = [[enc(a), enc(b), enc(core.get_time_diff_minutes_precise(a, b))]
                        for a, b in zip(adts, adts[1:])]
G["core_time_aware"] = [[enc(dt), core.format_date_time(dt, "iso8601")] for dt in adts]

# ---- runtime_clock.py ------------------------------------------------------
iso = ["2026-10-20T12:34:56Z", "2026-10-20T12:34:56.123456+05:30", "2026-10-20 01:02:03",
       "2026-10-20", "2026-10-20T23:59:59.5-04:00", " 2002-09-16T18:25:40Z ",
       "2026-10-20T12:34", "2026-10-20T12:34:56.123+0530", "bad", "2026-13-01"]
G["runtime_parse"] = [[s, err(lambda: runtime_clock.parse_utc_instant(s))] for s in iso]
G["runtime_ensure_utc"] = [[enc(d), enc(runtime_clock.ensure_utc(d))] for d in dts[:40] + adts[:40]]
G["runtime_configure"] = [
    [["prog", "--now", "2026-10-20T00:00:00Z"], {}, err(lambda: runtime_clock.configure_run(["prog", "--now", "2026-10-20T00:00:00Z"]))],
    [["prog", "--now"], {}, err(lambda: runtime_clock.configure_run(["prog", "--now"]))],
]
os.environ["ASTRO_NOW_UTC"] = "2026-10-20T05:06:07.000008+05:30"
G["runtime_configure"].append([["prog"], {"ASTRO_NOW_UTC": os.environ["ASTRO_NOW_UTC"]},
                               err(lambda: runtime_clock.configure_run(["prog"]))])
del os.environ["ASTRO_NOW_UTC"]

# ---- enums.py --------------------------------------------------------------
E = {}
for cls in [enums.Vara, enums.Tithi, enums.Paksha, enums.Nakshatra, enums.Yoga,
            enums.Karana, enums.Masa, enums.Ritu, enums.Samvatsara, enums.Muhurta,
            enums.Hora, enums.Choghadiya, enums.Rasi]:
    rows = []
    for m in cls:
        r = {"value": int(m), "name": m.name}
        for meth in ["get_name", "get_deity", "get_symbol", "get_ruling_planet",
                     "get_description", "get_nature", "is_auspicious",
                     "get_base_quality", "is_base_auspicious", "get_normalized_index"]:
            if hasattr(m, meth):
                r[meth] = getattr(m, meth)()
        if hasattr(m, "get_paksha"):
            r["get_paksha"] = int(m.get_paksha())
        rows.append(r)
    E[cls.__name__] = rows
E["CalendarType"] = [{"value": m.value, "name": m.name} for m in enums.CalendarType]
G["enums"] = E
angs = floats(400, -720, 720)
G["enum_tithi_from_angle"] = [[enc(a), err(lambda: int(enums.Tithi.from_angle(a))),
                               err(lambda: enums.Tithi.get_fraction_remaining_at_angle(a))] for a in angs]
G["enum_nak"] = [[enc(a), err(lambda: int(enums.Nakshatra.from_longitude(a))),
                  err(lambda: enums.Nakshatra.get_pada(a)), err(lambda: int(enums.Yoga.from_angle(a)))] for a in angs]
G["enum_karana"] = [[t, enc(f), int(enums.Karana.from_tithi(t, f))]
                    for t in range(1, 31) for f in (0.0, 0.25, 0.49999999999999994, 0.5, 0.75, 0.9999999)]
G["enum_seq"] = {
    "muhurta_day": [int(x) for x in enums.Muhurta.get_day_sequence()],
    "muhurta_night": [int(x) for x in enums.Muhurta.get_night_sequence()],
    "muhurta_weekday": [enums.Muhurta.get_weekday_dur_muhurta_indexes(i) for i in range(-1, 8)],
    "hora": [[int(x) for x in enums.Hora.get_sequence(v)] for v in enums.Vara],
    "chog_day": [[int(x) for x in enums.Choghadiya.get_day_sequence(v)] for v in enums.Vara],
    "chog_night": [[int(x) for x in enums.Choghadiya.get_night_sequence(v)] for v in enums.Vara],
}
G["enum_of_errors"] = [[v, err(lambda: int(enums.Nakshatra(v)))] for v in (-1, 27, 0, 26)]

# ---- pytz localize ---------------------------------------------------------
zones = ["Asia/Kolkata", "America/New_York", "Europe/London", "Australia/Lord_Howe",
         "Asia/Kathmandu", "America/Sao_Paulo", "UTC", "Asia/Dhaka", "Pacific/Apia",
         "Europe/Dublin", "Africa/Casablanca"]
tzr = []
for z in zones:
    tz = pytz.timezone(z)
    samples = [datetime.datetime(rng.randint(1850, 2100), rng.randint(1, 12), rng.randint(1, 28),
                                 rng.randint(0, 23), rng.randint(0, 59), rng.randint(0, 59),
                                 rng.randint(0, 999999)) for _ in range(120)]
    for t in getattr(tz, "_utc_transition_times", [])[1:]:
        if 1800 < t.year < 2100 and rng.random() < 0.3:
            for dh in (-2, -1, -0.5, 0, 0.5, 1, 2):
                samples.append(t + datetime.timedelta(hours=dh + tz._transition_info[0][0].total_seconds() / 3600))
    for s in samples:
        for dst in (False, True):
            r = tz.localize(s, is_dst=dst)
            tzr.append([z, enc(s), dst, enc(r), enc(r.astimezone(pytz.UTC))])
G["pytz_localize"] = tzr

# ---- jme_compat.py ---------------------------------------------------------
jds = [2451545.0, 2452534.2747685183, 2461333.5, 2415020.5, 2488069.5] + \
      [rng.uniform(2378496.5, 2524593.5) for _ in range(40)]
G["jme_engine"] = enc(jme.RESOLVED_ENGINE)
G["jme_julday"] = [[y, m, d, enc(h), cal, enc(jme.julday(y, m, d, h, cal))]
                   for y, m, d, h in [(2002, 9, 16, 18.427777777777777), (1900, 1, 1, 0.0), (2026, 10, 20, 13.75), (1582, 10, 15, 12.0), (-500, 3, 1, 6.5)]
                   for cal in (jme.GREG_CAL, jme.JUL_CAL)]
G["jme_revjul"] = [[enc(j), enc(jme.revjul(j)), enc(jme.jd_to_utc(j))] for j in jds]
SID = {k: getattr(jme, k) for k in dir(jme) if k.startswith("SIDM_")}
G["jme_ayanamsa"] = [[enc(j), k, t, err(lambda: jme.get_ayanamsa_ut(j, v, true_of_date=t))]
                     for j in jds[:15] for k, v in sorted(SID.items()) if k != "SIDM_USER" for t in (True, False)]
bodies = {k: getattr(jme, k) for k in ["SUN", "MOON", "MERCURY", "VENUS", "MARS", "JUPITER", "SATURN", "MEAN_NODE", "TRUE_NODE"]}
flagsets = {"JME": jme.FLG_JME, "JME_SID": jme.FLG_JME | jme.FLG_SIDEREAL,
            "JME_SPEED": jme.FLG_JME | jme.FLG_SPEED, "JME_SID_SPEED": jme.FLG_JME | jme.FLG_SIDEREAL | jme.FLG_SPEED,
            "TRUEPOS": jme.FLG_JME | jme.FLG_TRUE_POSITION, "EQU": jme.FLG_JME | jme.FLG_EQUATORIAL | jme.FLG_SPEED,
            "HELIO": jme.FLG_JME | jme.FLG_HELCTR}
calc = []
for j in jds[:20]:
    for k, b in bodies.items():
        for fk, f in flagsets.items():
            with jme.sidereal_mode(jme.SIDM_TRUE_CITRA):
                calc.append([enc(j), k, fk, "TRUE_CITRA", err(lambda: jme.calc_ut(j, b, f))])
    with jme.sidereal_mode(jme.SIDM_KRISHNAMURTI):
        calc.append([enc(j), "MOON", "JME_SID", "KP", err(lambda: jme.calc_ut(j, jme.MOON, flagsets["JME_SID"]))])
G["jme_calc_ut"] = calc
G["jme_houses"] = [[enc(j), enc(lat), enc(lon), h, enc(jme.houses(j, lat, lon, h.encode() if isinstance(h, str) else h))]
                   for j in jds[:10] for lat, lon in [(23.25, 69.666667), (51.5, -0.12), (-33.9, 151.2), (66.0, 25.0)]
                   for h in ["P", "W", "E", "K", "Z"]]
geo = [69.666667, 23.25, 110.0]
G["jme_rise_trans"] = [[enc(j), b, r, f, err(lambda: jme.rise_trans(j, bodies[b], r, geo, 0.0, 0.0, f))]
                       for j in jds[:10] for b in ("SUN", "MOON") for r in (jme.CALC_RISE, jme.CALC_SET, jme.CALC_MTRANSIT)
                       for f in (jme.FLG_JME, jme.FLG_JME | jme.BIT_DISC_CENTER)]
G["jme_misc"] = [[enc(j), err(lambda: jme.time_equ(j)), jme.day_of_week(j), enc(jme.sidtime(j)),
                  enc(jme.sidereal_time_ex(j, True)), enc(jme.sidereal_time_ex(j, False))] for j in jds]
G["jme_eclipse"] = [
    [enc(j), err(lambda: jme.lun_eclipse_when(j, jme.FLG_JME, False)),
     err(lambda: jme.sol_eclipse_when_glob(j, jme.FLG_JME, 0, False)),
     err(lambda: jme.lun_eclipse_when_loc(j, jme.FLG_JME, geo, False)),
     err(lambda: jme.sol_eclipse_when_loc(j, jme.FLG_JME, geo, False)),
     err(lambda: jme.lun_eclipse_how(j, jme.FLG_JME, geo)), err(lambda: jme.sol_eclipse_how(j, jme.FLG_JME, geo))]
    for j in jds[:6]]
# Dates around both kernels' edges: DE440 1550-2650, DE440s 1849-2150.
edge_jds = [jme.julday(y, m, d, h) for y, m, d, h in [
    (1500, 6, 1, 6.0), (1549, 6, 1, 0.0), (1551, 1, 1, 0.0), (1800, 6, 1, 6.0),
    (1849, 6, 1, 0.0), (1850, 6, 1, 0.0), (2149, 6, 1, 0.0), (2150, 6, 1, 0.0),
    (2200, 6, 1, 6.0), (2649, 6, 1, 0.0), (2651, 1, 1, 0.0), (2700, 6, 1, 6.0)]]
G["jme_kernel_edges"] = [
    [enc(j), err(lambda: jme.kernel_coverage()),
     err(lambda: jme.calc_ut(j, jme.SUN, jme.FLG_JME | jme.FLG_SIDEREAL)),
     err(lambda: jme.calc_ut(j, jme.MOON, jme.FLG_JME | jme.FLG_SPEED)),
     err(lambda: jme.calc_ut(j, jme.MEAN_NODE, jme.FLG_JME | jme.FLG_SIDEREAL)),
     err(lambda: jme.time_equ(j)),
     err(lambda: jme.rise_trans(j, jme.SUN, jme.CALC_RISE, geo, 0.0, 0.0, jme.FLG_JME)),
     err(lambda: jme.lun_eclipse_when(j, jme.FLG_JME, False)),
     err(lambda: jme.sol_eclipse_when_loc(j, jme.FLG_JME, geo, False))]
    for j in edge_jds]
G["jme_tables"] = [enc(jme.leap_second_table_info()), enc(jme.delta_t_iers_table_info()),
                   jme.get_jpl_center_policy()]
G["jme_time_scale"] = [[enc(j), a, b, err(lambda: jme.time_scale_convert(j, 0.0, a, b))]
                       for j in jds[:5] for a in range(0, 3) for b in range(0, 7)]

# ---- ephemeris.py / config.py ----------------------------------------------
births = [dict(config.BIRTH)]
for _ in range(25):
    births.append({"year": rng.randint(1890, 2060), "month": rng.randint(1, 12), "day": rng.randint(1, 28),
                   "hour": rng.randint(0, 23), "minute": rng.randint(0, 59), "second": rng.randint(0, 59),
                   "timezone": rng.choice(["Asia/Kolkata", "America/New_York", "Europe/London"]),
                   "latitude": rng.uniform(-60, 60), "longitude": rng.uniform(-180, 180)})
births.append(dict(config.BIRTH, time_system="LMT", utc_offset_seconds=19773))
births.append(dict(config.BIRTH, utc_offset_seconds=19773.6, microsecond=250000))
births.append(dict(config.BIRTH, year=1943, month=6, day=1))
eph = []
for b in births:
    eph.append({"birth": enc(b), "to_jd_utc": err(lambda: ephemeris.to_jd_utc(b)),
                "get_planets": err(lambda: ephemeris.get_planets(b)),
                "get_full_orbital_data": err(lambda: ephemeris.get_full_orbital_data(b)),
                "get_ascendant": err(lambda: ephemeris.get_ascendant(b)),
                "get_julian_day": err(lambda: ephemeris.get_julian_day(b))})
G["ephemeris"] = eph
G["ephemeris_ayanamsa"] = [[enc(j), enc(ephemeris.get_ayanamsa(j))] for j in jds]
G["ephemeris_bridges"] = [[enc(d), err(lambda: ephemeris.calculate_planets(d, 23.25, 69.666667)),
                           err(lambda: ephemeris.calculate_houses(d, 23.25, 69.666667))] for d in dts[:10] + adts[:10]]
G["ephemeris_kernel_edges"] = [
    [enc(d), err(lambda: ephemeris.calculate_planets(d, 23.25, 69.666667))]
    for d in [datetime.datetime(y, 6, 1, 6, 0, 0)
              for y in (1500, 1800, 1850, 2149, 2200, 2700)]]
G["config"] = {"AYANAMSA_DEG": enc(config.AYANAMSA_DEG), "AYANAMSA": config.AYANAMSA,
               "DIVISIONS": config.DIVISIONS, "BIRTH": enc(config.BIRTH), "CURRENT": enc(config.CURRENT),
               "PANCHANGA_CALENDAR_TYPE": config.PANCHANGA_CALENDAR_TYPE,
               "PANCHANGA_LOCALE": config.PANCHANGA_LOCALE,
               "PANCHANG_SHANNAVATI_PROFILE": config.PANCHANG_SHANNAVATI_PROFILE, "NAME": config.NAME}

meta = {"python": sys.version.split()[0], "pytz": pytz.__version__,
        "jmeph_ffi": __import__("importlib.metadata").metadata.version("jmeph-ffi"),
        "kernel": os.path.basename(os.environ.get("JME_KERNEL_PATH", "") or "de440.bsp")}
with gzip.GzipFile(OUT, "wb", mtime=0) as fh:
    fh.write(json.dumps({"meta": meta, "cases": G}, separators=(",", ":")).encode())
print("wrote", OUT, os.path.getsize(OUT))
