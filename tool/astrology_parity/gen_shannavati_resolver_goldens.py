"""Goldens for astrology/panchanga/shraddha/shannavati_resolver.py.

Real festival snapshots (PanchangService.get_festival_snapshot) for 2026 drive
ShannavatiResolver.resolve_for_date for every day under both tradition
profiles, with and without the yesterday snapshot and the historical fetcher,
and with resolved-festival lists that exercise the solar Sankranti lookup.
"""
from __future__ import annotations

import copy
import datetime
import gzip
import json
import os
import random
import sys

ASTRO = os.environ.get("ASTROLOGY_DIR", "../astrology")
sys.path.insert(0, os.path.abspath(ASTRO))
os.chdir(os.path.abspath(ASTRO))

from astronomy import jme_compat as jme  # noqa: E402
from astrology.panchanga.festival_rule_engine import FestivalRuleEngine  # noqa: E402
from astrology.panchanga.panchang_service import PanchangService  # noqa: E402
from astrology.panchanga.shraddha.shannavati_resolver import ShannavatiResolver  # noqa: E402
from astrology.panchanga.shraddha.shannavati_tradition_profile import (  # noqa: E402
    ShannavatiTraditionProfile,
)

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "test",
                   "fixtures", "astrology", "panchanga")
rng = random.Random(20261023)
LAT, LON, TZ = 23.2472446, 69.668339, "Asia/Kolkata"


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
    except Exception as e:  # noqa: BLE001
        return {"error": type(e).__name__, "message": str(e)}


ps = PanchangService(jme)
cache: dict[str, dict] = {}
used: set[str] = set()


def snap(cal, d):
    key = f"{cal}|{d.isoformat()}"
    if key not in cache:
        cache[key] = copy.deepcopy(
            ps.get_festival_snapshot(d, LAT, LON, TZ, 0.0, None, cal))
    used.add(key)
    return copy.deepcopy(cache[key])


RESOLVER = ShannavatiResolver(FestivalRuleEngine(object()))
PROFILES = list(ShannavatiTraditionProfile)


def festivals_list():
    pick = rng.random()
    if pick < 0.55:
        return None
    if pick < 0.6:
        return []
    out = []
    for _ in range(rng.randint(1, 3)):
        kind = rng.random()
        if kind < 0.6:
            idx = rng.choice([0, 1, 5, 9, 11, 12, -1, "3", "x", None, 4.0])
            rashi = {} if rng.random() < 0.1 else {"index": idx}
            out.append({"name": "Sankranti", "calculation_basis": {
                "type": "solar_sankranti", "solar_rashi": rashi}})
        elif kind < 0.8:
            out.append({"name": "Other", "calculation_basis": {"type": "tithi"}})
        else:
            out.append({"name": "Bare"})
    return out


cases = []
for cal, start, days in (("Amanta", datetime.date(2026, 1, 1), 365),
                         ("Purnimanta", datetime.date(2026, 2, 10), 50),
                         ("Purnimanta", datetime.date(2026, 9, 1), 75)):
    for i in range(days):
        d = start + datetime.timedelta(days=i)
        profile = PROFILES[i % 2] if rng.random() < 0.8 else rng.choice(PROFILES)
        mode = rng.choices(["full", "no_fetch", "no_yesterday"], [0.8, 0.1, 0.1])[0]
        fests = festivals_list()
        today = snap(cal, d)
        tomorrow = snap(cal, d + datetime.timedelta(days=1))
        yesterday = None if mode == "no_yesterday" else snap(cal, d - datetime.timedelta(days=1))
        fetch = None if mode == "no_fetch" else (lambda x, c=cal: snap(c, x))
        res = err(lambda: RESOLVER.resolve_for_date(
            d, today, tomorrow, yesterday, fetch, profile, copy.deepcopy(fests)))
        cases.append([cal, d.isoformat(), profile.value, mode, enc(fests), res])

out = {
    "snr_snaps": [[k, enc(cache[k])] for k in sorted(used)],
    "snr_cases": cases,
}
with gzip.GzipFile(os.path.join(DIR, "shannavati_resolver.json.gz"), "wb", mtime=0) as f:
    f.write(json.dumps({"cases": out}, ensure_ascii=False).encode())
hits = sum(1 for c in cases if isinstance(c[5], dict) and "map" in c[5]
           and dict((k, v) for k, v in c[5]["map"])["is_shannavati_day"])
errs = sum(1 for c in cases if isinstance(c[5], dict) and "error" in c[5])
print(len(cases), hits, errs, len(used))
