#!/usr/bin/env python3
"""Generate Muhurta_Panditji_Flow.md and the field-bucket JSON from the 224-field audit."""
from __future__ import annotations

import json
from collections import defaultdict
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]  # nirnay repo root
ARTIFACT = REPO / "assets/muhurta_unified/muhurta_activity_rules.json"
OUT_MD = REPO / "docs/internal/Muhurta_Panditji_Flow.md"
OUT_JSON = REPO / "docs/internal/Muhurta_Panditji_Field_Buckets.json"

# bucket, sub, question_id_or_None, note
SPEC: dict[str, tuple[str, str, str | None, str]] = {}


def add(bucket: str, sub: str, fields: list[str], note: str, question: str | None = None) -> None:
    for f in fields:
        if f in SPEC:
            raise SystemExit(f"duplicate classification: {f}")
        SPEC[f] = (bucket, sub, question, note)


# ---------- AUTO: sky / panchang / festivals / lagna ----------
add("AUTO", "sky", [
    "planet.jupiter_asta", "planet.jupiter_or_venus_asta", "planet.jupiter_or_venus_asta_bala_vrddha",
    "planet.jupiter_or_venus_bala_vrddha", "planet.jupiter_vakra_or_aticara", "planet.jupiter_vrddha",
    "planet.mars_asta", "planet.mars_venus_or_mercury_vakra_or_asta", "planet.mercury_asta",
    "planet.moon_or_venus_asta", "planet.vara_lord_in_lagna", "planet.venus_asta",
    "planet.venus_bala_vrddha", "planet.venus_bala_vrddha_or_asta", "planet.venus_rises_this_day",
    "venus.in_own_friend_or_exaltation_sign", "venus.relative_position", "venus.visible_side",
], "Planet states from nirnay (combustion orbs, speed, visibility, weekday-lord in lagna). Never asked.")

add("AUTO", "sky", [
    "masa.is_kshaya", "paksha_days", "sankranti.nadis_distance", "day.is_surya_sankranti",
    "day.tithi_kshaya", "tithi.is_kshaya", "tithi.touches_three_days",
    "day.touched_by_two_tithis", "day.touched_by_two_nakshatras", "day.is_galagraha",
    "day.pradosha", "period.holashtaka", "day.is_ashtaka", "day.is_shraddha_day", "day.is_vrata_day",
    "day.has_eclipse", "day.has_solar_eclipse", "events.eclipse", "events.eclipse_partial", "events.eclipse_total",
    "moon.high", "moon.risen_after_sunset", "sun.has_risen", "sun.shines_on_great_tree_tops", "sky.stars_fading",
    "season.start_of_rains", "season.herbs_appeared", "herbs.appeared", "earth.sated_with_rain",
    "lagna.joined_by_benefic", "lagna.occupied_by_benefic",
    "marriage.shraddha_or_amavasya_within_first_four_days", "event.festival_within_ten_days",
], "Panchang, festivals, eclipses, season, day/night and lagna, computed for the place and the chosen date.")

add("AUTO", "place", [
    "region.name", "region.ganga_godavari_band", "region.godavari_bhagirathi_band",
    "region.north_bhagirathi_or_south_godavari",
], "From the event coordinates (Ganga, Godavari, Bhagirathi, and the named regions). Never asked.")

add("AUTO", "activity", [
    "entry.type", "entry.house_is_new", "house.not_yet_occupied",
], "From the activity the user already picked (new house, old or repaired house, or return after travel).")

add("AUTO", "derived", [
    "birth.one_month_elapsed", "birth.one_year_elapsed", "birth.sutaka_ended",
    "departure.month_ordinal", "marriage.month_ordinal", "marriage.months_elapsed_ordinal",
    "marriage.within_first_year", "marriage.year_ordinal", "marriage.month_ordinal_is_odd",
    "marriage.year_ordinal_is_odd", "marriage.more_than_a_month_ago",
    "upanayana.is_overdue", "upanayana.one_year_elapsed", "upanayana.six_months_elapsed", "upanayana.done",
    "am", "amo", "ams", "child.day_of_month_ordinal", "child.fortnight_ordinal", "child.over_five_years",
    "girl.year_ordinal_from_birth", "groom.year_ordinal_from_birth",
    "subject.year_ordinal_from_birth", "subject.year_ordinal_from_conception",
    "janma.chandrashtama", "janma.is_birthday", "janma.star_count_from_birth_star",
    "janma.moon_gocara_weak", "janma.lagna_is_upacaya_from_birth", "couple.moon_sign_distance",
    "pratikula.months_since_death", "pratikula.years_since_death", "pratikula.ritus_since_death",
    "pmc", "pmo", "pms", "performer.is_dvija",
], "Filled automatically once a birth date, event date, pregnancy month, death date, or varna is known. Not a separate question.")

# ---------- GENUINE ----------
add("GENUINE", "asked", [
    "janma.nakshatra", "janma.moon_sign", "janma.tithi_number", "janma.masa", "events.birth",
], "Birth star, Moon sign and birth date, taken from a saved kundli when one exists.", "birth")

add("AUTO", "derived", ["subject.sex", "child.sex", "wearer.sex"],
    "Taken from the Whose-event? profile gender when one is given. Never asked.")

add("GENUINE", "asked", [
    "pm", "first", "pregnancy.is_first", "pregnancy.known", "pregnancy.quickened",
    "pregnancy.quickening_occurred", "pregnancy.evident", "pregnancy.delivered",
], "Month of pregnancy, and whether it is the first, on pumsavana, simanta and garbhadhana.", "pregnancy")

add("GENUINE", "asked", ["dir"],
    "Direction of the journey, or the destination city (the direction is derived from the city when possible). Travel only.", "direction")

add("GENUINE", "asked", ["events.departure", "events.return"],
    "When you left, and when you return, for a return journey or entering the house after travel.", "depart_return")

