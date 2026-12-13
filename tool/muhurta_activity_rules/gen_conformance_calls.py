"""Record every engine call the spec's conformance fixtures make (Python side).

The research ``validate.py`` synthesises its 2,157 conformance fixtures in
code. The astrology repo replays that code against its Python engine
(``tests/muhurta_activity_rules_reference_port.py``, generated from
validate.py). This script runs the same fixture sections (in validate.py
``main()`` order) with every engine function wrapped, and writes, for each
fixture, the engine calls it made: function name, arguments and the sha256
of the canonical JSON of the result (or the exception type), plus the
fixture's name, category, expected status/reason, Python's observed
status/reason and which call returned the value the fixture judged.

``test/muhurta_activity_rules_conformance_test.dart`` replays each call on
the Dart engine and requires a byte-identical result, then applies the
fixture's own pass rule (``fx`` in validate.py) to the Dart result.

Values are encoded as JSON with tags for Python types JSON lacks (tuple,
set, Fraction, date, float, big int, non-string dict keys); dict key order is
kept. Arguments that are spec objects (CONFIG, a profile, a record, a variant
group, a derived-field doc) are passed by reference.

Usage (astrology repo venv):
    /workspace/astro_muhurta/venv/bin/python \\
        tool/muhurta_activity_rules/gen_conformance_calls.py [astrology repo]
"""

import datetime
import gzip
import hashlib
import json
import sys
from fractions import Fraction
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
ASTRO = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("/workspace/astro_muhurta")
OUT = REPO / "test" / "fixtures" / "muhurta_activity_rules" / "conformance_calls.json.gz"
sys.path.insert(0, str(ASTRO))

import tests.muhurta_activity_rules_reference_port as port  # noqa: E402
from astrology.panchanga.muhurta.activity_rules import engine, spec_data  # noqa: E402

BIG = 2**62
# Engine functions that read the profile table by id (not through an argument).
STATEFUL = {
    "evaluate_activity",
    "evaluate_profile",
    "compare_candidates",
    "is_modern_profile",
    "select_profiles",
}


PRISTINE = {}  # profile id -> {key: id(value)} at start


def profile_patch(pid):
    """Top-level keys of a profile replaced since start (validate.py fixtures
    temporarily replace ``certificate_by_switch``)."""
    cur = spec_data.PROFILES[pid]
    keys = PRISTINE[pid]
    return {
        k: enc(v)
        for k, v in cur.items()
        if keys.get(k) != id(v)
    } | {k: {"__t": "deleted"} for k in keys if k not in cur}


TABLE_IDS = {}  # table name -> [id(entry)] at start


def state_patch(stateful):
    """Spec-table entries replaced since start: validate.py fixtures swap a
    record or profile for a synthetic copy around one engine call."""
    out = {}
    for name, table in (("REC", spec_data.REC), ("PROFILES", spec_data.PROFILES)):
        if list(map(id, table.values())) != TABLE_IDS[name]:
            first = dict(zip(table, TABLE_IDS[name]))
            out[name] = {k: enc(v) for k, v in table.items() if id(v) != first[k]}
    if stateful:
        pp = {}
        for pid in spec_data.PROFILES:
            if pid in out.get("PROFILES", {}):
                continue
            pt = profile_patch(pid)
            if pt:
                pp[pid] = pt
        if pp:
            out["PROFILE_KEYS"] = pp
    return out


def enc(v, refs=None):
    """Tagged JSON encoding (dict order kept, sets sorted canonically)."""
    if refs is not None and id(v) in refs:
        r = refs[id(v)]
        if r["__ref"] == "PROFILE":
            pt = profile_patch(r["id"])
            if pt:
                return {**r, "patch": pt}
        return r
    if v is None or isinstance(v, (bool, str)):
        return v
    if isinstance(v, int):
        return v if abs(v) < BIG else {"__t": "int", "v": str(v)}
    if isinstance(v, float):
        return {"__t": "float", "v": repr(v)}
    if isinstance(v, Fraction):
        return {"__t": "Fraction", "n": str(v.numerator), "d": str(v.denominator)}
    if isinstance(v, datetime.date):
        return {"__t": "date", "v": v.isoformat()}
    if isinstance(v, tuple):
        return {"__t": "tuple", "v": [enc(x, refs) for x in v]}
    if isinstance(v, (set, frozenset)):
        items = [enc(x, refs) for x in v]
        return {"__t": "set", "v": sorted(items, key=canon)}
    if isinstance(v, list):
        return [enc(x, refs) for x in v]
    if isinstance(v, dict):
        if all(isinstance(k, str) for k in v) and "__t" not in v:
            return {k: enc(x, refs) for k, x in v.items()}
        return {"__t": "kdict", "v": [[enc(k, refs), enc(x, refs)] for k, x in v.items()]}
    raise TypeError(type(v))


