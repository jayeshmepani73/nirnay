"""Golden fixtures for astrology/tajika/configurations.py.

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_tajika_config_goldens.py

The kuttha contact lists are built by iterating Python sets, whose order is
not fixed; they are stored sorted and the Dart test sorts them too.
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

from astrology.tajika import configurations as tc  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "tajika_config_goldens.json.gz")
rng = random.Random(20261030)
P7 = tc.PLANETS7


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
    raise TypeError(type(v))


def err(fn):
    try:
        return enc(norm(fn()))
    except Exception as e:  # noqa: BLE001
        return {"error": type(e).__name__, "message": str(e)}


def norm(r):
    """Sort the kuttha contact lists (Python set iteration order)."""
    if isinstance(r, dict):
        for k in ("benefic_contacts", "malefic_contacts"):
            if isinstance(r.get(k), list):
                r[k] = sorted(r[k])
        for v in r.values():
            norm(v)
    return r


def lon():
    k = rng.random()
    if k < 0.15:  # division boundaries, for the sandhi rule
        return float(rng.randrange(12) * 30 + rng.choice([0, 6, 10, 12, 20, 30.0 / 9, 29]))
    if k < 0.25:
        return rng.choice([-15.5, 365.25, 720.0])
    return rng.uniform(0, 360)


CHART_OPTS = [
    {},
    {"orb_mode": "either_own", "friendship": "constant", "ikkavala_mode": "yadava"},
    {"orb_mode": "moiety", "sandhi_arcsec": None},
    {"orb_mode": "tilaka12", "sandhi_arcsec": 3600.0},
    {"orb_mode": "bogus"},
]

rows = []
for k in range(600):
    pl = {p: lon() for p in P7}
    if k % 9 == 4:
        pl.pop(rng.choice(P7))
    if k % 4 == 0:
        # a cluster, so that the three-planet configurations occur
        base = rng.uniform(0, 360)
        for p in rng.sample(P7, 4):
            if p in pl:
                pl[p] = base + rng.uniform(-14, 14) + 30 * rng.choice([0, 0, 2, 4, 6, 8])
    pl["Rahu"] = lon()
    asc = None if k % 10 == 7 else lon()
    houses = {p: rng.randint(1, 12) for p in P7} if asc is None and k % 20 == 7 else None
    states = {}
    for p in P7:
        st = {}
        if rng.random() < 0.6:
            st["speed_deg_per_day"] = rng.choice([rng.uniform(-2, 14), 1.0])
        if rng.random() < 0.2:
            st["is_retrograde"] = True
        if rng.random() < 0.3:
            st["is_combust"] = rng.random() < 0.5
        if st:
            states[p] = st
    if k % 6 == 1:
        states = None
    retro = rng.sample(P7, 2) if k % 7 == 2 else None
    opts = CHART_OPTS[k % len(CHART_OPTS)]
    kw = dict(opts, asc_lon=asc, states=states, houses=houses, retrograde_list=retro)

    def make():
        return tc.TajikaChart(pl, **kw)

    pairs = [tuple(rng.sample(P7, 2)) for _ in range(6)] + [("Sun", "Sun"), ("Moon", rng.choice(P7))]
    if k % 15 == 3:
        pairs.append(("Rahu", "Sun"))
    out = []
    for a, b in pairs:
        ch = make()
        res = err(lambda: tc.analyze(ch, a, b))
        out.append({"pair": [a, b], "analyze": res, "rel": err(lambda: make().relation(a, b)),
                    "swifter": err(lambda: make().swifter(a, b)) if a in P7 and b in P7 else None})
    ch = make()
    per = {p: {"dignity": err(lambda: ch.dignity(p)), "weak": err(lambda: ch.weak(p)),
               "house": err(lambda: ch.house(p)), "combust": err(lambda: ch.is_combust(p)),
               "speed": err(lambda: ch.speed(p))} for p in P7}
    lords = [[err(lambda: tc.hadda_lord(x)), err(lambda: tc.decan_lord(x)),
              err(lambda: tc.navamsa_lord(x))] for x in pl.values()]
    rows.append({"planets": enc(pl), "kw": enc(kw), "pairs": out, "per": per, "lords": lords,
                 "ikk0": err(lambda: tc.ikkavala_induvara(make())),
                 "unverified": enc(sorted(make().unverified))})

with gzip.open(OUT, "wt") as fh:
    json.dump({"rows": rows, "aspects": [[enc(tc.tajika_aspect(a, b)) for b in range(-2, 14)]
                                         for a in range(-2, 14)]}, fh)
print(OUT, os.path.getsize(OUT))