add("GENUINE", "asked", ["events.marriage"],
    "Date of the wedding, for bride entry and dviragamana.", "marriage_date")

add("GENUINE", "asked", ["pratikula.active", "pratikula.relation", "events.death"],
    "Optional: has there been a recent death in the family? If yes, roughly when (and who, if they wish).", "death")

# ---------- DEFAULT ----------
add("DEFAULT", "ceremony", ["marriage.form"],
    "Default: an ordinary (Brahma / Prajapatya / Arsha) marriage, not Asura, Gandharva, Rakshasa or Paishacha.")

add("DEFAULT", "rite", [
    "yajna.type", "sowing.kind", "tree.kind", "boat.action", "grain.action",
    "trade.side", "loan.side", "loan.of_gold", "rite",
], "Default follows the rite already chosen on the activity (buy vs sell, lend vs borrow) or “other / ordinary”.")

add("DEFAULT", "journey", [
    "travel.is_long_journey", "travel.over_one_gavyuti", "travel.same_day_return",
    "journey.led_by_husband",
], "Default: a real journey (not a same-day errand). For dviragamana, the bride travels with her husband.")

add("DEFAULT", "combined_rite", [
    "upakarma.is_first", "student.veda_study_finished", "pratishtha.is_reinstallation",
    "rite.with_simanta", "rite.with_upanayana",
], "Default matches why the user opened the activity (keshanta implies Veda study is finished; a new pratishtha is not a re-installation; rites are not combined unless chosen).")

add("DEFAULT", "tradition", [
    "performer.varna", "performer.veda", "performer.shakha", "performer.sutra",
], "the Veda / shakha / varna question is never asked. The common rule all the sutras agree on (the old Don't-know path) is used.")

add("DEFAULT", "ritual_knowledge", [
    "wife.in_rtukala", "wife.bathed_after_menses", "wife.is_menstruating",
    "wife.rtumati_flow_stopped", "events.menses",
    "travel.kind", "events.upanayana",
], "ritukala, kind of journey, and the upanayana date are ritual or technical facts. Not asked. Ritukala and the journey kind stay unset (ordinary departure; garbhadhana is doable in general in the fertile window). Later samskaras default to upanayana already done.")

# ---------- DROP ----------
add("DROP", "puberty", ["girl.pre_puberty", "girl.near_puberty", "girl.post_puberty"],
    "Safe default: post-puberty (true for almost every marriage today). Kept in the engine.")

add("DROP", "eldest", [
    "bride.is_eldest", "groom.is_eldest", "subject.is_first_born", "subject.is_eldest_child",
], "Safe default: false (do not apply first-born or eldest-only rules unless the kundli already says so).")

add("DROP", "preparation", [
    "marriage.preparations_made", "installation.preparations_made",
    "circumstance.cow_gift_performed", "circumstance.shanti_performed", "circumstance.vagdana_redone",
    "circumstance.death_in_either_family_after_vagdana", "circumstance.parent_or_brother_death_after_vagdana",
    "clean_time.impossible",
], "Safe default: false (do not grant preparation or shanti exemptions).")

add("DROP", "infant_state", [
    "birth.navel_cord_uncut", "birth.not_yet_suckled", "child.teeth_appeared",
], "Safe default: the cord is cut and the baby has been fed; teeth left false. Timing uses the birth date instead.")

add("DROP", "omens", [
    "omens.favourable", "omens.favourable_at_entry", "portents.present", "events.portent",
    "day.has_halo", "day.sun_not_seen", "day.spoiled_by_portent", "portent.fire_earthquake",
    "portent.meteor_earthquake_fire", "weather.windy", "direction.struck_by_mercury_thunderbolt_or_rain",
], "Observational omens and portents are not invented and not asked. Default: false / absent.")

add("DROP", "performer_state", [
    "performer.after_eating", "performer.after_oil_bath", "performer.ornamented",
    "performer.on_journey", "performer.is_king", "performer.in_royal_service", "performer.under_vow",
    "performer.has_son", "performer.wife_is_pregnant", "owner.wife_pregnant",
    "mother.is_menstruating", "mother.is_pregnant", "mother.pregnancy_month",
    "scope.actor", "return.is_royal_victory", "event.before_battle", "event.in_battle",
], "Safe default: an ordinary householder, not a king, not in battle, wife or mother not assumed pregnant.")

add("DROP", "household", [
    "household.in_asaucha", "household.marriage_in_same_year", "marriage.in_same_year",
    "day.is_parent_death_anniversary", "day.anadhyaya_after_nandi_shraddha",
], "Asaucha is covered by the optional death question when that question is shown; otherwise default false.")

add("DROP", "wish", [
    "wish.avoid_daughter", "wish.daughter", "wish.daughter_dear_to_husband", "wish.kamya",
    "wish.learning", "wish.son",
], "Safe default: false (not a special-wish form of the rite).")

add("DROP", "procedure", [
    "animal.kind", "animal.purpose", "building.kind", "building.type", "cloth.colour", "cloth.material",
    "clothes.first_washing", "deity.is_dakshinayana_exempt_goddess", "deity.is_female", "deity.name",
    "direction.faces_vatsa", "occasion", "occasion.is_wedding", "shaving.occasion", "well.location",
    "wearer.is_child", "events.previous_shave", "events.tonsure",
], "Ritual-procedure and object details that do not decide civil timing for a normal user. Default: other / unset / false.")

