"""Goldens for astrology/panchanga/festival_rule_engine.py.

Real festival snapshots (PanchangService.get_festival_snapshot) for 2026 drive
resolve_major_festival over every rule in festival_rules.py; random candidate
pairs drive every special truth table through resolve_special_festival_candidate.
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
from astrology.panchanga.festival_rules import FESTIVALS, TITHI_VRATAS  # noqa: E402
from astrology.panchanga.panchang_service import PanchangService  # noqa: E402

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "test",
                   "fixtures", "astrology", "panchanga")
rng = random.Random(20261022)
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
snaps: dict[str, dict] = {}


def snap(cal, d):
    key = f"{cal}|{d.isoformat()}"
    if key not in snaps:
        snaps[key] = copy.deepcopy(
            ps.get_festival_snapshot(d, LAT, LON, TZ, 0.0, None, cal))
    return copy.deepcopy(snaps[key])


ENGINE = FestivalRuleEngine(object())
RULES = {**{f"F|{k}": v for k, v in FESTIVALS.items()},
         **{f"V|{k}": v for k, v in TITHI_VRATAS.items()}}

# ---- resolve_major_festival over real snapshots ---------------------------------
major = []
used_rules = set()
for cal, start, days in (("Amanta", datetime.date(2026, 1, 1), 365),
                         ("Purnimanta", datetime.date(2026, 2, 10), 50),
                         ("Purnimanta", datetime.date(2026, 10, 1), 45)):
    for d in (start + datetime.timedelta(days=i) for i in range(days)):
        snap(cal, d)
    hits: dict[str, int] = {}
    for i in range(days):
        d = start + datetime.timedelta(days=i)
        for key, rule in RULES.items():
            res = err(lambda: ENGINE.resolve_major_festival(
                key[2:], copy.deepcopy(rule), d, snap(cal, d),
                snap(cal, d + datetime.timedelta(days=1)),
                lambda x: snap(cal, x)))
            keep = res is not None and hits.get(key, 0) < 4
            if res is None and rng.random() < 0.004:
                keep = True
            if keep:
                if res is not None:
                    hits[key] = hits.get(key, 0) + 1
                used_rules.add(key)
                major.append([cal, key, d.isoformat(), res])

# A plain engine (no transit engine) leaves Chandra Darshana unresolved.
plain = FestivalRuleEngine()
for key, rule in RULES.items():
    if rule.get("chandra_darshana_visibility"):
        d = datetime.date(2026, 3, 20)
        used_rules.add(key)
        major.append(["plain", key, d.isoformat(), err(lambda: plain.resolve_major_festival(
            key[2:], copy.deepcopy(rule), d, snap("Amanta", d),
            snap("Amanta", d + datetime.timedelta(days=1)), lambda x: snap("Amanta", x)))])

# ---- truth tables over random candidate pairs ------------------------------------
FLAGS = [
    "tithi_boundary_rule", "holika_lunar_eclipse_exception", "janmashtami_truth_table",
    "masik_janmashtami_truth_table", "vijayadashami_truth_table", "govatsa_truth_table",
    "mahashivaratri_truth_table", "diwali_truth_table", "prefer_tithi_entry_before_madhyahna",
    "ekadashi_nirnay_table", "require_vaishnava_ekadashi_today", "purnima_vrat_18_ghadi_rule",
    "pradosh_truth_table", "sankashti_truth_table", "vinayaki_chaturthi_truth_table",
    "narasimha_jayanti_truth_table", "raksha_bandhan_truth_table",
    "govardhan_annakut_truth_table", "nag_panchami_paraviddha_table",
    "durgashtami_paraviddha_table", "akshaya_tritiya_purvahna_table",
    "anant_chaturdashi_paraviddha_table", "navratri_pratipada_table",
    "durva_ashtami_purvaviddha_table", "lalita_panchami_aparahna_table",
    "akshaya_navami_purvahna_table", "naraka_chaturdashi_abhyanga_table",
    "darsha_amavasya_aparahna_table", "gauri_tritiya_parayuta_table",
    "madhyahna_purvatithi_vedha_rejection", "panchami_viddha_allowed",
    "ashtami_viddha_rejection", "trayodashi_viddha_rejection",
    "previous_tithi_viddha_rejection",
]
BASE_JD = 2461100.5


def q(lo, hi):
    return lo + (hi - lo) * rng.randint(0, 64) / 64.0


def cand(off, d):
    sr = BASE_JD + off + q(0.2, 0.3)
    c = {
        "date": (d + datetime.timedelta(days=off)).isoformat(),
        "day_offset": off,
        "sunrise_jd": sr,
        "sunset_jd": sr + q(0.4, 0.6),
        "next_sunrise_jd": sr + 1.0,
        "previous_sunrise_jd": sr - 1.0,
        "day_muhurta_seconds": rng.choice([0.0, q(2400.0, 3000.0)]),
        "dinamana_seconds": q(36000.0, 50000.0),
        "target_interval_start_jd": BASE_JD + q(-0.5, 1.5),
        "target_interval_end_jd": BASE_JD + q(0.5, 2.5),
        "target_window_start_jd": BASE_JD + off + q(0.2, 0.9),
        "target_window_overlap_seconds": rng.choice([0.0, 0.0, q(1.0, 9000.0), q(-5.0, 5.0)]),
        "target_window_coverage_ratio": rng.choice([0.0, 0.999, 1.0, q(0.0, 1.0)]),
        "score": rng.choice([0, 500, 1100, 19500, 20000, 25000]),
    }
    for k in ("target_at_karmakala", "nakshatra_matches", "preferred_weekday_matches",
              "target_during_observance", "rule_rejected", "target_at_sunrise",
              "prev_tithi_at_sunrise"):
        c[k] = rng.random() < 0.5
    for k in list(c):
        if k not in ("date", "day_offset") and rng.random() < 0.03:
            del c[k]
    return c


tables = []
for i in range(900):
    d = datetime.date(2026, 1, 1) + datetime.timedelta(days=rng.randint(0, 364))
    rule = {}
    flag = rng.choice(FLAGS)
    rule[flag] = rng.choice(["start", "end", "other"]) if flag == "tithi_boundary_rule" else True
    if rng.random() < 0.3:
        rule[rng.choice(FLAGS[1:])] = True
    rule["tithi"] = rng.choice([0, 4, 11, 13, 15, [4, 5], None])
    rule["fasting"] = rng.random() < 0.5
    rule["paksha"] = rng.choice(["Krishna", "Shukla"])
    rule["karmakala_type"] = rng.choice(["pradosha", "moonrise", "sunrise", "madhyahna"])
    rule["description"] = rng.choice(["Sankashti Chaturthi", "Other"])
    for k, opts in (("vriddhi_preference", ["first", "last"]),
                    ("kshaya_preference", ["first", "last", " Merged ", "host_day"]),
                    ("kshaya_accept_previous_tithi_vedha", [True, False]),
                    ("strict_karmakala", [True, False]),
                    ("resolution_policy", [None, {}, {"both_days_prefer_navami_yuta": True}])):
        if rng.random() < 0.5:
            rule[k] = rng.choice(opts)
    cands = [cand(0, d), cand(1, d)]
    ti = {"start_jd": BASE_JD + q(-0.5, 1.5), "end_jd": BASE_JD + q(0.5, 2.5)}
    if flag == "tithi_boundary_rule":
        ti = {"start_jd": jme.julday(d.year, d.month, d.day, 0.0) + q(-0.5, 2.5),
              "end_jd": jme.julday(d.year, d.month, d.day, 0.0) + q(-0.5, 2.5)}
    today = {"Resolution_Context": {"sunrise_jd": BASE_JD + q(0.2, 0.3),
                                    "sunset_jd": BASE_JD + q(0.6, 0.8)},
             "Lunar_Eclipse": rng.random() < 0.5}
    if rng.random() < 0.1:
        today["Resolution_Context"] = {}
    args = [d.isoformat(), copy.deepcopy(rule), copy.deepcopy(cands),
            copy.deepcopy(today), copy.deepcopy(ti)]
    res = err(lambda: ENGINE.resolve_special_festival_candidate(d, rule, cands, today, ti))
    tables.append([enc(args), res, err(lambda: ENGINE.uses_exclusive_truth_table(rule))])

# Phuldolotsava helpers and month gating over real snapshots.
phul = []
for key, rule in RULES.items():
    if ENGINE.is_phuldolotsava_rule(rule):
        used_rules.add(key)
        for i in range(60, 100):
            d = datetime.date(2026, 1, 1) + datetime.timedelta(days=i)
            phul.append([key, d.isoformat(), err(lambda: ENGINE.phuldolotsava_candidate_role(
                snap("Amanta", d), rule)), err(lambda: ENGINE.has_sunrise_nakshatra(
                    snap("Amanta", d), str(rule.get("nakshatra", "Uttara Phalguni"))))])

out = {
    "fre_rules": [[k, enc(RULES[k])] for k in sorted(used_rules)],
    "fre_snaps": [[k, enc(v)] for k, v in sorted(snaps.items())],
    "fre_major": major,
    "fre_tables": tables,
    "fre_phul": phul,
}
with gzip.GzipFile(os.path.join(DIR, "festival_rule_engine.json.gz"), "wb", mtime=0) as f:
    f.write(json.dumps({"cases": out}, ensure_ascii=False).encode())
print(len(major), sum(1 for m in major if m[3] is not None), len(tables), len(phul), len(snaps))