def canon(e):
    return json.dumps(e)


def refs_table():
    refs = {id(spec_data.CONFIG): {"__ref": "CONFIG"}}
    for k, p in spec_data.PROFILES.items():
        refs[id(p)] = {"__ref": "PROFILE", "id": k}
    for k, r in spec_data.REC.items():
        refs[id(r)] = {"__ref": "REC", "id": k}
    for k, g in spec_data.GROUPS.items():
        refs[id(g)] = {"__ref": "GROUP", "id": k}
    for k, d in engine.DERIVED.items():
        refs[id(d)] = {"__ref": "DERIVED", "id": k}
    return refs


def main():
    if not port.RESEARCH_AVAILABLE:
        raise SystemExit("research architecture not found (fixtures re-read it)")
    refs = refs_table()
    for k, p in spec_data.PROFILES.items():
        PRISTINE[k] = {key: id(v) for key, v in p.items()}
    TABLE_IDS["REC"] = list(map(id, spec_data.REC.values()))
    TABLE_IDS["PROFILES"] = list(map(id, spec_data.PROFILES.values()))
    names = [
        n
        for n in dir(engine)
        if callable(getattr(engine, n))
        and not isinstance(getattr(engine, n), type)
        and getattr(port, n, None) is getattr(engine, n)
    ]
    calls = []  # unique calls
    index = {}  # canonical (fn, args) -> call id
    pending = []  # call ids since the last fixture
    returned = {}  # id(result) -> (result, call id)

    def wrap(name, f):
        def w(*a, **k):
            st = state_patch(name in STATEFUL)
            args = canon([name, enc(list(a), refs), enc(k, refs), st])
            try:
                res = f(*a, **k)
            except Exception as ex:  # noqa: BLE001 - recorded, then re-raised
                out = {"raises": type(ex).__name__}
                res, exc = None, ex
            else:
                text = canon(enc(res))
                out = {"sha256": hashlib.sha256(text.encode()).hexdigest()}
                if isinstance(res, dict):
                    for key in ("status", "reason", "outcome"):
                        if isinstance(res.get(key), str):
                            out[key] = res[key]
                exc = None
            key = args
            cid = index.get(key)
            if cid is None:
                cid = index[key] = len(calls)
                parsed = json.loads(args)
                calls.append({"fn": name, "args": parsed[1], "kwargs": parsed[2],
                              **({"state_patch": parsed[3]} if parsed[3] else {}),
                              **out})
            elif {k2: v for k2, v in calls[cid].items()
                  if k2 not in ("fn", "args", "kwargs", "state_patch")} != out:
                raise SystemExit(f"non-deterministic call {name} {args[:600]} {calls[cid]} {out} fixture#{len(fixtures)}")
            if not pending or pending[-1] != cid:
                pending.append(cid)
            if exc is not None:
                raise exc
            returned[id(res)] = (res, cid)
            return res

        return w

    for n in names:
        setattr(port, n, wrap(n, getattr(engine, n)))

    fixtures = []
    orig_fx = port.fx

    def fx(name, category, got, expect_status, expect_reason=None):
        hit = returned.get(id(got))
        got_call = hit[1] if hit is not None and hit[0] is got else None
        orig_fx(name, category, got, expect_status, expect_reason)
        rec = port.FIXTURES[-1]
        fixtures.append({
            "name": name,
            "category": category,
            "expect_status": expect_status,
            "expect_reason": expect_reason,
            "python_ok": rec["ok"],
            "python_got": rec["got"],
            "got_call": got_call,
            "got": None if got_call is not None else enc(
                {"status": got.get("status", got.get("outcome")), "reason": got.get("reason")}
            ),
            "calls": list(pending),
        })
        pending.clear()
        returned.clear()

    port.fx = fx
    for s in port.FIXTURE_SECTIONS:
        getattr(port, s)()
    trailing = list(pending)
    report = json.loads(
        (ASTRO / "tests" / "data" / "muhurta_activity_rules" / "validation_report.json").read_text()
    )
    want = report["fixtures"] if "fixtures" in report else report["fixture_results"]
    assert len(fixtures) == len(want), (len(fixtures), len(want))
    assert all(f["python_ok"] for f in fixtures)
    out = {
        "spec_version": spec_data.SPEC_VERSION,
        "validate_py_sha256": spec_data.MANIFEST["validate_py_sha256"],
        "fixture_sections": list(port.FIXTURE_SECTIONS),
        "engine_functions": names,
        "calls": calls,
        "fixtures": fixtures,
        "trailing_calls": trailing,
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with gzip.open(OUT, "wt", encoding="ascii", compresslevel=9) as fh:
        json.dump(out, fh)
    print(len(fixtures), "fixtures,", len(calls), "unique calls ->", OUT, OUT.stat().st_size)


if __name__ == "__main__":
    main()