# Question catalogue (user-facing)
QUESTIONS = {
    "birth": {
        "title": "Whose event?",
        "ask": "Pick a saved nirnay profile, or enter the birth date, time and place.",
        "fill": "This is the person picker, not a technical question. Janma rashi and nakshatra, tara bala, chandra bala, ashtama chandra, birth month, tithi and star, ages, and any vivah compatibility the texts tie to timing are all derived from the chart. Sex is taken from the profile when present.",
        "without": "The activity is still answered from the almanac and the texts alone, plus one line: “Add birth details for a personal answer.”",
    },
    "sex": {
        "title": "Boy or girl",
        "ask": "(removed) Taken from the Whose-event? profile when given.",
        "fill": "Never asked as a standalone question.",
        "without": "Doable in general; some month-count rules differ for a boy and a girl.",
    },
    "tradition": {
        "title": "Your family follows",
        "ask": "(removed) The common rule all the sutras agree on is always used.",
        "fill": "Never asked. This is the old Don't-know path.",
        "without": "The common householder reading, which all the sutras agree on, is used.",
    },
    "pregnancy": {
        "title": "Month of pregnancy",
        "ask": "Which month of pregnancy is this, and is it the first?",
        "fill": "One stepper and one optional “first pregnancy” chip.",
        "without": "Doable in general in the months the texts allow; the exact months are listed under Why.",
    },
    "ritukala": {
        "title": "Fertile days",
        "ask": "(removed) A ritual-knowledge question; never asked.",
        "fill": "Never asked. Garbhadhana is timed from the almanac; the texts' ritukala condition is listed under Why.",
        "without": "Doable in general on a good tithi in the fertile window.",
    },
    "direction": {
        "title": "Direction of travel",
        "ask": "Which way are you going, or to which city? East, south, west or north, or a destination city.",
        "fill": "Four direction chips, or a city name from which the direction is derived when possible.",
        "without": "Doable in general; weekday and nakshatra rules that depend on direction are listed under Why.",
    },
    "travel_kind": {
        "title": "Kind of journey",
        "ask": "(removed) Treated as an ordinary departure.",
        "fill": "Never asked. Special exemptions (pilgrimage, famine, a wedding) are not applied unless already implied by the activity.",
        "without": "Ordinary departure.",
    },
    "depart_return": {
        "title": "When you left",
        "ask": "When did you leave, and when do you return?",
        "fill": "Date chips, shown when the journey is a return or the activity is entering the house after travel.",
        "without": "Doable in general; rules that count the months since departure are listed under Why.",
    },
    "marriage_date": {
        "title": "Date of the wedding",
        "ask": "When was the wedding?",
        "fill": "One date, for bride entry and dviragamana.",
        "without": "Doable in general; odd or even month and year rules from the wedding are listed under Why.",
    },
    "upanayana_date": {
        "title": "Date of the thread ceremony",
        "ask": "(removed) Later samskaras assume the thread ceremony is already done.",
        "fill": "Never asked.",
        "without": "Treated as already done when the activity is a later samskara.",
    },
    "death": {
        "title": "Any death in the close family in the last year?",
        "ask": "Yes / No / Not sure",
        "fill": "Plain chips. Default: Not sure. Asked on vivah. The texts (pratikula / asaucha) forbid a wedding during family mourning. On travel, mundan and a new-house entry it is not asked; the Why line states the mourning condition instead.",
        "without": "Not sure: doable in general; not during family mourning (pratikula), as the named texts require.",
    },
}

# Person slots for "Whose event?" — the kundli request, not a technical question.
# Child samskaras take the child (parents only if a later text actually needs
# their chart; none of the current caller fields do, so parents stay hidden).
_TWO = (
    {"id": "bride", "label": "The bride"},
    {"id": "groom", "label": "The groom"},
)
_CHILD = ({"id": "child", "label": "The child"},)
_MOTHER = ({"id": "mother", "label": "The mother"},)
_TWO_ACTS = {"vivah", "sagai_vagdana", "bride_entry", "dviragamana"}
_CHILD_ACTS = {
    "annaprashana", "chhathi_shashthi_puja", "cradling", "jatakarma",
    "karnavedha", "mundan_chudakarana", "namkarana", "nishkramana",
    "upaveshana",
}
_MOTHER_ACTS = {"garbhadhana", "pumsavana", "simantonnayana"}
_TRAVEL_ACTS = {"travel"}
_HOUSE_ACTS = {
    "griha_pravesh_new", "griha_pravesh_old", "griha_pravesh_after_travel",
    "vastu_shanti",
}


# The person slots are decided from the rules themselves (only activities with a
# rule that reads a birth chart or year of life ask whose event it is) and live in
# the shipped field-bucket file; this report mirrors that file.
_SHIPPED_PEOPLE = {
    r["id"]: r.get("people") or []
    for r in json.loads(
        (REPO / "assets/muhurta_unified/panditji_field_buckets.json").read_text()
    )["activities"]
}


def people_for(act_id: str, extras_and_birth: list[str]) -> list[dict]:
    if act_id in _TWO_ACTS:
        return [dict(x) for x in _TWO]
    if act_id in _CHILD_ACTS:
        return [dict(x) for x in _CHILD]
    if act_id in _MOTHER_ACTS:
        return [dict(x) for x in _MOTHER]
    if act_id in _TRAVEL_ACTS:
        return [{"id": "doer", "label": "Who is travelling"}]
    if act_id in _HOUSE_ACTS:
        return [{"id": "doer", "label": "Who is entering the house"}]
    if "birth" in extras_and_birth:
        return [{"id": "doer", "label": "Whose event is this"}]
    return []

