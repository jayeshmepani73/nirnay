"""Python -> Dart parity goldens for the RULES unified classifier + windows.

Run with the astrology repo's venv:

    /workspace/astro_muhurta/venv/bin/python tool/muhurta_unified/gen_supplement_goldens.py

Writes test/fixtures/muhurta_unified/supplement_goldens.json.gz.  Per scenario
(place x start date x days x month system x caller facts x settings): the
supplement sky timelines (Sun nakshatra, Jupiter pada), every window of all 59
activities with local start / end, the verdict at sample instants and the
best upcoming windows.  The Dart port must reproduce all of it byte for byte.
Scenarios run with the extended list on (the default since RULES, note 62) and
off (core-29 only).
"""

from __future__ import annotations

import datetime
import gzip
import json
import sys
from pathlib import Path

PY_REPO = Path("/workspace/astro_muhurta")
sys.path.insert(0, str(PY_REPO))

from astrology.panchanga.muhurta.activity_rules.unified import rule_classifier as rc
from astrology.panchanga.muhurta.activity_rules.unified import rule_windows as w8
from astrology.panchanga.muhurta.activity_rules.unified.sky import Sky

OUT = Path(__file__).resolve().parents[2] / "test/fixtures/muhurta_unified/supplement_goldens.json.gz"

PLACES = {
    "bhuj": {"latitude": 23.2472446, "longitude": 69.668339, "timezone": "Asia/Kolkata"},
    "delhi": {"latitude": 28.6139, "longitude": 77.209, "timezone": "Asia/Kolkata"},
    "varanasi": {"latitude": 25.3176, "longitude": 82.9739, "timezone": "Asia/Kolkata"},
    "london": {"latitude": 51.5074, "longitude": -0.1278, "timezone": "Europe/London"},
    "mumbai": {"latitude": 19.076, "longitude": 72.8777, "timezone": "Asia/Kolkata"},
}
CTX_FAMILY = {
    "events": {"birth": [2026, 11, 20]},
    "performer.varna": "brahmana",
    "subject.sex": "male",
    "subject.is_first_born": True,
    "pm": 4,
    "first": True,
}
CTX_HOUSE = {
    "events": {"marriage": [2027, 3, 1], "departure": [2027, 3, 20]},
    "primary_window_impossible": True,
    "entry.type": "new",
    "venus.relative_position": "front",
    "dir": "east",
}
CTX_STATE = {
    "paksha_days": 13,
    "pratikula.active": False,
    "planet.jupiter_or_venus_asta": False,
    "performer.veda": "yajur",
    "household.in_asaucha": False,
}
CTX_JANMA = {
    "events": {"birth": [2018, 3, 14], "marriage": [2026, 10, 5]},
    "janma.moon_sign": "Cancer",
    "janma.nakshatra": "Pushya",
    "subject.year_ordinal_from_birth": 9,
    "subject.year_ordinal_from_conception": 10,
    "trade.side": "buy",
    "loan.side": "lend",
    "child.sex": "female",
    "performer.varna": "kshatriya",
}
ON = {"include_extended_list_texts": True}
OFF = {"include_extended_list_texts": False}
SCENARIOS = [
    ("bhuj", (2026, 11, 27), 7, "amanta", {}, ON),
    ("bhuj", (2026, 11, 27), 7, "amanta", {}, OFF),
    ("delhi", (2026, 11, 27), 3, "purnimanta", CTX_FAMILY, {}),
    ("varanasi", (2027, 1, 12), 3, "amanta", {}, OFF),
    ("london", (2027, 3, 26), 3, "amanta", CTX_HOUSE, ON),
    ("bhuj", (2026, 11, 21), 2, "amanta", CTX_JANMA, ON),
    ("delhi", (2027, 2, 3), 2, "amanta", CTX_JANMA, OFF),
    (
        "bhuj",
        (2026, 12, 10),
        3,
        "amanta",
        {},
        {
            "switches": {"include_cross_source_definitions": False, "include_adjacent_verse_tags": False},
            "variant_selection": {"SUPV-ASVGS-VIVAH-SARVAKALA": "NOT_ADOPTED", "SUPV-PRATIKULA": "VASISHTHA_NONE"},
        },
    ),
    ("mumbai", (2027, 5, 1), 2, "amanta", CTX_STATE, OFF),
]


def ctx_of(c):
    out = dict(c)
    if "events" in out:
        out["events"] = {k: tuple(v) for k, v in out["events"].items()}
    return out


def tl(x):
    return [[a, b] for a, b in x]


def main():
    out = []
    total = 0
    for place, d0, days, masa, ctx, cfg in SCENARIOS:
        sky = Sky(PLACES[place], datetime.date(*d0), days)
        sc = w8.RuleScanner(sky, masa, ctx_of(ctx), rc.cfg_with(**cfg))
        acts = {}
        for act in rc.ACTIVITIES:
            ws = sc.activity(act)["windows"]
            total += len(ws)
            acts[act] = {
                "windows": [
                    {
                        **w,
                        "start_local": w8.fmt_local(sky, w["start"]),
                        "end_local": w8.fmt_local(sky, w["end"]),
                    }
                    for w in ws
                ],
                "best": [[w["start"], w["rite"]] for w in w8.best_upcoming(ws, 5)],
                "at": [sc.at(act, sky.start_jd + k * 0.37) for k in range(1, 4)],
            }
        out.append(
            {
                "place": place,
                "location": PLACES[place],
                "start_date": list(d0),
                "days": days,
                "masa_system": masa,
                "ctx": ctx,
                "cfg": cfg,
                "sky": {"sun_nak": tl(sky.sun_nak), "jup_pada": tl(sky.jup_pada)},
                "activities": acts,
            }
        )
    OUT.parent.mkdir(parents=True, exist_ok=True)
    data = json.dumps({"version": rc.VERSION, "scenarios": out}).encode()
    OUT.write_bytes(gzip.compress(data, mtime=0))
    print(f"wrote {OUT} ({len(data)} bytes json): {len(out)} scenarios, {total} windows")


if __name__ == "__main__":
    main()
