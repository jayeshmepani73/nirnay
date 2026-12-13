"""Python -> Dart parity goldens for the unified muhurta classifier + windows.

Run with the astrology repo's venv:

    /workspace/astro_muhurta/venv/bin/python tool/muhurta_unified/gen_unified_goldens.py

Writes test/fixtures/muhurta_unified/unified_goldens.json.gz.  Per scenario
(place x start date x days x personal facts): every sky timeline (exact
transition instants of karana, nakshatra pada, yoga, lagna navamsha, Sun and
Jupiter sign, sunrise / sunset, month), every window of all 59 activities
with its local start / end, the verdict at sample instants and the best
upcoming windows.  The Dart port must reproduce all of it byte for byte.
"""

from __future__ import annotations

import datetime
import gzip
import json
import sys
from pathlib import Path

PY_REPO = Path("/workspace/astro_muhurta")
sys.path.insert(0, str(PY_REPO))

from astrology.panchanga.muhurta.activity_rules.unified import classifier as uc
from astrology.panchanga.muhurta.activity_rules.unified import windows as uw
from astrology.panchanga.muhurta.activity_rules.unified.sky import Sky

OUT = (
    Path(__file__).resolve().parents[2]
    / "test/fixtures/muhurta_unified/unified_goldens.json.gz"
)

PLACES = {
    "bhuj": {
        "latitude": 23.2472446,
        "longitude": 69.668339,
        "timezone": "Asia/Kolkata",
    },
    "delhi": {"latitude": 28.6139, "longitude": 77.209, "timezone": "Asia/Kolkata"},
    "varanasi": {"latitude": 25.3176, "longitude": 82.9739, "timezone": "Asia/Kolkata"},
    "london": {"latitude": 51.5074, "longitude": -0.1278, "timezone": "Europe/London"},
}
PERSONAL = {
    "birth_date": (2026, 11, 10),
    "pregnancy_month": 4,
    "pregnancy_first": True,
    "direction": "north",
    "departure_date": (2026, 11, 5),
    "return_date": (2026, 11, 12),
}
SCENARIOS = [
    ("bhuj", (2026, 11, 14), 7, "amanta", None),
    ("delhi", (2026, 11, 14), 3, "purnimanta", None),
    ("varanasi", (2027, 1, 12), 4, "amanta", None),
    ("london", (2027, 3, 26), 4, "amanta", None),
    ("bhuj", (2026, 11, 14), 3, "amanta", PERSONAL),
]


def tl(x):
    return [[a, b] for a, b in x]


def main():
    out = []
    for place, d0, days, masa, personal in SCENARIOS:
        sky = Sky(PLACES[place], datetime.date(*d0), days)
        sc = uw.Scanner(sky, masa, personal)
        acts = {}
        for act in uc.ACTIVITIES:
            ws = sc.activity(act)["windows"]
            best = uw.best_upcoming(ws, 5)
            acts[act] = {
                "windows": [
                    {
                        **w,
                        "start_local": uw.fmt_local(sky, w["start"]),
                        "end_local": uw.fmt_local(sky, w["end"]),
                    }
                    for w in ws
                ],
                "best": [[w["start"], w["rite"], w["reading"]] for w in best],
                "at": [sc.at(act, sky.start_jd + k * 0.37) for k in range(1, 4)],
            }
        out.append(
            {
                "place": place,
                "location": PLACES[place],
                "start_date": list(d0),
                "days": days,
                "masa_system": masa,
                "personal": {
                    k: (list(v) if isinstance(v, tuple) else v)
                    for k, v in (personal or {}).items()
                },
                "sky": {
                    "start_jd": sky.start_jd,
                    "end_jd": sky.end_jd,
                    "karana": tl(sky.karana),
                    "pada": tl(sky.pada),
                    "yoga": tl(sky.yoga),
                    "asc": tl(sky.asc),
                    "sun_sign": tl(sky.sun_sign),
                    "jup_sign": tl(sky.jup_sign),
                    "events": [[j, k, list(d)] for j, k, d in sky.events],
                    "months": [[j, list(m)] for j, m in sky.month],
                },
                "activities": acts,
            }
        )
    OUT.parent.mkdir(parents=True, exist_ok=True)
    data = json.dumps({"version": uc.UC["version"], "scenarios": out}).encode()
    OUT.write_bytes(gzip.compress(data, mtime=0))
    n = sum(len(a["windows"]) for s in out for a in s["activities"].values())
    print(f"wrote {OUT} ({len(data)} bytes json): {len(out)} scenarios, {n} windows")


if __name__ == "__main__":
    main()
