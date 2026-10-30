"""Golden fixtures for astrology/yogas/engine.py, section by section.

    ASTROLOGY_DIR=/path/to/astrology python tool/astrology_parity/gen_yoga_engine_goldens.py
"""

from __future__ import annotations

import gzip
import json
import os
import copy
import random
import sys

ASTRO = os.environ.get("ASTROLOGY_DIR", "../astrology")
sys.path.insert(0, os.path.abspath(ASTRO))
os.chdir(os.path.abspath(ASTRO))

from astrology.yogas import engine as ye  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                   "test", "fixtures", "astrology", "yoga_engine_goldens.json.gz")
rng = random.Random(20261023)
PLANETS = ["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Rahu", "Ketu"]
EXTRA = ["Gulika", "Mandi", "Uranus"]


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
        return enc(fn())
    except (Exception, SystemExit) as e:  # noqa: BLE001
        return {"error": type(e).__name__, "message": str(e)}


def lonv():
    r = rng.random()
    if r < 0.12:
        return float(rng.randint(0, 11) * 30)
    if r < 0.15:
        return rng.choice([29.999999999999996, 359.99999999999994, 0.0, 15.0])
    return rng.uniform(0, 360)


def chart(k):
    names = PLANETS[:] + (EXTRA[:rng.randint(0, 3)] if k % 3 == 0 else [])
    if k % 7 == 2:
        rng.shuffle(names)
        names = names[:rng.randint(1, len(names))]
    pl = {p: lonv() for p in names}
    if k % 4 == 1:  # cluster in a few signs for Nabhasa shapes
        base = rng.randint(0, 11)
        spread = rng.choice([[0], [0, 6], [0, 3, 6, 9], [0, 4, 8], [1, 5, 9], [0, 1, 2, 3],
                             [0, 1, 2, 3, 4, 5, 6], [1, 3, 5, 7, 9, 11]])
        for p in pl:
            pl[p] = ((base + rng.choice(spread)) % 12) * 30 + rng.uniform(0, 30)
    if k % 9 == 7:
        a = rng.randint(0, 11)
        for p in pl:
            pl[p] = ((a + rng.choice([0, 1, 6, 11])) % 12) * 30 + rng.uniform(0, 30)
    if k % 6 == 5:
        own = {"Sun": [4, 0], "Moon": [3, 1], "Mars": [0, 7, 9], "Mercury": [2, 5], "Jupiter": [8, 11, 3],
               "Venus": [1, 6, 11], "Saturn": [9, 10, 6]}
        for p in own:
            if p in pl and rng.random() < 0.6:
                pl[p] = rng.choice(own[p]) * 30 + rng.uniform(0, 30)
    if k % 5 == 3 and "Sun" in pl:
        for p in ["Mercury", "Venus", "Jupiter", "Saturn", "Mars"]:
            if p in pl and rng.random() < 0.5:
                pl[p] = (pl["Sun"] + rng.uniform(-18, 18)) % 360.0
    return pl


def states_for(pl):
    vals = [True, False, 1, 0, None, "yes", "", 2.5]
    out = {}
    for p in pl:
        r = rng.random()
        if r < 0.3:
            continue
        d = {}
        if rng.random() < 0.7:
            d["is_retrograde"] = rng.choice(vals)
        if rng.random() < 0.7:
            d["is_combust"] = rng.choice(vals)
        out[p] = d
    return out


S2 = ["lakshmi", "shankha", "bheri", "mridanga", "chandra_mangala", "shakata", "subha", "kahala",
      "parvata", "adhi_yoga", "lagnadhi", "gaja_kesari", "kemadruma", "senadhipa", "amala", "asubha",
      "dharma_karmadhipati", "ubhayachari", "vesi", "vasi", "kalpadruma"]
S6 = ["chapa", "ardhachandra", "samudra", "sringataka", "sara", "vallaki", "brahma_trimurti",
      "hari_trimurti", "vishnu", "gola", "yuga", "soola", "shoola_arishta", "chamara", "srinatha",
      "kedara", "pasha", "maala", "sarpa", "sakata"]
