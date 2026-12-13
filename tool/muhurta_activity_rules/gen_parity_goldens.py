"""Python -> Dart parity goldens for the muhurta activity-rule engine.

Run with the astrology repo's venv (the Python engine and JME stack):

    /workspace/astro_muhurta/venv/bin/python \
        tool/muhurta_activity_rules/gen_parity_goldens.py

Writes test/fixtures/muhurta_activity_rules/parity_goldens.json.gz:

* ``instants``: the birth dict, the month system and the Python
  ``panchang_facts`` output (facts / derivation / not_derived) of every
  instant: the three instants of the Python e2e test plus a sweep of places
  (India, Nepal, UK, USA, Singapore, Australia) x dates (1990-2060) x times;
* ``cases``: one ``evaluate(activity, facts, config)`` call each, with the
  caller facts and the config choices, the Python status / reason and the
  sha256 and length of ``json.dumps(result)`` (the full verdict JSON,
  evidence included).

The e2e cases (CASES / DAY_COUNT_EVENT of tests/test_muhurta_activity_rules_e2e.py,
default config) are reproduced exactly; the sweep evaluates all 59 activities
per instant with caller facts and config choices drawn from the spec's own
domains by a seeded generator (stage values from each activity's profiles,
enum / referenced values, integer bounds, civil dates up to 400 days before
the candidate's, evidence switches and tradition selections of the
activity's variant groups). These are test inputs, not app defaults.
"""

from __future__ import annotations

import copy
import gzip
import hashlib
import json
import random
import sys
from datetime import date
from pathlib import Path

PY_REPO = Path("/workspace/astro_muhurta")
sys.path.insert(0, str(PY_REPO))
sys.path.insert(0, str(PY_REPO / "tests"))

from astrology.panchanga.muhurta import activity_rules as mar  # noqa: E402
from astrology.panchanga.muhurta.activity_rules.panchang_facts import (  # noqa: E402
    panchang_facts,
)
from astrology.panchanga.muhurta.activity_rules.spec_data import (  # noqa: E402
    CONFIG,
    FIELDS,
    PROFILES,
    PROFILES_OF,
    SPEC,
    SPEC_VERSION,
)
import test_muhurta_activity_rules_e2e as e2e  # noqa: E402

OUT = (
    Path(__file__).resolve().parents[2]
    / "test/fixtures/muhurta_activity_rules/parity_goldens.json.gz"
)

PLACES = [
    ("bhuj", 23.25, 69.666667, "Asia/Kolkata"),
    ("new_delhi", 28.6139, 77.2090, "Asia/Kolkata"),
    ("varanasi", 25.3176, 82.9739, "Asia/Kolkata"),
    ("mumbai", 19.0760, 72.8777, "Asia/Kolkata"),
    ("chennai", 13.0827, 80.2707, "Asia/Kolkata"),
    ("kolkata", 22.5726, 88.3639, "Asia/Kolkata"),
    ("ujjain", 23.1765, 75.7885, "Asia/Kolkata"),
    ("guwahati", 26.1445, 91.7362, "Asia/Kolkata"),
    ("srinagar", 34.0837, 74.7973, "Asia/Kolkata"),
    ("kathmandu", 27.7172, 85.3240, "Asia/Kathmandu"),
    ("london", 51.5074, -0.1278, "Europe/London"),
    ("new_york", 40.7128, -74.0060, "America/New_York"),
    ("singapore", 1.3521, 103.8198, "Asia/Singapore"),
    ("sydney", -33.8688, 151.2093, "Australia/Sydney"),
]
TIMES = [(5, 45), (7, 30), (10, 0), (12, 15), (15, 40), (18, 50), (21, 5), (23, 30)]
SWEEP_START = date(1990, 1, 3)
SWEEP_STEP_DAYS = 97
SWEEP_COUNT = 265  # 1990-01-03 .. 2060-04
MASA = ["amanta", "purnimanta"]
OPTIONAL_FLAGS = sorted(CONFIG["optional_flags"])


def canon(obj) -> str:
    return json.dumps(obj)


def sha(obj) -> tuple[str, int]:
    s = canon(obj).encode()
    return hashlib.sha256(s).hexdigest(), len(s)


def birth_of(d: date, hm, place) -> dict:
    return {
        "year": d.year,
        "month": d.month,
        "day": d.day,
        "hour": hm[0],
        "minute": hm[1],
        "second": 0,
        "timezone": place[3],
        "latitude": place[1],
        "longitude": place[2],
    }


def activity_stages(activity: str) -> list[str]:
    stages = set()
    for pid in PROFILES_OF.get(activity, []):
        stages.update(PROFILES[pid].get("stages") or [])
    return sorted(stages)


def activity_groups(activity: str) -> dict[str, list[str]]:
    groups = {}
    for pid in sorted(PROFILES_OF.get(activity, [])):
        for g in mar.profile_variant_groups(pid):
            groups[g["id"]] = [o["id"] for o in g["options"]]
    return groups


