"""Golden fixtures for astrology/jaimini/engine.py.

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_layer8_goldens.py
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

from astrology.jaimini import engine as je  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "layer8_goldens.json.gz")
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


def lonv():
    r = rng.random()
    if r < 0.15:
        return float(rng.randint(0, 11) * 30 + rng.choice([0, 10, 20]))
    if r < 0.2:
        return rng.choice([29.999999999999996, 359.99999999999994, -0.0, -15.0, 720.25,
                           float("nan"), float("inf"), 1e18])
    return rng.uniform(0, 360)


rows = []
for k in range(600):
    names = PLANETS[:]
    rng.shuffle(names)
    names = names[:rng.randint(0, 9)] if k % 5 == 0 else names
    pl = {p: lonv() for p in names}
    if k % 6 == 1 and len(names) > 2:  # degree ties
        pl[names[1]] = pl[names[0]] + 30.0 * rng.randint(-3, 3)
    d9 = {p: lonv() for p in names}
    asc = lonv()
    hpm = {}
    for p, lon in pl.items():
        if lon == lon and abs(lon) < 1e9:
            hpm.setdefault(int(lon / 30) % 12, []).append(p)
    sidx = rng.randint(0, 11)
    rows.append({
        "planets": enc(pl), "d9": enc(d9), "asc": enc(asc),
        "hpm": [[a, b] for a, b in hpm.items()], "sidx": sidx,
        "ck7": err(lambda: je.chara_karakas(pl)),
        "ck8": err(lambda: je.chara_karakas(pl, "8")),
        "sthira": err(lambda: je.sthira_karakas(pl)),
        "arudhas": err(lambda: je.all_arudhas(asc, pl)),
        "fmt": err(lambda: je.get_formatted_arudhas(asc, pl)),
        "report": err(lambda: je.get_arudha_padas_report(asc, pl)),
        "argala": err(lambda: je.calculate_argala(hpm, sidx)),
        "karakamsha": err(lambda: je.get_karakamsha_info(pl, d9)),
        "chara": err(lambda: je.calculate_jaimini_chara_paryaya(asc, pl)),
        "moola": err(lambda: je.calculate_moola_dasha(asc, pl)),
        "surya": err(lambda: je.calculate_surya_dasha(pl)),
        "trikona": err(lambda: je.calculate_jaimini_trikona_dasha(asc, pl)),
        "drekkana": err(lambda: je.calculate_jaimini_drekkana_dasha({"ascendant": asc})),
    })

with gzip.open(OUT, "wt") as fh:
    json.dump({"rows": rows}, fh)
print(OUT, os.path.getsize(OUT))