# Human activity titles
TITLES = {
    "annaprashana": "Annaprashana",
    "bath_after_illness": "Bath after illness",
    "bhoomi_pujan_shilanyas": "Bhoomi pujan and shilanyas",
    "boat_building": "Boat building",
    "bride_entry": "Bride's entry into the husband's house",
    "business_shop_opening": "Opening a shop or business",
    "cattle_trade": "Cattle trade",
    "chhathi_shashthi_puja": "Chhathi (Shashthi) puja",
    "coin_minting": "Coin minting",
    "contracts": "Contracts",
    "cradling": "Cradling",
    "debt_repayment": "Repaying a debt",
    "diksha": "Diksha",
    "dviragamana": "Dviragamana",
    "garbhadhana": "Garbhadhana",
    "gold_jewellery_purchase": "Buying gold or jewellery",
    "grain_storage": "Storing grain",
    "griha_pravesh_after_travel": "Entering the house after travel",
    "griha_pravesh_new": "Griha pravesh (new house)",
    "griha_pravesh_old": "Entering an old or repaired house",
    "harvest": "Harvest",
    "idol_pratishtha": "Idol pratishtha",
    "jatakarma": "Jatakarma",
    "jewellery_manufacture": "Making jewellery",
    "jewellery_wearing": "Wearing jewellery",
    "karnavedha": "Karnavedha",
    "keshanta": "Keshanta",
    "legal_matters": "Legal matters",
    "loans": "Loans",
    "medicine_preparation": "Preparing medicine",
    "mundan_chudakarana": "Mundan (chudakarana)",
    "namkarana": "Namkarana",
    "new_clothes": "New clothes",
    "new_grain_eating": "Eating new grain",
    "new_job": "Starting a new job",
    "nishkramana": "Nishkramana",
    "ploughing": "Ploughing",
    "property_purchase": "Buying property",
    "pumsavana": "Pumsavana",
    "royal_coronation": "Royal coronation",
    "sagai_vagdana": "Sagai (vagdana)",
    "samavartana": "Samavartana",
    "shaving": "Shaving",
    "simantonnayana": "Simantonnayana",
    "sowing": "Sowing",
    "starting_medicine": "Starting medicine",
    "surgery_medical": "Surgery",
    "travel": "Travel",
    "tree_planting": "Planting a tree",
    "upakarma": "Upakarma",
    "upanayana": "Upanayana",
    "upaveshana": "Upaveshana",
    "vastu_shanti": "Vastu shanti",
    "vedarambha": "Vedarambha",
    "vehicle_purchase": "Buying a vehicle",
    "vidyarambha": "Vidyarambha",
    "vivah": "Vivah",
    "well_digging": "Digging a well",
    "yajna_havan": "Yajna or havan",
}

# Derived AUTO fields that still require a genuine question to be computable.
DERIVED_NEEDS = {
    "am": "birth", "amo": "birth", "ams": "birth",
    "birth.one_month_elapsed": "birth", "birth.one_year_elapsed": "birth",
    "birth.sutaka_ended": "birth",
    "child.day_of_month_ordinal": "birth", "child.fortnight_ordinal": "birth",
    "child.over_five_years": "birth",
    "couple.moon_sign_distance": "birth",
    "girl.year_ordinal_from_birth": "birth", "groom.year_ordinal_from_birth": "birth",
    "janma.chandrashtama": "birth", "janma.is_birthday": "birth",
    "janma.lagna_is_upacaya_from_birth": "birth", "janma.moon_gocara_weak": "birth",
    "janma.star_count_from_birth_star": "birth",
    "subject.year_ordinal_from_birth": "birth",
    "subject.year_ordinal_from_conception": "birth",
    "marriage.month_ordinal": "marriage_date", "marriage.months_elapsed_ordinal": "marriage_date",
    "marriage.within_first_year": "marriage_date", "marriage.year_ordinal": "marriage_date",
    "marriage.month_ordinal_is_odd": "marriage_date", "marriage.year_ordinal_is_odd": "marriage_date",
    "marriage.more_than_a_month_ago": "marriage_date",
    "departure.month_ordinal": "depart_return",
    # upanayana elapsed counts are defaulted, not asked.
    "pratikula.months_since_death": "death", "pratikula.years_since_death": "death",
    "pratikula.ritus_since_death": "death",
    "pmc": "pregnancy", "pmo": "pregnancy", "pms": "pregnancy",
    # performer.is_dvija comes from a profile varna only; never asked.
}

# Hard caps and policy exceptions (death only on vivah; do not ask a rite for its own date).
QUESTION_OVERRIDES = {
    "vivah": ["birth", "death"],
    "travel": ["direction", "birth"],
    "bride_entry": ["marriage_date", "birth"],
    "griha_pravesh_after_travel": ["depart_return", "birth"],
    "griha_pravesh_new": [],
    "griha_pravesh_old": [],
    "mundan_chudakarana": ["birth"],
    "shaving": ["birth"],
    "upanayana": ["birth"],
    "keshanta": ["birth"],
    "vidyarambha": ["birth"],
    "vedarambha": [],
    "garbhadhana": ["pregnancy", "birth"],
    "pumsavana": ["pregnancy"],
    "simantonnayana": ["pregnancy", "birth"],
    "new_clothes": [],
    "upakarma": [],
    "annaprashana": ["birth"],
    "namkarana": ["birth"],
}


def questions_for(act_id: str, act_fields: list[str]) -> list[str]:
    if act_id in QUESTION_OVERRIDES:
        return list(QUESTION_OVERRIDES[act_id])
    have: set[str] = set()
    for f in act_fields:
        b, sub, q, _n = SPEC[f]
        if b == "GENUINE" and q:
            have.add(q)
        elif f in DERIVED_NEEDS:
            have.add(DERIVED_NEEDS[f])
    # Policy: death is asked only on vivah; elsewhere it is a Why caution.
    have.discard("death")
    # never ask tradition, ritukala, travel kind, sex, or upanayana date.
    have.discard("tradition")
    have.discard("ritukala")
    have.discard("travel_kind")
    have.discard("sex")
    have.discard("upanayana_date")
    order = [
        "pregnancy", "direction", "birth", "depart_return", "marriage_date", "death",
    ]
    out = [q for q in order if q in have]
    if len(out) > 3:
        raise SystemExit(f"{act_id} would have {out} (more than 3) — add an override")
    return out