S5 = ["neechabhanga", "sunapha", "anapha", "durudhara", "yupa", "shakti", "danda", "nala", "kamala",
      "vajra", "hala", "rajju", "musala", "yava", "vapi", "chakra", "matsya", "kurma", "vihaga", "gada",
      "vibhuka", "nauka", "koota", "chatra"]
# Extra-argument calls: (label, method, kwargs).
EXTRA_CALLS = [
    ("senadhipa_l1l7", "_check_senadhipa", {"refs": ["L1", "L7"], "need_both": False}),
    ("dharma_karmadhipati_strict", "_check_dharma_karmadhipati", {"one_sided_occupation": False}),
    ("neechabhanga_cancellation", "_check_neechabhanga", {"mode": "cancellation"}),
    ("brahma_trimurti_jp", "_check_brahma_trimurti", {"school": "jataka_parijata"}),
    ("hari_trimurti_jp", "_check_hari_trimurti", {"school": "jataka_parijata"}),
]
# yoga_options variants covering the option branches (index 0 = none).
OPTION_SETS = [
    None,
    {"strength_mode": "dignity", "mercury_benefic_rule": "always", "co_lord_mode": "stronger",
     "kalanidhi_sign_branch": False, "kalanidhi_link": "yuti"},
    {"shadbala_virupas": {"Sun": 400.0, "Moon": 300.0, "Mars": 350.0, "Mercury": 420.0,
                          "Jupiter": 380.0, "Venus": 340.0, "Saturn": 250.0}},
    {"moon_benefic_mode": "ashtami", "moon_ashtami_edge": "tithi_start",
     "moon_benefic_aspect_override": True, "moon_nature_mode": "ashtami_90",
     "shankha_school": "phaladeepika", "bheri_school": "jataka_parijata",
     "kahala_school": "jataka_parijata", "parvata_school": "phaladeepika",
     "srinatha_school": "phaladeepika", "matsya_school": "malefics_1_9",
     "matsya_chaturasra": "either", "kurma_each_house": True,
     "kurma_benefic_dignity_chart": "D1", "chamara_two_benefics": "across",
     "harihara_school": "raman", "arudha_co_lord_compare": "degree",
     "kusuma_school": "raman", "sarada_school": "jataka_parijata", "kalanidhi_link": "ckn",
     "upapada_house": 2},
    {"moon_benefic_requires_waxing": False, "gaja_kesari_mode": "jp", "kema_mode": "jaimini",
     "lagnadhi_mode": "jp", "asubha_mode": "jp", "adhi_reference": "moon", "adhi_min_benefics": 2,
     "adhi_no_malefics": True, "amala_occupants": "seven_grahas", "amala_exclusive": True,
     "amala_moon_as_benefic": True, "amala_reference": "moon", "bheri_exclusive": True,
     "bheri_include_nodes": True, "srinatha_school": "raman", "kahala_school": "phaladeepika",
     "gk_moon_counts_as_benefic": True, "gk_reject_moon_debilitated": True,
     "gk_enemy_sign_basis": "natural", "kalpadruma_accept_own": True,
     "mahapurusha_combust_gate": True, "mahapurusha_from_moon": True,
     "mahapurusha_luminary_conjunction_denies": True, "mahapurusha_malefic_aspect_denies": True,
     "mahapurusha_weak_luminary_mixed": True, "shakata_lagna_kendra_cancels": True,
     "chandra_mangala_mutual_aspect": True, "shankha_lords_together": True,
     "parvata_kendras_only_benefics": True, "parvata_lord_variant": True,
     "parvata_houses": [6, 8], "lagnadhi_houses": [6, 7, 8], "lagnadhi_fixed_lagna_only": True,
     "asubha_require_all": True, "yuti_max_orb": 10.0, "strength_mode": "shadbala"},
    {"gaja_kesari_mode": "phaladeepika", "srinatha_school": "jataka_parijata",
     "kema_jp71_formation": True, "kema_jp_bhanga": True, "kema_jb_13_15": True,
     "kema_all_four_kendras_cancels": True, "kema_aspect_on_moon_cancels": True,
     "kema_aspected_by_all_cancels": True, "kema_conjunction_cancels": True,
     "kema_kendra_from_moon_cancels": True, "kema_lagna_kendra_cancels": True,
     "kema_moon_in_kendra_cancels": True, "moon_is_benefic": True,
     "bheri_occupants": ["Sun", "Moon", "Jupiter", "Venus", "Rahu"], "harihara_school": "jataka_parijata",
     "sarada_split": True, "devendra_require_strong": True, "kalanidhi_link": "drishti",
     "budhaditya_min_separation": 10.0},
]
S7 = ["khadga", "mahabhagya", "shrapit", "kusuma", "vahan", "jaimini_rajayoga", "jaimini_ak_amk",
      "jaimini_ak_dk", "jaimini_ak_pk", "jaimini_amk_pk", "parijata_classic", "sharada", "srikantha",
      "virinchi", "karakamsa_guru_krishi", "sanjeevani", "upapada", "subhargala", "poornargala",
      "tripadargala", "ardhargala", "padargala", "argala", "kendra_kona_rajayoga", "sarada",
      "guru_gangadhara", "amitayu", "amsavatara", "budhaditya", "devendra", "kalanidhi"]
