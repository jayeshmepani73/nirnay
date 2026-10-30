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

S9 = ["sreemanta", "lakshmi_narayana", "karmadhipati", "bhagya_yoga", "vidya_yoga", "indra_yoga",
      "shakra_yoga", "vishwa_yoga", "kala_yoga", "subhapada", "narayana_angular", "shiva_yoga_raj",
      "brahma_specific", "hara_bphs", "kashyapa_dhana", "sivaraja", "parama_raja", "viparita_uk",
      "vasumati_yoga", "devaloka_yoga", "gopura_yoga", "simhasana_yoga", "rashmi_yoga",
      "paramparagat_vivah", "satkalatra_yoga", "subharya_yoga", "kamboola", "gairi_kamboola",
      "duphali_kuttha", "dhenu", "saurya", "jaladhi", "astra", "kama", "asura", "khyati",
      "subhakartari", "parijata_yoga", "dharma_karmadhipati_bhrigu", "kantaka_nadi",
      "saraswati_nadi", "ashta_lakshmi", "venus_node_raja", "garga_arishta_mars_jup",
      "garga_arishta_rahu_moon", "garga_dhana_4planets", "garga_raja_jup_ven12",
      "garga_raja_jup8_ven3", "garga_raja_libra", "garga_raja_moon_mer_gem9",
      "garga_raja_moon_sat2_jup_ari", "garga_raja_sat6_libra", "garga_raja_sun9_leo",
      "garga_raja_ven_jup_moon_pisces", "garga_shubha_jiva_lagna", "chandratreya",
      "pushkala_bharadvaja", "brihaspati_raja", "gurumangala", "kashyapa_dharma_karma", "jivatma",
      "karma_klesha", "kashyapa_pitra_dosha", "pitra_matra", "brahmaloka", "paravata_lomasa",
      "parijata_lomasa", "shakravahana", "shridhama", "gauri"]
# Checks taking extra arguments: (label, method, positional args with "CTX" marking the
# context, keyword args).
S9_CALLS = ([("vn%d" % h, "_check_viparita_named", [h, "CTX"], {}) for h in (6, 8, 12, 5)]
            + [("vnm%d" % h, "_check_viparita_named", [h, "CTX"], {"require_malefic_on_bhava": True})
               for h in (6, 8, 12)]
            + [("vnu%d" % h, "_check_viparita_named", [h, "CTX"], {"school": "uttara_kalamrita"})
               for h in (6, 8, 12)]
            + [("vuk%d" % h, "_check_viparita_uk", ["CTX", h], {}) for h in (6, 8, 12)]
            + [("bg%d" % h, "_check_bhava_yoga_generic", [h, "CTX"], {}) for h in range(1, 13)]
            + [("gauri_alt", "_check_gauri", ["CTX"], {"school": "raman_alternate"})])
# ctx-level variants (yoga_options and the ctx keys the S9 checks read).
S9_CTX = [
    {},
    {"yoga_options": {"sreemanta_rule": "db_2nd", "bhagya_rule": "db_l9_kendra",
                      "vidya_same_lord_counts": True, "brahma_report_partial": True,
                      "pd_bhava_conjunctive": False, "subhakartari_pure": True,
                      "vasumati_min_benefics": 2, "garga_sun9_leo_rajayoga": True,
                      "varga_at_least": True, "varga_count_vargottama": True},
     "pushkala_reading": "hora_sara", "strength_mode": "dignity"},
    {"yoga_options": {"sreemanta_aspect": "graha", "bhagya_rule": "raman_241",
                      "varga_arudha_kendra_lords": False, "varga_at_least": True,
                      "varga_shayanadi_avasthas": ["Sayana", "Nidra"],
                      "shadbala_virupas": {"Sun": 400.0, "Moon": 300.0, "Mars": 250.0,
                                           "Jupiter": 500.0, "Venus": 280.0}},
     "pushkala_reading": "raman", "pushkala_aspector": "benefic"},
    {"pushkala_reading": "raman_optional", "shadbala": {"Mercury": 300, "Saturn": 400.5}},
]

TAJIKA_KEYS = ["ikkavala", "induvara", "itthasala", "isarapha", "nakta", "yamaya", "manau",
               "kamboola", "gairi_kamboola", "khallasara", "radda", "duhphali_kuttha",
               "dutthottha_davira", "tambira", "kuttha", "duruhpha"]


def contacts_sorted(r):
    """Sort the kuttha contact lists, which Python builds from sets."""
    if isinstance(r, dict):
        for k in ("benefic_contacts", "malefic_contacts"):
            if isinstance(r.get(k), list):
                r[k] = sorted(r[k])
        for x in r.values():
            contacts_sorted(x)
    return r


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