def main() -> None:
    data = json.loads(ARTIFACT.read_text())
    info = data["caller_field_info"]
    fields = sorted(info)
    if len(fields) != 224:
        raise SystemExit(f"expected 224 caller_field_info keys, got {len(fields)}")
    missing = [f for f in fields if f not in SPEC]
    extra = [f for f in SPEC if f not in fields]
    if missing or extra:
        raise SystemExit(f"bucket audit incomplete: missing={missing} extra={extra}")

    counts = defaultdict(int)
    sub_counts = defaultdict(int)
    for f, (b, sub, _q, _n) in SPEC.items():
        counts[b] += 1
        sub_counts[f"{b}/{sub}"] += 1

    # per activity
    rows = []
    q_remain = {}
    zero = 0
    for act_id in sorted(data["activity_fields"]):
        block = data["activity_fields"][act_id]
        core = list(block.get("core") or [])
        ext = list(block.get("extended") or [])
        allf = core + ext
        before = len(allf)
        genuine_f = [f for f in allf if SPEC[f][0] == "GENUINE"]
        qs = questions_for(act_id, allf)
        people = _SHIPPED_PEOPLE.get(act_id, [])
        extras = [q for q in qs if q != "birth"]
        q_remain[act_id] = extras
        if not extras:
            zero += 1
        buckets_here = defaultdict(int)
        for f in allf:
            buckets_here[SPEC[f][0]] += 1
        rows.append({
            "id": act_id,
            "title": TITLES.get(act_id, act_id),
            "before": before,
            "after": len(extras),
            "questions": extras,
            "people": people,
            "core": len(core),
            "extended": len(ext),
            "auto": buckets_here["AUTO"],
            "default": buckets_here["DEFAULT"],
            "genuine_fields": buckets_here["GENUINE"],
            "drop": buckets_here["DROP"],
        })

    afters = [r["after"] for r in rows]
    payload = {
        "version": "panditji-1.0",
        "artifact_version": data.get("version"),
        "field_count": 224,
        "activity_count": 59,
        "bucket_counts": dict(counts),
        "bucket_subcounts": dict(sub_counts),
        "question_catalog": QUESTIONS,
        "clarification": "Whose event? is a profile or birth date, time and place; personal facts are derived; no technical questions.",
        "fields": {
            f: {
                "bucket": SPEC[f][0],
                "sub": SPEC[f][1],
                "question": SPEC[f][2],
                "note": SPEC[f][3],
                "label": (info[f] or {}).get("label") or f,
                "group": (info[f] or {}).get("group"),
                "kind": (info[f] or {}).get("kind"),
            }
            for f in fields
        },
        "activities": rows,
        "activities_with_zero_questions": zero,
        "max_questions_on_an_activity": max(afters),
        "sum_questions_before": sum(r["before"] for r in rows),
        "sum_questions_after": sum(afters),
    }
    OUT_JSON.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n")
    OUT_MD.write_text(render_md(payload, data) + "\n")
    print("wrote", OUT_MD)
    print("wrote", OUT_JSON)
    print("BUCKETS", dict(counts))
    print("SUB", dict(sorted(sub_counts.items())))
    print("zero-question activities", zero, "/ 59")
    print("max questions", max(afters))
    print("before sum", payload["sum_questions_before"], "after sum", payload["sum_questions_after"])
    for r in rows:
        if r["after"]:
            print(f"  {r['id']}: {r['before']} -> {r['after']}  {r['questions']}")


def md_escape(s: str) -> str:
    return s.replace("|", "\\|")


