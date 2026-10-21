"""Golden fixtures for astronomy-free modules ported after layer 3:
astrology/astronomy/surya_siddhanta.py.

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_layer4_goldens.py
"""

from __future__ import annotations

import datetime
import json
import os
import random
import sys

ASTRO = os.environ.get("ASTROLOGY_DIR", "../astrology")
sys.path.insert(0, os.path.abspath(ASTRO))
os.chdir(os.path.abspath(ASTRO))

from astrology.astronomy import surya_siddhanta as ss  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "layer4_goldens.json")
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

with open(OUT, "w") as fh:
    json.dump({"cases": G}, fh, separators=(",", ":"))
print(OUT, os.path.getsize(OUT))