S7_CALLS = [
    ("jaimini_rajayoga_any", "_check_jaimini_rajayoga", {"mode": "any"}),
    ("jaimini_rajayoga_vargas", "_check_jaimini_rajayoga", {"vargas": ("D1", "D9", "D3")}),
    ("jaimini_rajayoga_split", "_check_jaimini_rajayoga",
     {"same_planet": False, "occupation_counts": True, "vargas": ("D1", "D9")}),
    ("jaimini_ak_pk_39_6", "_check_jaimini_ak_pk", {"school": "bphs_39_6"}),
    ("parijata_own_d1", "_check_parijata_classic", {"allow_own_sign": True, "navamsa_of": "D1"}),
    ("subhargala_legacy", "_check_subhargala", {"school": "legacy"}),
    ("subhargala_strict", "_check_subhargala",
     {"min_order": 4, "reverse_even": "only", "strict_vacant": True, "rahu_spoils": False}),
    ("subhargala_never", "_check_subhargala", {"min_order": 2, "reverse_even": "never"}),
    ("poornargala_legacy", "_check_poornargala", {"school": "legacy"}),
    ("poornargala_any", "_check_poornargala", {"min_order": 1}),
    ("tripadargala_legacy", "_check_tripadargala", {"school": "legacy"}),
    ("tripadargala_any", "_check_tripadargala", {"min_order": 1, "rahu_spoils": False}),
    ("ardhargala_legacy", "_check_ardhargala", {"school": "legacy"}),
    ("ardhargala_any", "_check_ardhargala", {"min_order": 1, "reverse_even": "only"}),
    ("ardhargala_bad", "_check_ardhargala", {"school": "x"}),
    ("padargala_legacy", "_check_padargala", {"school": "legacy_ak"}),
    ("padargala_any", "_check_padargala", {"min_order": 1, "strict_vacant": True}),
    ("kendra_kona_placement", "_check_kendra_kona_rajayoga",
     {"use_placement": True, "evil_houses": (3, 6, 8, 11, 12), "one_sided_occupation": False}),
    ("kendra_kona_no_one_sided", "_check_kendra_kona_rajayoga", {"one_sided_occupation": False}),
]
# ctx additions for the birth-time and gender dependent checks.
S7_CTX = [{}, {"gender": "male"}, {"gender": "Female"}, {"is_day_birth": True},
          {"is_day_birth": False, "gender": "male"}, {"is_day_birth": 0}]