# Placements under which checks that never form on the random charts do form, so
# that their formed path is exercised: (check, planets, ascendant, verify_chart
# keywords, extra ctx keys). The generator asserts that each one forms.
TARGETED = [('indra_yoga',
      {'Sun': 302.5,
       'Moon': 298.0,
       'Mars': 328.0,
       'Mercury': 40.0,
       'Jupiter': 208.0,
       'Venus': 75.0,
       'Saturn': 110.0,
       'Rahu': 335.0,
       'Ketu': 155.0},
      177.0,
      {},
      {}),
     ('garga_raja_jup8_ven3',
      {'Sun': 40.0,
       'Moon': 50.0,
       'Mars': 10.0,
       'Mercury': 50.0,
       'Jupiter': 58.0,
       'Venus': 268.0,
       'Saturn': 310.0,
       'Rahu': 65.0,
       'Ketu': 245.0},
      183.0,
      {'planetary_states': {'Sun': {'shadbala': 609.0, 'is_combust': False},
                            'Moon': {'shadbala': 474.0, 'is_combust': False},
                            'Mars': {'shadbala': 665.0, 'is_combust': False},
                            'Mercury': {'shadbala': 632.0, 'is_combust': False},
                            'Jupiter': {'shadbala': 414.0, 'is_combust': False},
                            'Venus': {'shadbala': 377.0, 'is_combust': False},
                            'Saturn': {'shadbala': 353.0, 'is_combust': False}}},
      {'charts': {'D2': {'Sun': 319.0,
                         'Moon': 48.0,
                         'Mars': 210.0,
                         'Mercury': 354.0,
                         'Jupiter': 12.0,
                         'Venus': 355.0,
                         'Saturn': 96.0,
                         'Rahu': 254.0,
                         'Ketu': 43.0},
                  'D3': {'Sun': 350.0,
                         'Moon': 318.0,
                         'Mars': 190.0,
                         'Mercury': 72.0,
                         'Jupiter': 215.0,
                         'Venus': 311.0,
                         'Saturn': 315.0,
                         'Rahu': 160.0,
                         'Ketu': 321.0},
                  'D7': {'Sun': 7.0,
                         'Moon': 279.0,
                         'Mars': 84.0,
                         'Mercury': 138.0,
                         'Jupiter': 209.0,
                         'Venus': 133.0,
                         'Saturn': 68.0,
                         'Rahu': 18.0,
                         'Ketu': 97.0},
                  'D9': {'Sun': 38.0,
                         'Moon': 183.0,
                         'Mars': 30.0,
                         'Mercury': 105.0,
                         'Jupiter': 300.0,
                         'Venus': 95.0,
                         'Saturn': 210.0,
                         'Rahu': 248.0,
                         'Ketu': 181.0},
                  'D10': {'Sun': 307.0,
                          'Moon': 120.0,
                          'Mars': 0.0,
                          'Mercury': 290.0,
                          'Jupiter': 109.0,
                          'Venus': 222.0,
                          'Saturn': 359.0,
                          'Rahu': 61.0,
                          'Ketu': 103.0},
                  'D12': {'Sun': 352.0,
                          'Moon': 220.0,
                          'Mars': 104.0,
                          'Mercury': 227.0,
                          'Jupiter': 315.0,
                          'Venus': 262.0,
                          'Saturn': 49.0,
                          'Rahu': 223.0,
                          'Ketu': 257.0},
                  'D16': {'Sun': 285.0,
                          'Moon': 161.0,
                          'Mars': 98.0,
                          'Mercury': 334.0,
                          'Jupiter': 211.0,
                          'Venus': 346.0,
                          'Saturn': 181.0,
                          'Rahu': 170.0,
                          'Ketu': 318.0},
                  'D30': {'Sun': 106.0,
                          'Moon': 6.0,
                          'Mars': 123.0,
                          'Mercury': 46.0,
                          'Jupiter': 169.0,
                          'Venus': 293.0,
                          'Saturn': 244.0,
                          'Rahu': 192.0,
                          'Ketu': 141.0},
                  'D60': {'Sun': 137.0,
                          'Moon': 192.0,
                          'Mars': 254.0,
                          'Mercury': 229.0,
                          'Jupiter': 333.0,
                          'Venus': 208.0,
                          'Saturn': 101.0,
                          'Rahu': 7.0,
                          'Ketu': 136.0}},
       'planetary_states': {'Sun': {'shadbala': 558.0},
                            'Moon': {'shadbala': 691.0},
                            'Mars': {'shadbala': 552.0},
                            'Mercury': {'shadbala': 740.0},
                            'Jupiter': {'shadbala': 407.0},
                            'Venus': {'shadbala': 553.0},
                            'Saturn': {'shadbala': 573.0}},
       'karakas': {'Atmakaraka': 'Mercury'},
       'arudhas': {'AL': 123.0},
       'tithi': 12,
       'weekday': 0}),
     ('garga_dhana_4planets',
      {'Sun': 310.0,
       'Moon': 28.0,
       'Mars': 285.0,
       'Mercury': 190.0,
       'Jupiter': 332.5,
       'Venus': 40.0,
       'Saturn': 310.0,
       'Rahu': 75.0,
       'Ketu': 255.0},
      273.0,
      {'planetary_states': {'Sun': {'shadbala': 312.0, 'is_combust': False},
                            'Moon': {'shadbala': 551.0, 'is_combust': False},
                            'Mars': {'shadbala': 348.0, 'is_combust': False},
                            'Mercury': {'shadbala': 670.0, 'is_combust': False},
                            'Jupiter': {'shadbala': 317.0, 'is_combust': False},
                            'Venus': {'shadbala': 333.0, 'is_combust': False},
                            'Saturn': {'shadbala': 336.0, 'is_combust': False}}},
      {}),
     ('goluka_pravrajya',
      {'Sun': 135.0,
       'Moon': 70.0,
       'Mars': 88.0,
       'Mercury': 15.0,
       'Jupiter': 88.0,
       'Venus': 80.0,
       'Saturn': 320.0,
       'Rahu': 215.0,
       'Ketu': 35.0},
      183.0,
      {},
      {'charts': {'D2': {'Sun': 182.0,
                         'Moon': 90.0,
                         'Mars': 145.0,
                         'Mercury': 55.0,
                         'Jupiter': 327.0,
                         'Venus': 104.0,
                         'Saturn': 159.0,
                         'Rahu': 341.0,
                         'Ketu': 242.0},
                  'D3': {'Sun': 233.0,
                         'Moon': 193.0,
                         'Mars': 101.0,
                         'Mercury': 147.0,
                         'Jupiter': 152.0,
                         'Venus': 15.0,
                         'Saturn': 72.0,
                         'Rahu': 150.0,
                         'Ketu': 163.0},
                  'D7': {'Sun': 60.0,
                         'Moon': 27.0,
                         'Mars': 10.0,
                         'Mercury': 0.0,
                         'Jupiter': 150.0,
                         'Venus': 9.0,
                         'Saturn': 200.0,
                         'Rahu': 167.0,
                         'Ketu': 29.0},
                  'D9': {'Sun': 292.0,
                         'Moon': 39.0,
                         'Mars': 260.0,
                         'Mercury': 102.0,
                         'Jupiter': 119.0,
                         'Venus': 11.0,
                         'Saturn': 350.0,
                         'Rahu': 220.0,
                         'Ketu': 60.0},
                  'D10': {'Sun': 183.0,
                          'Moon': 64.0,
                          'Mars': 9.0,
                          'Mercury': 224.0,
                          'Jupiter': 125.0,
                          'Venus': 352.0,
                          'Saturn': 148.0,
                          'Rahu': 196.0,
                          'Ketu': 249.0},
                  'D12': {'Sun': 19.0,
                          'Moon': 70.0,
                          'Mars': 335.0,
                          'Mercury': 213.0,
                          'Jupiter': 330.0,
                          'Venus': 240.0,
                          'Saturn': 330.0,
                          'Rahu': 341.0,
                          'Ketu': 158.0},
                  'D16': {'Sun': 195.0,
                          'Moon': 192.0,
                          'Mars': 190.0,
                          'Mercury': 346.0,
                          'Jupiter': 356.0,
                          'Venus': 45.0,
                          'Saturn': 252.0,
                          'Rahu': 25.0,
                          'Ketu': 168.0},
                  'D30': {'Sun': 23.0,
                          'Moon': 106.0,
                          'Mars': 359.0,
                          'Mercury': 82.0,
                          'Jupiter': 170.0,
                          'Venus': 52.0,
                          'Saturn': 183.0,
                          'Rahu': 244.0,
                          'Ketu': 148.0},
                  'D60': {'Sun': 79.0,
                          'Moon': 24.0,
                          'Mars': 37.0,
                          'Mercury': 342.0,
                          'Jupiter': 32.0,
                          'Venus': 131.0,
                          'Saturn': 108.0,
                          'Rahu': 143.0,
                          'Ketu': 1.0}},
       'planetary_states': {'Sun': {'shadbala': 636.0},
                            'Moon': {'shadbala': 735.0},
                            'Mars': {'shadbala': 516.0},
                            'Mercury': {'shadbala': 454.0},
                            'Jupiter': {'shadbala': 673.0},
                            'Venus': {'shadbala': 498.0},
                            'Saturn': {'shadbala': 577.0}},
       'karakas': {'Atmakaraka': 'Jupiter'},
       'arudhas': {'AL': 338.0},
       'tithi': 30,
       'weekday': 0}),
     ('shakti_pravrajya',
      {'Sun': 272.5,
       'Moon': 320.0,
       'Mars': 298.0,
       'Mercury': 285.0,
       'Jupiter': 122.5,
       'Venus': 230.0,
       'Saturn': 280.0,
       'Rahu': 255.0,
       'Ketu': 75.0},
      57.0,
      {'planetary_states': {'Sun': {'shadbala': 647.0, 'is_combust': False},
                            'Moon': {'shadbala': 560.0, 'is_combust': False},
                            'Mars': {'shadbala': 686.0, 'is_combust': False},
                            'Mercury': {'shadbala': 470.0, 'is_combust': False},
                            'Jupiter': {'shadbala': 645.0, 'is_combust': False},
                            'Venus': {'shadbala': 446.0, 'is_combust': False},
                            'Saturn': {'shadbala': 501.0, 'is_combust': False}}},
      {}),
     ('hamsa_pravrajya',
      {'Sun': 160.0,
       'Moon': 250.0,
       'Mars': 160.0,
       'Mercury': 182.5,
       'Jupiter': 170.0,
       'Venus': 178.0,
       'Saturn': 182.5,
       'Rahu': 345.0,
       'Ketu': 165.0},
      345.0,
      {'planetary_states': {'Sun': {'shadbala': 469.0, 'is_combust': False},
                            'Moon': {'shadbala': 684.0, 'is_combust': False},
                            'Mars': {'shadbala': 376.0, 'is_combust': False},
                            'Mercury': {'shadbala': 365.0, 'is_combust': False},
                            'Jupiter': {'shadbala': 521.0, 'is_combust': False},
                            'Venus': {'shadbala': 540.0, 'is_combust': False},
                            'Saturn': {'shadbala': 314.0, 'is_combust': False}}},
      {'charts': {'D2': {'Sun': 27.0,
                         'Moon': 160.0,
                         'Mars': 342.0,
                         'Mercury': 251.0,
                         'Jupiter': 256.0,
                         'Venus': 151.0,
                         'Saturn': 292.0,
                         'Rahu': 178.0,
                         'Ketu': 310.0},
                  'D3': {'Sun': 269.0,
                         'Moon': 220.0,
                         'Mars': 208.0,
                         'Mercury': 106.0,
                         'Jupiter': 32.0,
                         'Venus': 340.0,
                         'Saturn': 21.0,
                         'Rahu': 123.0,
                         'Ketu': 152.0},
                  'D7': {'Sun': 320.0,
                         'Moon': 210.0,
                         'Mars': 317.0,
                         'Mercury': 241.0,
                         'Jupiter': 348.0,
                         'Venus': 186.0,
                         'Saturn': 97.0,
                         'Rahu': 83.0,
                         'Ketu': 97.0},
                  'D9': {'Sun': 187.0,
                         'Moon': 14.0,
                         'Mars': 139.0,
                         'Mercury': 112.0,
                         'Jupiter': 119.0,
                         'Venus': 191.0,
                         'Saturn': 179.0,
                         'Rahu': 210.0,
                         'Ketu': 122.0},
                  'D10': {'Sun': 263.0,
                          'Moon': 318.0,
                          'Mars': 123.0,
                          'Mercury': 59.0,
                          'Jupiter': 210.0,
                          'Venus': 297.0,
                          'Saturn': 165.0,
                          'Rahu': 244.0,
                          'Ketu': 19.0},
                  'D12': {'Sun': 13.0,
                          'Moon': 328.0,
                          'Mars': 232.0,
                          'Mercury': 189.0,
                          'Jupiter': 337.0,
                          'Venus': 232.0,
                          'Saturn': 352.0,
                          'Rahu': 207.0,
                          'Ketu': 42.0},
                  'D16': {'Sun': 217.0,
                          'Moon': 16.0,
                          'Mars': 71.0,
                          'Mercury': 93.0,
                          'Jupiter': 40.0,
                          'Venus': 243.0,
                          'Saturn': 260.0,
                          'Rahu': 244.0,
                          'Ketu': 156.0},
                  'D30': {'Sun': 308.0,
                          'Moon': 212.0,
                          'Mars': 124.0,
                          'Mercury': 308.0,
                          'Jupiter': 197.0,
                          'Venus': 106.0,
                          'Saturn': 44.0,
                          'Rahu': 191.0,
                          'Ketu': 216.0},
                  'D60': {'Sun': 42.0,
                          'Moon': 212.0,
                          'Mars': 165.0,
                          'Mercury': 53.0,
                          'Jupiter': 317.0,
                          'Venus': 306.0,
                          'Saturn': 245.0,
                          'Rahu': 45.0,
                          'Ketu': 10.0}},
       'planetary_states': {'Sun': {'shadbala': 508.0},
                            'Moon': {'shadbala': 723.0},
                            'Mars': {'shadbala': 565.0},
                            'Mercury': {'shadbala': 534.0},
                            'Jupiter': {'shadbala': 480.0},
                            'Venus': {'shadbala': 548.0},
                            'Saturn': {'shadbala': 698.0}},
       'karakas': {'Atmakaraka': 'Sun'},
       'arudhas': {'AL': 125.0},
       'tithi': 7,
       'weekday': 1}),
     ('makuta',
      {'Sun': 130.0,
       'Moon': 165.0,
       'Mars': 165.0,
       'Mercury': 230.0,
       'Jupiter': 32.5,
       'Venus': 290.0,
       'Saturn': 135.0,
       'Rahu': 315.0,
       'Ketu': 135.0},
      225.0,
      {},
      {'charts': {'D2': {'Sun': 172.0,
                         'Moon': 226.0,
                         'Mars': 10.0,
                         'Mercury': 115.0,
                         'Jupiter': 213.0,
                         'Venus': 139.0,
                         'Saturn': 144.0,
                         'Rahu': 80.0,
                         'Ketu': 303.0},
                  'D3': {'Sun': 255.0,
                         'Moon': 270.0,
                         'Mars': 103.0,
                         'Mercury': 78.0,
                         'Jupiter': 357.0,
                         'Venus': 141.0,
                         'Saturn': 11.0,
                         'Rahu': 176.0,
                         'Ketu': 237.0},
                  'D7': {'Sun': 79.0,
                         'Moon': 322.0,
                         'Mars': 322.0,
                         'Mercury': 87.0,
                         'Jupiter': 175.0,
                         'Venus': 243.0,
                         'Saturn': 4.0,
                         'Rahu': 295.0,
                         'Ketu': 71.0},
                  'D9': {'Sun': 268.0,
                         'Moon': 306.0,
                         'Mars': 94.0,
                         'Mercury': 170.0,
                         'Jupiter': 142.0,
                         'Venus': 225.0,
                         'Saturn': 306.0,
                         'Rahu': 162.0,
                         'Ketu': 106.0},
                  'D10': {'Sun': 274.0,
                          'Moon': 192.0,
                          'Mars': 306.0,
                          'Mercury': 188.0,
                          'Jupiter': 18.0,
                          'Venus': 192.0,
                          'Saturn': 148.0,
                          'Rahu': 1.0,
                          'Ketu': 2.0},
                  'D12': {'Sun': 234.0,
                          'Moon': 332.0,
                          'Mars': 98.0,
                          'Mercury': 346.0,
                          'Jupiter': 97.0,
                          'Venus': 82.0,
                          'Saturn': 246.0,
                          'Rahu': 79.0,
                          'Ketu': 31.0},
                  'D16': {'Sun': 74.0,
                          'Moon': 353.0,
                          'Mars': 277.0,
                          'Mercury': 319.0,
                          'Jupiter': 132.0,
                          'Venus': 330.0,
                          'Saturn': 26.0,
                          'Rahu': 128.0,
                          'Ketu': 154.0},
                  'D30': {'Sun': 345.0,
                          'Moon': 86.0,
                          'Mars': 131.0,
                          'Mercury': 69.0,
                          'Jupiter': 302.0,
                          'Venus': 38.0,
                          'Saturn': 340.0,
                          'Rahu': 352.0,
                          'Ketu': 41.0},
                  'D60': {'Sun': 234.0,
                          'Moon': 1.0,
                          'Mars': 54.0,
                          'Mercury': 305.0,
                          'Jupiter': 148.0,
                          'Venus': 140.0,
                          'Saturn': 85.0,
                          'Rahu': 70.0,
                          'Ketu': 6.0}},
       'planetary_states': {'Sun': {'shadbala': 573.0},
                            'Moon': {'shadbala': 614.0},
                            'Mars': {'shadbala': 440.0},
                            'Mercury': {'shadbala': 420.0},
                            'Jupiter': {'shadbala': 692.0},
                            'Venus': {'shadbala': 422.0},
                            'Saturn': {'shadbala': 532.0}},
       'karakas': {'Atmakaraka': 'Venus'},
       'arudhas': {'AL': 145.0},
       'tithi': 29,
       'weekday': 6}),
     ('suka_housing_deprivation',
      {'Sun': 50.0,
       'Moon': 230.0,
       'Mars': 110.0,
       'Mercury': 340.0,
       'Jupiter': 45.0,
       'Venus': 165.0,
       'Saturn': 260.0,
       'Rahu': 75.0,
       'Ketu': 255.0},
      117.0,
      {},
      {}),
     ('surya_vyaya_daridra_garga',
      {'Sun': 315.0,
       'Moon': 32.5,
       'Mars': 320.0,
       'Mercury': 302.5,
       'Jupiter': 225.0,
       'Venus': 358.0,
       'Saturn': 182.5,
       'Rahu': 25.0,
       'Ketu': 205.0},
      333.0,
      {},
      {}),
     ('dharma_karma_saptarishi',
      {'Sun': 208.0,
       'Moon': 58.0,
       'Mars': 32.5,
       'Mercury': 290.0,
       'Jupiter': 280.0,
       'Venus': 80.0,
       'Saturn': 100.0,
       'Rahu': 5.0,
       'Ketu': 185.0},
      345.0,
      {'planetary_states': {'Sun': {'shadbala': 444.0, 'is_combust': False},
                            'Moon': {'shadbala': 640.0, 'is_combust': False},
                            'Mars': {'shadbala': 588.0, 'is_combust': False},
                            'Mercury': {'shadbala': 303.0, 'is_combust': False},
                            'Jupiter': {'shadbala': 318.0, 'is_combust': False},
                            'Venus': {'shadbala': 345.0, 'is_combust': False},
                            'Saturn': {'shadbala': 576.0, 'is_combust': False}}},
      {'charts': {'D2': {'Sun': 128.0,
                         'Moon': 241.0,
                         'Mars': 232.0,
                         'Mercury': 87.0,
                         'Jupiter': 269.0,
                         'Venus': 314.0,
                         'Saturn': 336.0,
                         'Rahu': 100.0,
                         'Ketu': 199.0},
                  'D3': {'Sun': 309.0,
                         'Moon': 331.0,
                         'Mars': 347.0,
                         'Mercury': 275.0,
                         'Jupiter': 121.0,
                         'Venus': 66.0,
                         'Saturn': 282.0,
                         'Rahu': 24.0,
                         'Ketu': 141.0},
                  'D7': {'Sun': 61.0,
                         'Moon': 28.0,
                         'Mars': 65.0,
                         'Mercury': 116.0,
                         'Jupiter': 136.0,
                         'Venus': 272.0,
                         'Saturn': 109.0,
                         'Rahu': 172.0,
                         'Ketu': 193.0},
                  'D9': {'Sun': 355.0,
                         'Moon': 0.0,
                         'Mars': 152.0,
                         'Mercury': 311.0,
                         'Jupiter': 260.0,
                         'Venus': 355.0,
                         'Saturn': 131.0,
                         'Rahu': 305.0,
                         'Ketu': 10.0},
                  'D10': {'Sun': 29.0,
                          'Moon': 19.0,
                          'Mars': 333.0,
                          'Mercury': 300.0,
                          'Jupiter': 254.0,
                          'Venus': 323.0,
                          'Saturn': 216.0,
                          'Rahu': 137.0,
                          'Ketu': 341.0},
                  'D12': {'Sun': 36.0,
                          'Moon': 179.0,
                          'Mars': 208.0,
                          'Mercury': 229.0,
                          'Jupiter': 337.0,
                          'Venus': 167.0,
                          'Saturn': 216.0,
                          'Rahu': 172.0,
                          'Ketu': 278.0},
                  'D16': {'Sun': 307.0,
                          'Moon': 325.0,
                          'Mars': 78.0,
                          'Mercury': 13.0,
                          'Jupiter': 295.0,
                          'Venus': 25.0,
                          'Saturn': 108.0,
                          'Rahu': 41.0,
                          'Ketu': 255.0},
                  'D30': {'Sun': 241.0,
                          'Moon': 91.0,
                          'Mars': 126.0,
                          'Mercury': 253.0,
                          'Jupiter': 1.0,
                          'Venus': 357.0,
                          'Saturn': 98.0,
                          'Rahu': 267.0,
                          'Ketu': 12.0},
                  'D60': {'Sun': 349.0,
                          'Moon': 329.0,
                          'Mars': 298.0,
                          'Mercury': 184.0,
                          'Jupiter': 128.0,
                          'Venus': 354.0,
                          'Saturn': 137.0,
                          'Rahu': 9.0,
                          'Ketu': 40.0}},
       'planetary_states': {'Sun': {'shadbala': 749.0},
                            'Moon': {'shadbala': 451.0},
                            'Mars': {'shadbala': 553.0},
                            'Mercury': {'shadbala': 502.0},
                            'Jupiter': {'shadbala': 406.0},
                            'Venus': {'shadbala': 478.0},
                            'Saturn': {'shadbala': 400.0}},
       'karakas': {'Atmakaraka': 'Sun'},
       'arudhas': {'AL': 204.0},
       'tithi': 17,
       'weekday': 4}),
     ('shakra_yoga',
      {'Sun': 5.0,
       'Moon': 200.0,
       'Mars': 260.0,
       'Mercury': 355.0,
       'Jupiter': 105.0,
       'Venus': 345.0,
       'Saturn': 290.0,
       'Rahu': 50.0,
       'Ketu': 230.0},
      75.0,
      {},
      {}),
     ('garga_raja_jup_ven12',
      {'Sun': 355.0,
       'Moon': 2.0,
       'Mars': 5.0,
       'Mercury': 358.0,
       'Jupiter': 15.0,
       'Venus': 350.0,
       'Saturn': 8.0,
       'Rahu': 100.0,
       'Ketu': 280.0},
      10.0,
      {},
      {}),
     ('garga_raja_libra',
      {'Sun': 170.0,
       'Moon': 70.0,
       'Mars': 280.0,
       'Mercury': 160.0,
       'Jupiter': 40.0,
       'Venus': 130.0,
       'Saturn': 200.0,
       'Rahu': 20.0,
       'Ketu': 200.0},
      190.0,
      {},
      {}),
     ('garga_raja_moon_sat2_jup_ari',
      {'Sun': 300.0,
       'Moon': 40.0,
       'Mars': 150.0,
       'Mercury': 310.0,
       'Jupiter': 20.0,
       'Venus': 285.0,
       'Saturn': 45.0,
       'Rahu': 280.0,
       'Ketu': 100.0},
      10.0,
      {},
      {}),
     ('sthira_rashi_raja',
      {'Sun': 0.5,
       'Moon': 165.0,
       'Mars': 280.0,
       'Mercury': 10.0,
       'Jupiter': 130.0,
       'Venus': 30.0,
       'Saturn': 160.0,
       'Rahu': 310.0,
       'Ketu': 130.0},
      15.0,
      {},
      {}),
     ('garga_mula_raja',
      {'Sun': 130.0,
       'Moon': 20.0,
       'Mars': 280.0,
       'Mercury': 140.0,
       'Jupiter': 250.0,
       'Venus': 160.0,
       'Saturn': 15.0,
       'Rahu': 60.0,
       'Ketu': 240.0},
      10.0,
      {},
      {}),
     ('muni_ayu',
      {'Sun': 130.0,
       'Moon': 50.0,
       'Mars': 10.0,
       'Mercury': 140.0,
       'Jupiter': 95.0,
       'Venus': 170.0,
       'Saturn': 200.0,
       'Rahu': 300.0,
       'Ketu': 120.0},
      95.0,
      {},
      {'charts': {'D2': {'Sun': 0.5,
                         'Moon': 0.5,
                         'Mars': 280.0,
                         'Mercury': 0.5,
                         'Jupiter': 255.0,
                         'Venus': 0.5,
                         'Saturn': 290.0,
                         'Rahu': 0.5,
                         'Ketu': 0.5},
                  'D3': {'Sun': 0.5,
                         'Moon': 0.5,
                         'Mars': 280.0,
                         'Mercury': 0.5,
                         'Jupiter': 255.0,
                         'Venus': 0.5,
                         'Saturn': 290.0,
                         'Rahu': 0.5,
                         'Ketu': 0.5},
                  'D7': {'Sun': 0.5,
                         'Moon': 0.5,
                         'Mars': 280.0,
                         'Mercury': 0.5,
                         'Jupiter': 255.0,
                         'Venus': 0.5,
                         'Saturn': 290.0,
                         'Rahu': 0.5,
                         'Ketu': 0.5},
                  'D9': {'Sun': 0.5,
                         'Moon': 0.5,
                         'Mars': 280.0,
                         'Mercury': 0.5,
                         'Jupiter': 255.0,
                         'Venus': 0.5,
                         'Saturn': 290.0,
                         'Rahu': 0.5,
                         'Ketu': 0.5},
                  'D10': {'Sun': 0.5,
                          'Moon': 0.5,
                          'Mars': 280.0,
                          'Mercury': 0.5,
                          'Jupiter': 45.0,
                          'Venus': 0.5,
                          'Saturn': 290.0,
                          'Rahu': 0.5,
                          'Ketu': 0.5},
                  'D12': {'Sun': 0.5,
                          'Moon': 0.5,
                          'Mars': 160.0,
                          'Mercury': 0.5,
                          'Jupiter': 45.0,
                          'Venus': 0.5,
                          'Saturn': 290.0,
                          'Rahu': 0.5,
                          'Ketu': 0.5},
                  'D16': {'Sun': 0.5,
                          'Moon': 0.5,
                          'Mars': 160.0,
                          'Mercury': 0.5,
                          'Jupiter': 45.0,
                          'Venus': 0.5,
                          'Saturn': 100.0,
                          'Rahu': 0.5,
                          'Ketu': 0.5},
                  'D30': {'Sun': 0.5,
                          'Moon': 0.5,
                          'Mars': 160.0,
                          'Mercury': 0.5,
                          'Jupiter': 45.0,
                          'Venus': 0.5,
                          'Saturn': 100.0,
                          'Rahu': 0.5,
                          'Ketu': 0.5},
                  'D60': {'Sun': 0.5,
                          'Moon': 0.5,
                          'Mars': 160.0,
                          'Mercury': 0.5,
                          'Jupiter': 45.0,
                          'Venus': 0.5,
                          'Saturn': 100.0,
                          'Rahu': 0.5,
                          'Ketu': 0.5}}})]