def render_md(payload: dict, data: dict) -> str:
    c = payload["bucket_counts"]
    rows = payload["activities"]
    lines: list[str] = []
    a = lines.append

    a("# Muhurta Panditji Flow")
    a("")
    a("Internal design for how every activity is asked and answered. Written before the")
    a("UI work. Engine rules (supplement FINAL, RULES-1.0.0, exact arithmetic, Python/Dart")
    a("parity, contributing texts only in the text classifier) do not change.")
    a("")
    a("Date: 4 December 2026 (IST). Artifact: `muhurta_activity_rules.json`.")
    a("Companion table: `Muhurta_Panditji_Field_Buckets.json`.")
    a("")
    a("## What the user should get")
    a("")
    a("The user asks a panditji question: “Can I do vivah (or one vivah rite, or the")
    a("whole vivah) on this date? If not, what is the next good date and time?”")
    a("The same shape applies to all 59 activities.")
    a("")
    a("Nirnay works the almanac and the texts out itself. A real priest asks only for")
    a("the kundli of the people involved, or their birth date, time and place if there")
    a("is no kundli book, and then a few plain life facts. Everything personal is")
    a("derived from those charts. The same shape applies to all 59 activities.")
    a("With no person given, the activity is still answered from the almanac, plus one")
    a("line: “Add birth details for a personal answer.”")
    a("")
    a("## 1. Input audit")
    a("")
    a("Every one of the 224 caller fields in `caller_field_info` is in exactly one bucket.")
    a("")
    a("| Bucket | Fields | Meaning |")
    a("| --- | ---: | --- |")
    a(f"| AUTO | {c['AUTO']} | Computed from nirnay’s engine, the place, the chosen activity, or derived from a genuine answer or a saved kundli. Never asked. |")
    a(f"| DEFAULT | {c['DEFAULT']} | A standing default is applied (Arsha / sage-attributed texts first, then non-sage; ordinary form of the ceremony). Not asked. Variants stay in the engine and in a closed Advanced sheet. |")
    a(f"| GENUINE | {c['GENUINE']} | Fields that feed the few optional questions below. Asked only when they cannot be computed and they change the result, and only on the activities that need them. |")
    a(f"| DROP | {c['DROP']} | Niche or ritual-procedure facts that do not decide timing for a normal user. Kept in the engine at a safe default. Listed in the companion JSON. |")
    a(f"| **Total** | **{sum(c.values())}** | |")
    a("")
    a("AUTO broken down:")
    a("")
    a("| AUTO sub-bucket | Fields |")
    a("| --- | ---: |")
    sub = payload["bucket_subcounts"]
    for key, label in [
        ("AUTO/sky", "Planet states, panchang, festivals, eclipses, season, day/night, lagna"),
        ("AUTO/place", "Region rules from the event coordinates (including Ganga–Godavari Simhastha)"),
        ("AUTO/activity", "New / old / after-travel house entry, from the activity already chosen"),
        ("AUTO/derived", "Ages, tara bala, elapsed months, kshaya-derived counts, once a genuine fact or kundli is known"),
    ]:
        a(f"| {label} | {sub[key]} |")
    a(f"| **AUTO total** | **{c['AUTO']}** |")
    a("")
    a("### Standing rules for the buckets")
    a("")
    a("- Never ask for a planet state (combust or asta of Jupiter or Venus, retrograde,")
    a("  Venus direction or visible side, Jupiter in Leo, the Sun’s sign, sankranti).")
    a("  Nirnay already computes them, including classical combustion orbs (Jupiter 11°,")
    a("  Venus 10°).")
    a("- Never ask Vishnu’s sleep, kshaya paksha, adhika masa, eclipses, the day/night")
    a("  split, lagna or navamsha.")
    a("- Never ask “is this between the Ganga and the Godavari?” Location rules are")
    a("  derived from the event coordinates.")
    a("- Form of marriage, preparation, and “which text should I follow?” are not")
    a("  questions. The default is an ordinary dharmic marriage and the default variant")
    a("  policy below. Disagreement among texts still appears under Why, but the user")
    a("  gets one verdict, not “depends on the text”.")
    a("- Puberty, navel-cord, omen, “are you a king?”, wish-for-a-daughter, and similar")
    a("  procedure facts are dropped from the UI. Safe defaults stay in the engine.")
    a("- Never ask anything technical (planet states, rashi names as a quiz, varna,")
    a("  shakha, pada, ayanamsha, combustion). The only person input is “Whose event?”:")
    a("  pick a saved profile, or enter birth date, time and place.")
    a("- Every extra question must be a plain life fact an ordinary, non-technical,")
    a("  not highly literate person would know without help. Otherwise it is")
    a("  DEFAULT or AUTO, never asked.")
    a("- Never ask the Veda, shakha, varna, ritukala, or any other ritual-knowledge")
    a("  question. The common rule all the sutras agree on is always used.")
    a("- With no person given, still answer from the almanac, plus one line: “Add")
    a("  birth details for a personal answer.”")
    a("")
    a("### Whose event? (the person picker, not a technical question)")
    a("")
    a("Each activity that uses a personal chart starts with **Whose event?**: pick a")
    a("saved nirnay profile, or enter the birth date, time and place. From that chart")
    a("nirnay derives, and never asks:")
    a("")
    a("- janma rashi and nakshatra;")
    a("- tara bala, chandra bala and ashtama chandra;")
    a("- avoiding the birth month, birth tithi and birth star;")
    a("- ages and age in months, and year counts from birth or from the wedding")
    a("  where the dates allow;")
    a("- any compatibility checks that texts tie to vivah timing.")
    a("")
    a("Slots:")
    a("")
    a("- **Vivah, sagai, bride entry, dviragamana:** the bride and the groom.")
    a("- **Child samskaras** (jatakarma, namkarana, annaprashana, nishkramana, mundan,")
    a("  karnavedha, chhathi, cradling, upaveshana): the child. Parents would be")
    a("  asked only if a text needed their chart; none of the current caller fields")
    a("  do, so parent slots stay hidden.")
    a("- **Garbhadhana, pumsavana, simanta:** the mother.")
    a("- **Travel, griha pravesh, vastu, property and similar:** the doer.")
    a("")
    a("### Extra questions (the only ones the UI may ask besides Whose event?)")
    a("")
    a("a question stays only if an ordinary, non-technical, not highly literate")
    a("person would know the answer without help. The Veda / shakha / tradition")
    a("question is removed everywhere; the common rule all the sutras agree on (the")
    a("old Don't-know path) is always used. Ritukala, varna, kind of journey,")
    a("boy-or-girl as a standalone quiz, and the upanayana date are not asked.")
    a("")
    a("What may remain, besides Whose event?:")
    a("")
    a("- Any death in the close family in the last year? (vivah only; default Not sure)")
    a("- Month of pregnancy, or the expected due date (pumsavana, simanta, garbhadhana)")
    a("- The wedding date (bride entry, dviragamana)")
    a("- Travel direction, or the destination city (the direction is derived from")
    a("  the city when possible)")
    a("- For a return or entering the house after travel: when you left (a date")
    a("  anyone knows)")
    a("")
    a("Death is asked only on vivah; on travel, mundan and a new-house entry the")
    a("same condition is a Why caution when it is unknown.")
    a("")
    a("| Id | Question | How it is asked | If left blank |")
    a("| --- | --- | --- | --- |")
    for qid, q in QUESTIONS.items():
        a(f"| `{qid}` | {q['title']}: {md_escape(q['ask'])} | {md_escape(q['fill'])} | {md_escape(q['without'])} |")
    a("")
    a("### Questions that remain, per activity")
    a("")
    a("Counts below are **extra life-fact questions only**. “Whose event?” is the")
    a("person picker and is listed separately; it is not a technical question.")
    a("")
    a(f"Activities with zero extra questions: **{payload['activities_with_zero_questions']}** of 59.")
    a(f"Maximum extra questions on any activity: **{payload['max_questions_on_an_activity']}**.")
    a(f"Sum of field-switches in today’s Your-details UI: **{payload['sum_questions_before']}**.")
    a(f"Sum of extra questions after this design: **{payload['sum_questions_after']}**.")
    a("")
    a("| Activity | Questions today | Whose event? | Extra questions after | Remaining extras |")
    a("| --- | ---: | --- | ---: | --- |")
    for r in rows:
        people = ", ".join(p["label"] for p in r["people"]) if r["people"] else "—"
        remain = ", ".join(r["questions"]) if r["questions"] else "—"
        a(f"| {r['title']} (`{r['id']}`) | {r['before']} | {people} | {r['after']} | {remain} |")
    a("")
    a("Today’s “Your details” screen puts a switch or field on every caller input,")
    a("including every planet state and the Ganga–Godavari place. After this design")
    a(", vivah goes from 50 fields to two people plus one extra (a death in")
    a("the close family last year); travel from 29 to the traveller plus direction")
    a("(or destination city); a new-house griha pravesh from 9 to the doer and no")
    a("extras; entering an old house from 2 to the doer and no extras. No activity")
    a("is asked about Veda, ritukala, or any other ritual-knowledge fact.")
    a("")
    a("### Default and dropped values (safe defaults)")
    a("")
    a("These are applied silently and listed so a later Advanced sheet can expose them.")
    a("")
    a("- `marriage.form`: ordinary dharmic form (not Asura, Gandharva, Rakshasa, Paishacha).")
    a("- `girl.post_puberty`: true; `girl.pre_puberty` / `near_puberty`: false.")
    a("- First-born / eldest flags: false unless the kundli already says so.")
    a("- Preparation, shanti, cow-gift, betrothal-redone: false (no exemptions granted).")
    a("- Omens and portents: absent.")
    a("- Performer is an ordinary householder, not a king, not assumed to have a pregnant wife.")
    a("- Wishes (son, daughter, kamya): false.")
    a("- Travel is a real journey, not a same-day errand; dviragamana is led by the husband.")
    a("- Combined rites (`rite.with_simanta`, `rite.with_upanayana`): false.")
    a("- Object and procedure details (cloth colour, deity name, well location, animal): “other”.")
    a("- Trade side and loan side follow the rite the user already opened, or “other”.")
    a("")
    a("The full 224-row field table, with bucket, sub-bucket, question id, and note, is")
    a("`docs/internal/Muhurta_Panditji_Field_Buckets.json`. A compact copy is in the")
    a("appendix of this document.")
    a("")
    a("## 2. Answer screen")
    a("")
    a("One screen per activity, panditji style. No deep accordions. One to three cards")
    a("across the width. No ellipsis. No snake_case. Fast and cached.")
    a("")
    a("1. **Verdict** for the chosen date (or now): **Doable**, **Not doable**, or")
    a("   **Doable with a caution**. A caution is used when the text window is good but")
    a("   a popular almanac check fails, or when a genuine fact is missing and the")
    a("   result is only “doable in general”.")
    a("2. **If not doable** (and also when the user wants a better time): the **next 3")
    a("   good windows**, searched up to about 12 months ahead, ranked by grade, each")
    a("   with its date and exact start and end in IST.")
    a("3. **Why**: a short list of the conditions that are fine (ticks) and the ones")
    a("   that fail (crosses), in plain words, naming the dimension (tithi, nakshatra,")
    a("   yoga, karana, weekday, lagna, month or solar month, Jupiter or Venus set,")
    a("   panchak, bhadra, choghadiya, rahu kaal, …) and naming the texts.")
    a("4. **Vivah and other multi-rite activities**: one answer for the whole event,")
    a("   plus each sub-rite (for vivah: the groom setting out, and the marriage).")
    a("5. **Popular almanac checks**: a clearly labelled layer, on by default, with one")
    a("   switch to turn it off (see section 3).")
    a("6. **Whose event?** at the top, then 0–2 compact optional life-fact taps")
    a("   (never more than three extras). Changing one recomputes the verdict.")
    a("   With no person given, the almanac answer still appears, plus the line")
    a("   “Add birth details for a personal answer.”")
    a("7. **Advanced**, closed by default, is the only way to reach variant readings,")
    a("   dropped defaults, and “follow this text instead”.")
    a("")
    a("The old “Your details” panel of switches is removed from the main flow.")
    a("Nothing in the main flow asks for Ganga/Godavari, the form of marriage,")
    a("preparation, puberty, or a planet state.")
    a("")
    a("### Cache")
    a("")
    a("Cache key: activity, date, place, genuine answers, almanac switch, include-extended,")
    a("and the default (or Advanced) variant selection. A 12-month scan is memoized by")
    a("place + activity + genuine answers + switches, so moving the chosen date inside")
    a("an already-scanned year is cheap.")
    a("")
    a("## 3. Popular almanac checks")
    a("")
    a("The user wants choghadiya, rahu kaal, panchak and the other popular almanac")
    a("checks used. This overrides the earlier “texts only” display rule **for")
    a("this layer only**.")
    a("")
    a("The text-based classifier stays exactly as specified: exact arithmetic, parity,")
    a("contributing texts, note 52..note 63 and VC-01..C05. Gulika as a *text-classifier*")
    a("input remains out (note 59). Gulika as a *popular almanac* interval is in.")
    a("")
    a("Reuse nirnay’s existing panchang code. Do not write a second implementation.")
    a("")
    a("| Check | Existing API to reuse |")
    a("| --- | --- |")
    a("| Choghadiya | Dart `calculateChogadiya` / `MuhurtaEngine.calculateChoghadiyaTable`; Python panchang counterpart |")
    a("| Rahu kaal, Yamaganda, Gulika | Dart `calculateBadTimes` |")
    a("| Dur muhurta | `MuhurtaEngine` dur-muhurta indexes |")
    a("| Abhijit | `calculateAbhijitMuhurta` (eighth of the fifteen day muhurtas, note 61) |")
    a("| Panchak | `calculatePanchakaRahitaTable` / `calculatePanchakaDosha` |")
    a("| Bhadra | existing bhadra / vishti karana in the panchang |")
    a("| Varjyam | `ElectionalEvaluator` varjyam |")
    a("| Tara bala, Chandra bala | `calculateTarabala` / `calculateChandrabala`, once birth details are known |")
    a("")
    a("Layering:")
    a("")
    a("- The layer is labelled **Popular almanac checks**, **on by default**, with **one")
    a("  switch** to turn it off.")
    a("- A window must first be good under the text classifier.")
    a("- Within a text-good window, prefer the sub-windows that are also almanac-good")
    a("  (not in rahu kaal, yamaganda, gulika, dur muhurta or varjyam; not a forbidden")
    a("  panchak or bhadra span; prefer a good choghadiya, and Abhijit when it applies).")
    a("- Show both: the text window, and the almanac-good sub-window, with ticks and")
    a("  crosses for each popular check.")
    a("- Turning the layer off leaves the text verdict and the text windows unchanged.")
    a("")
    a("## 4. Default variant policy")
    a("")
    a("Today, with `variant_selection` empty, every reading is enumerated. Vivah then")
    a("has 10,240 combinations (extended on) and often a “depends on the text” verdict.")
    a("The panditji flow pins one default selection so the user gets one answer, and so")
    a("a 12-month scan is feasible.")
    a("")
    a("Policy: **Arsha / sage-attributed texts first, then non-sage.**")
    a("")
    a("Work rank, highest first:")
    a("")
    a("1. Vedic samhita, brahmana, and the Grhyasutras (Asvalayana, Apastamba,")
    a("   Baudhayana, Paraskara, Gobhila, Sankhayana, Hiranyakesi, and the other sutras).")
    a("2. Early smriti (Manu, Yajnavalkya, Vasishtha, Vishnu, and their kin).")
    a("3. Early jyotisha samhitas (for example Varahamihira, Narada).")
    a("4. Medieval muhurta nibandhas (Muhurta Chintamani, Nirnayasindhu, Dharmasindhu,")
    a("   Samskara Kaustubha, and their kin).")
    a("5. Later or regional extended-list works.")
    a("")
    a("For each of the 53 variant groups, score every option by the best (earliest) work")
    a("among its member clauses. Pick the unique best. If there is a tie, prefer a")
    a("non-implicit option; if still tied, the first option in the artifact. The")
    a("Advanced sheet can change any group. Disagreement is still listed under Why")
    a("(“also, Nirnayasindhu would forbid this”), but it does not split the verdict.")
    a("")
    a("This default `variant_selection` is part of the classifier configuration in both")
    a("Python and Dart, and is in the parity tests.")
    a("")
    a("## 5. Twelve-month search")
    a("")
    a("- Search forward up to 12 months from the chosen instant (or from now).")
    a("- Use the existing supplement window scanner with the default variant selection")
    a("  pinned, so vivah is one combination rather than 10,240.")
    a("- Overlay the almanac layer, prefer almanac-good sub-windows, rank by text grade")
    a("  then by almanac quality, and return the next three.")
    a("- Times are shown in IST (Asia/Calcutta) with exact start and end.")
    a("- Progress and cancellation stay as they are; the scan is cached as in section 2.")
    a("")
    a("## 6. Implementation plan")
    a("")
    a("Design first (this document), then engine, then UI, then test16. Commit and push")
    a("often. Do not publish a GitHub release.")
    a("")
    a("Engine, in both Python (`astro_muhurta`) and Dart (`nirnay_muhurta`), with parity:")
    a("")
    a("- `auto_facts` — fill every AUTO field from sky, place, activity, and known genuine facts.")
    a("- `default_ctx` — apply DEFAULT and DROP safe defaults.")
    a("- `default_variant_selection` — the Arsha-first policy in section 4.")
    a("- `almanac_layer` — wrappers around the existing choghadiya, bad-time, panchak,")
    a("  bhadra, varjyam and Abhijit APIs; no second implementation.")
    a("- `pandit_scan` — 12-month search, next three windows, Why ticks and crosses.")
    a("")
    a("UI, in nirnay:")
    a("")
    a("- Replace the main activity answer with the verdict card, the next three windows,")
    a("  Why, the almanac layer and switch, and 0–3 genuine questions.")
    a("- Take birth details from `KundliProfile` when one is saved.")
    a("- Advanced sheet, closed by default.")
    a("- Remove the old switch list from the main flow.")
    a("- Keep current visual rules: no deep accordions, 1–3 cards across, no ellipsis,")
    a("  no snake_case, fast and cached.")
    a("")
    a("Tests:")
    a("")
    a("- Every caller field is in exactly one bucket; counts match this document.")
    a("- The genuine-question list per activity matches the table above.")
    a("- The UI does not offer Ganga/Godavari, marriage form, puberty, preparation, or")
    a("  planet-state questions.")
    a("- Auto-facts and default variants are byte-identical in Python and Dart.")
    a("- With the default variant selection, vivah is not a “depends on the text” status")
    a("  solely because variants were left unpinned.")
    a("- Almanac checks call the existing functions (no second implementation).")
    a("- Existing supplement parity, evaluator agreement, and exact-arithmetic tests still pass.")
    a("- Format, lint and analyze on changed files only.")
    a("")
    a("## 7. test16")
    a("")
    a("Build `/workspace/release/nirnay-release-test16.apk` at 2.0.0+7 only after this")
    a("flow is implemented. Retake `/workspace/release/shots16/` so they show vivah,")
    a("griha pravesh and travel on the new flow. Fill the SHA-256 in")
    a("`/workspace/release/release-notes-test16.md`. Do not publish.")
    a("")
    a("## Appendix. Field buckets")
    a("")
    a("| Field | Bucket | Sub | Question | Label |")
    a("| --- | --- | --- | --- | --- |")
    for f, meta in payload["fields"].items():
        q = meta["question"] or "—"
        a(f"| `{f}` | {meta['bucket']} | {meta['sub']} | {q} | {md_escape(meta['label'])} |")
    a("")
    return "\n".join(lines)


if __name__ == "__main__":
    main()