S7_CTX_CHECKS = ["mahabhagya", "kalanidhi", "upapada"]
ADJ = [(c, o, e) for c in ["Moon", "Sun", "Mars", "Pluto"] for o in [1, 2, 12, 14, -1]
       for e in [[], ["Sun", "Rahu", "Ketu"]]]
MAHA = ["Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Sun", "Rahu"]

S8 = ["jaimini_kemadruma", "brihat_dhana", "brahmanda_buddhi", "chandra_mouleeswara", "dattatreya",
      "dharma_karma_saptarishi", "guru_chandra", "sthira_rashi_raja", "chatra_garga",
      "surya_vyaya_daridra_garga", "garga_mula_raja", "tejo_agni", "vishesha_raja_garga",
      "vimsati_dina_mrityu", "makuta", "suki_nadi", "nihsva", "mrityu", "kuhu", "pamara", "duskrti",
      "nirbhagya", "dur", "daridra_phaladeepika", "daridra_11th_lord", "goluka_pravrajya",
      "hamsa_pravrajya", "shakti_pravrajya", "muni_ayu", "bhadra_dosha", "gulika_dosha",
      "jaimini_ayu", "parajata", "shashta_varsha_mrityu", "kaalsarp", "bahistree",
      "suka_housing_deprivation", "suka_residence_ownership", "arishta_bhanga_kendra_shubha",
      "jaimini_daridra"]
# Verifier (class-level) option variants for the S8 checks (index 0 = defaults).
S8_OPTS = [
    {},
    {"pd_bhava_mode": "lord_only", "node_aspects": True, "daridra_42_5_ripu": "enemy_sign",
     "muni_varga_count": "at_least", "bhadra_jupiter_cancel": True, "parajata_mode": "karakamsa",
     "arishta_bhanga_mode": "db_garga", "pravrajya_kendra_trikona": True,
     "pravrajya_war_mode": "bj_15_2", "jaimini_kakshya": False, "shashta_mode": "any",
     "shashta_garga_houses": (6, 8, 12), "gulika_houses": (1, 10), "kaalsarp_mode": "same_sign_breaks",
     "jaimini_daridra_mode": "bphs_29_32", "pravrajya_jataka_tattva": True,
     "moon_nature_mode": "ashtami_90", "krura_shashtyamsha_source": "santhanam",
     "shashtyamsha_even_sign_rule": "swap_nature", "pravrajya_order_table": "saravali_20",
     "pravrajya_pd_27_2": True},
    {"arishta_hora_sara": True, "arishta_10_9_mode": "all_quantified", "arishta_10_9_nodes": True,
     "arishta_moon_bhanga": True, "moon_full_mode": "shukla_any", "arishta_saravali_12_3": True,
     "jb_16_12_mode": "disjunctive", "tripushkara_nakshatra": "tripada_nakshatras",
     "arishta_sc_11": True, "shashta_mode": "saravali_10_7", "krura_shashtyamsha_source": "pd_3_5_etext",
     "moon_benefic_association": True, "saravali_10_8_benefics": ("Jupiter",)},
    {"arishta_moon_bhanga": True, "arishta_10_9_mode": "pvr", "shashta_mode": "jp_4_44",
     "krura_shashtyamsha_source": "none", "arishta_bhanga_10_5": False, "arishta_bphs_10_9": False,
     "pravrajya_order_table": "bphs_79"},
]
S8_VARGAS = ["D2", "D3", "D7", "D9", "D10", "D12", "D16", "D30", "D60"]


def s8_extras(pl):
    out = [{}, {"tithi": rng.randint(1, 30), "weekday": rng.randint(0, 6)},
           {"karakas": {"Atmakaraka": rng.choice(PLANETS[:7])},
            "arudhas": {"AL": lonv(), "A7": lonv()}}]
    out.append({"charts": {d: {p: lonv() for p in pl} for d in S8_VARGAS},
                "planetary_states": {p: {"shadbala": float(rng.randint(300, 600)),
                                         "war_defeated": rng.random() < 0.3,
                                         "is_combust": rng.random() < 0.2} for p in pl},
                "yoga_options": {"strength_mode": "dignity"}})
    return out