DB_PATH = os.path.join("astrology", "yogas", "yogas_merged_comprehensive.json")
with open(DB_PATH, encoding="utf-8") as fh:
    DB = json.load(fh)["yogas"]
ASSET = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..",
                     "assets", "astrology", "yogas_merged_comprehensive.json")
with open(ASSET, encoding="utf-8") as fh:
    assert json.load(fh)["yogas"] == DB, "asset differs from the catalog"
DB_INDEX = {d["name"]: i for i, d in enumerate(DB)}
assert len(DB_INDEX) == len(DB)
# allow_unsourced_rules variants for the verify_chart loop.
VC_ALLOW = [None, True, "Pushkala Yoga", ["vasumati yoga", " RUDDA YOGA "], "no such yoga"]
LIB_NAMES = [None, "", "  HARA YOGA  ", "Hari (Trimurti)", "unknown yoga", "vibhuka",
             "sthira-rashi raja yoga", "garga hora — statement 39", "dharma-karma yoga (kashyapa)"]


def vc_enc(results):
    out = []
    for r in results:
        r = contacts_sorted(copy.deepcopy(r))
        sa = r.get("strength_analysis")
        if r["name"].lower().startswith("shankha") and isinstance(sa, dict):
            sa.pop("pair", None)  # built from a Python set: hash order
        e = enc(r)
        e["map"] = [[a, {"desc": DB_INDEX[r["name"]]} if a == "description" else b]
                    for a, b in e["map"]]
        out.append(e)
    return out