def draw_value(rng: random.Random, field: str, cand: date):
    spec = FIELDS[field]
    t = spec["type"]
    if t == "boolean":
        return rng.random() < 0.5
    if t == "string":
        vals = spec.get("enum") or spec.get("referenced_values") or []
        return rng.choice(vals) if vals else None
    if t == "integer":
        lo = spec.get("minimum", 0)
        hi = spec.get("maximum", lo + 14)
        return rng.randint(lo, hi)
    if t == "civil_date":
        return date.fromordinal(cand.toordinal() - rng.randint(0, 400)).isoformat()
    if t == "string_set":
        vals = spec.get("referenced_values") or []
        return sorted(rng.sample(vals, rng.randint(0, min(3, len(vals)))))
    if t == "exact":
        return {"numerator": str(rng.randint(0, 29)), "denominator": "1"}
    return None


def sweep_case(rng: random.Random, activity: str, facts: dict, cand: date):
    caller = {}
    stages = activity_stages(activity)
    if stages:
        caller["scope.stage"] = rng.choice(stages)
    act = next(a for a in SPEC["activities"] if a["activity_id"] == activity)
    fill = rng.choice([0.0, 0.5, 0.8, 1.0])
    for f in act["required_inputs_executable"]:
        if f in facts or f in caller or f not in FIELDS:
            continue
        if rng.random() < fill:
            v = draw_value(rng, f, cand)
            if v is not None:
                caller[f] = v
    if any(FIELDS[f]["type"] == "civil_date" for f in caller):
        caller["candidate.civil_date"] = cand.isoformat()
    switches = {}
    tradition = {}
    mode = rng.random()
    if mode > 0.4:
        for f in OPTIONAL_FLAGS:
            if rng.random() < 0.3:
                switches[f] = not CONFIG["optional_flags"][f]
    if mode > 0.7:
        for gid, opts in activity_groups(activity).items():
            if rng.random() < 0.5:
                tradition[gid] = rng.choice(opts + ["ALL_UNRESOLVED"])
    return caller, switches, tradition


def main() -> None:
    instants = []
    cases = []

    def add_instant(iid, birth, masa):
        pf = panchang_facts(birth, masa, "sidereal")
        instants.append(
            {"id": iid, "birth": birth, "masa_system": masa, "panchang": pf}
        )
        return pf

    def add_case(iid, activity, caller, switches, tradition, pf, kind):
        facts = dict(pf["facts"])
        for k, v in caller.items():
            assert k not in facts or facts[k] == v, (k, v)
            facts[k] = v
        cfg = mar.build_config(switches=switches, tradition_selection=tradition)
        res = mar.evaluate(activity, facts, cfg)
        digest, n = sha(res)
        cases.append(
            {
                "kind": kind,
                "instant": iid,
                "activity": activity,
                "caller_facts": caller,
                "switches": switches,
                "tradition_selection": tradition,
                "status": res["status"],
                "reason": res["reason"],
                "sha256": digest,
                "length": n,
            }
        )

    # 1) the Python e2e test, exactly (amanta month, sidereal, default config)
    for iid, birth in e2e.INSTANTS.items():
        pf = add_instant(iid, birth, "amanta")
        for activity in e2e.CASES:
            add_case(iid, activity, e2e.caller_facts(activity, iid), {}, {}, pf, "e2e")

    # 2) broad sweep
    activities = [a["activity_id"] for a in SPEC["activities"]]
    for i in range(SWEEP_COUNT):
        d = date.fromordinal(SWEEP_START.toordinal() + i * SWEEP_STEP_DAYS)
        place = PLACES[i % len(PLACES)]
        hm = TIMES[(i * 3) % len(TIMES)]
        masa = MASA[i % 2]
        iid = f"{place[0]}_{d.isoformat()}_{hm[0]:02d}{hm[1]:02d}_{masa}"
        birth = birth_of(d, hm, place)
        pf = add_instant(iid, birth, masa)
        for activity in activities:
            rng = random.Random(f"{iid}|{activity}")
            caller, switches, tradition = sweep_case(rng, activity, pf["facts"], d)
            add_case(iid, activity, caller, switches, tradition, pf, "sweep")

    payload = {
        "spec_version": SPEC_VERSION,
        "instants": instants,
        "cases": cases,
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with gzip.open(OUT, "wt", encoding="utf-8", compresslevel=9) as fh:
        json.dump(payload, fh, separators=(",", ":"))
    from collections import Counter

    print("instants", len(instants), "cases", len(cases))
    print(Counter(c["kind"] for c in cases))
    print(Counter(c["status"] for c in cases))
    print("bytes hashed", sum(c["length"] for c in cases))
    print("out", OUT, OUT.stat().st_size)


if __name__ == "__main__":
    main()