def capture_ctx(v, *args, **kw):
    box = {}
    v.yogas = [{"name": "probe"}]
    orig = v.check_library
    v.check_library = lambda name, ctx: box.setdefault("ctx", ctx) and False
    v.verify_chart(*args, **kw)
    v.check_library = orig
    return box["ctx"]


# Hand-picked placements (found by search) so that rarely formed yogas are
# exercised (Yava, Matsya and two further rare placements).
CRAFTED = [
    ({"Sun": 315.0, "Moon": 195.0, "Mars": 75.0, "Mercury": 165.0, "Jupiter": 345.0, "Venus": 165.0,
      "Saturn": 255.0, "Rahu": 75.0, "Ketu": 165.0}, 255.0),
    ({"Sun": 45.0, "Moon": 255.0, "Mars": 135.0, "Mercury": 45.0, "Jupiter": 165.0, "Venus": 285.0,
      "Saturn": 15.0, "Rahu": 135.0, "Ketu": 285.0}, 285.0),
    ({"Sun": 105.0, "Moon": 225.0, "Mars": 255.0, "Mercury": 75.0, "Jupiter": 105.0, "Venus": 105.0,
      "Saturn": 75.0, "Rahu": 75.0, "Ketu": 195.0}, 345.0),
    ({"Sun": 80.0, "Moon": 70.0, "Mars": 10.0, "Mercury": 75.0, "Jupiter": 200.0, "Venus": 100.0,
      "Saturn": 300.0, "Rahu": 20.0, "Ketu": 200.0}, 195.0),
]