def run_vc(pl, asc, kw, allow):
    w = ye.YogaVerifier()
    w.yogas = DB
    kw2 = copy.deepcopy(kw)
    if allow is not None:
        kw2["yoga_options"] = dict(kw2.get("yoga_options") or {}, allow_unsourced_rules=allow)
    try:
        res = vc_enc(w.verify_chart(pl, asc, **kw2))
    except Exception as e:  # noqa: BLE001
        res = {"error": type(e).__name__, "message": str(e)}
    return {"res": res, "ne": enc(w.not_evaluated)}


rows = []
for k in range(500 + len(CRAFTED) + len(TARGETED)):
    if k < 500:
        pl = chart(k)
        asc = lonv()
    elif k < 500 + len(CRAFTED):
        pl, asc = CRAFTED[k - 500]
    else:
        target, pl, asc, tkw, textra = TARGETED[k - 500 - len(CRAFTED)]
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
    if k >= 500 + len(CRAFTED):
        kw = copy.deepcopy(tkw)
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
    if k >= 500 + len(CRAFTED) and textra:
        extras.append(copy.deepcopy(textra))
    row["s8ctx"] = [{"map": [[a, enc(b)] for a, b in e.items()]} for e in extras]
    row["s8c"] = [[{n: err(lambda: getattr(w, "_check_" + n)(dict(copy.deepcopy(ctx), **e))) for n in S8}
                   for w in vs] for e in extras]
    row["s9"] = [{n: err(lambda: getattr(v, "_check_" + n)(dict(copy.deepcopy(ctx), **e))) for n in S9}
                 for e in S9_CTX + extras[2:]]
    row["s9x"] = [{lab: err(lambda: getattr(v, m)(*[dict(copy.deepcopy(ctx), **e) if x == "CTX" else x for x in a], **kw2))
                   for lab, m, a, kw2 in S9_CALLS} for e in S9_CTX + extras[2:]]
    row["tj"] = [{t: err(lambda: contacts_sorted(v._tajika_canonical(dict(copy.deepcopy(ctx), **e), t)))
                  for t in TAJIKA_KEYS} for e in [{}, extras[3]]]
    row["vc"] = [run_vc(pl, asc, kw, VC_ALLOW[j]) for j in ([0, 1] if k % 5 else [0, 1, 2, 3, 4])]
    row["lib"] = [err(lambda: contacts_sorted(v.check_library(n, copy.deepcopy(ctx)))) for n in LIB_NAMES]
    if k >= 500 + len(CRAFTED):
        got = [x.get(target) for x in row["s8"] + [y for c in row["s8c"] for y in c] + row["s9"]]
        assert any(x not in (False, None) and not (isinstance(x, dict) and "error" in x)
                   for x in got), target
    rows.append(row)

with gzip.open(OUT, "wt") as fh:
    json.dump({"s6": S6, "s5": S5, "adj": [list(a) for a in ADJ], "s2": S2, "maha": MAHA,
               "extra": [lab for lab, _, _ in EXTRA_CALLS], "planets": PLANETS + ["Pluto"],
               "s7": S7, "s7x": [lab for lab, _, _ in S7_CALLS], "s7c": S7_CTX_CHECKS,
               "s7ctx": [{"map": [[a, enc(b)] for a, b in e.items()]} for e in S7_CTX],
               "s8": S8, "s8opts": [enc(o) for o in S8_OPTS],
               "s9": S9, "s9x": [[lab, a, enc(kw2)] for lab, _, a, kw2 in S9_CALLS],
               "tj": TAJIKA_KEYS, "vcAllow": VC_ALLOW, "libNames": LIB_NAMES, "s9ctx": [{"map": [[a, enc(b)] for a, b in e.items()]} for e in S9_CTX], "rows": rows}, fh)
print(OUT, os.path.getsize(OUT))