rows = []
for k in range(500 + len(CRAFTED)):
    if k < 500:
        pl = chart(k)
        asc = lonv()
    else:
        pl, asc = CRAFTED[k - 500]
    kw = {}
    if k % 3 == 1:
        kw["planetary_states"] = states_for(pl)
    if k % 11 == 5:
        kw["external_charts"] = {"D9": {p: lonv() for p in pl}, "D2": {}}
    if k % 13 == 4:
        kw["all_bodies"] = dict(pl, Gulika=lonv())
    if k % 17 == 9:
        kw["special_lagnas"] = {"HL": lonv()}
        kw["arudhas"] = {"AL": lonv()}
        kw["chart_type"] = "D9"
    if k % 7 == 3:
        kw["special_lagnas"] = {"HL": lonv(), "GL": lonv()}
    oi = k % len(OPTION_SETS)
    if OPTION_SETS[oi] is not None:
        kw["yoga_options"] = copy.deepcopy(OPTION_SETS[oi])
    v = ye.YogaVerifier()
    ctx = capture_ctx(v, pl, asc, **kw)
    row = {"planets": enc(pl), "asc": enc(asc),
           "kw": {"map": [[a, enc(b)] for a, b in kw.items()]}, "ctx": enc(ctx)}
    row["s1"] = {
        "bhadra": err(lambda: v._check_bhadra(ctx)),
        "hamsa": err(lambda: v._check_hamsa(ctx)),
        "malavya": err(lambda: v._check_malavya(ctx)),
        "sasa": err(lambda: v._check_sasa(ctx)),
        "ruchaka": err(lambda: v._check_ruchaka(ctx)),
        "maha": [err(lambda: v._check_mahapurusha(p, ctx)) for p in MAHA],
        "occupied": err(lambda: v._get_occupied_houses(ctx)),
        "strong": [err(lambda: v._is_strong(p, ctx)) for p in PLANETS + ["Pluto"]],
        "retro": [err(lambda: v._is_retrograde(p, ctx)) for p in PLANETS + ["Pluto"]],
        "combust": [err(lambda: v._is_combust(p, ctx)) for p in PLANETS + ["Pluto"]],
        "weak": [err(lambda: v._is_weak(p, ctx)) for p in PLANETS + ["Pluto"]],
        "dignity": [err(lambda: v._get_dignity(p, pl.get(p, 10.0), ctx)) for p in PLANETS],
        "format": [err(lambda: v._format_result(d, ctx, s)) for d, s in [
            ({"name": "A"}, None), ({"name": "B", "system": "Jaimini", "rule": "r",
                                     "cancellation_rules": ["x"], "strength_conditions": []}, {"score": 1}),
            ({}, {}), ({"description": "d"}, True)]],
    }
    row["s2"] = {n: err(lambda: getattr(v, "_check_" + n)(ctx)) for n in S2}
    row["sx"] = {lab: err(lambda: getattr(v, m)(ctx, **a)) for lab, m, a in EXTRA_CALLS}
    row["s3"] = {
        "benefic": [err(lambda: v._has_benefic_in_house(h, ctx)) for h in range(0, 14)],
        "safe": [err(lambda: v._is_house_safe(h, ctx)) for h in range(0, 14)],
    }
    row["s4"] = {
        "adj": [err(lambda: v._check_adj(c, o, e, ctx)) for c, o, e in ADJ],
        "al": err(lambda: v._get_arudha_lagna(ctx)),
    }
    row["s6"] = {n: err(lambda: getattr(v, "_check_" + n)(ctx)) for n in S6}
    row["s6"]["count"] = err(lambda: v._count_occupied_signs(ctx))
    row["s5"] = {n: err(lambda: getattr(v, "_check_" + n)(ctx)) for n in S5}
    row["s5x"] = {
        "adjSub": [err(lambda: v._check_adj_with_subset(c, o, e, ctx, sub)) for c, o, e in ADJ
                   for sub in [None, [], ["Mars", "Jupiter"]]],
        "c4": [err(lambda: v._check_4_continuous_houses(ctx, h)) for h in range(-1, 14)],
        "c7": [err(lambda: v._check_7_consecutive_houses(ctx, h)) for h in range(-1, 14)],
    }
    row["s7"] = {n: err(lambda: getattr(v, "_check_" + n)(ctx)) for n in S7}
    row["s7x"] = {lab: err(lambda: getattr(v, m)(ctx, **a)) for lab, m, a in S7_CALLS}
    row["s7c"] = [{n: err(lambda: getattr(v, "_check_" + n)(dict(ctx, **extra)))
                   for n in S7_CTX_CHECKS} for extra in S7_CTX]
    vs = [v] + [ye.YogaVerifier(None, o) for o in S8_OPTS[1:]]
    row["s8"] = [{n: err(lambda: getattr(w, "_check_" + n)(copy.deepcopy(ctx))) for n in S8} for w in vs]
    extras = s8_extras(pl)
    row["s8ctx"] = [{"map": [[a, enc(b)] for a, b in e.items()]} for e in extras]
    row["s8c"] = [[{n: err(lambda: getattr(w, "_check_" + n)(dict(copy.deepcopy(ctx), **e))) for n in S8}
                   for w in vs] for e in extras]
    rows.append(row)

with gzip.open(OUT, "wt") as fh:
    json.dump({"s6": S6, "s5": S5, "adj": [list(a) for a in ADJ], "s2": S2, "maha": MAHA,
               "extra": [lab for lab, _, _ in EXTRA_CALLS], "planets": PLANETS + ["Pluto"],
               "s7": S7, "s7x": [lab for lab, _, _ in S7_CALLS], "s7c": S7_CTX_CHECKS,
               "s7ctx": [{"map": [[a, enc(b)] for a, b in e.items()]} for e in S7_CTX],
               "s8": S8, "s8opts": [enc(o) for o in S8_OPTS], "rows": rows}, fh)
print(OUT, os.path.getsize(OUT))
