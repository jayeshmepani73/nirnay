"""Calculations written inline in astrology's main.py, copied line for line
into functions so the goldens can exercise them. Each function names the
main.py lines it copies; nothing here changes the logic."""
import datetime

from astrology.constants import ZODIAC_SIGNS


def kp_new_system(jd, latitude, longitude, birth_dt, retro_list, ayanamsa):
    """main.py 548-666 (KP New ayanamsa planets, cusps and KP_System)."""
    from astrology.constants import JME_PLANET_IDS
    from astrology.core import normalize
    from astronomy import jme_compat as jme
    from astrology.horoscope.bhava_chalit import get_house_planet_mapping
    from astrology.kp import calculate_all_kp_significators, calculate_fortuna, kp_sub_and_sublord
    from astrology.kp.engine import calculate_kp_ruling_planets

    epoch_1900_jd = 2415125.0
    t_years = (jd - epoch_1900_jd) / 365.2422
    base_val = 22.0 + 22.0 / 60.0 + 30.0 / 3600.0
    rate_p = 50.2388475
    accel_a = 0.000111
    ayan_seconds = (t_years * rate_p) + ((t_years**2) * accel_a)
    kp_ayan_formula = base_val + (ayan_seconds / 3600.0)
    jme.set_sid_mode(jme.SIDM_USER, jd, kp_ayan_formula)

    planets_kp = {}
    flags = jme.FLG_JME | jme.FLG_SIDEREAL
    for p, pid in JME_PLANET_IDS.items():
        planets_kp[p] = normalize(jme.calc_ut(jd, pid, flags)[0][0])
    planets_kp["Ketu"] = normalize(planets_kp["Rahu"] + 180.0)

    kp_cusps_trop = jme.houses(jd, latitude, longitude, b"P")[0]
    kp_ayan = float(jme.get_ayanamsa_ut(jd, jme.SIDM_USER, true_of_date=False))
    kp_cusps = [normalize(c - kp_ayan) for c in kp_cusps_trop]
    kp_asc = kp_cusps[0]

    kp_sub_lords = {k: kp_sub_and_sublord(v) for k, v in planets_kp.items()}
    kp_sub_lords["Ascendant"] = kp_sub_and_sublord(kp_asc)
    kp_mapping = get_house_planet_mapping(planets_kp, (kp_cusps, []))
    kp_sigs_raw = calculate_all_kp_significators(planets_kp, kp_cusps, kp_mapping)
    level_map = {"A": "I", "B": "II", "C": "III", "D": "IV"}
    kp_house_significators = {}
    for h_num, levels in kp_sigs_raw.items():
        kp_house_significators[h_num] = {level_map[k]: v for k, v in levels.items()}

    from astrology.kp.aspects import calculate_house_aspects, calculate_planetary_aspects
    from astrology.kp.engine import get_planetary_significators

    kp_planetary_sigs = get_planetary_significators(kp_sigs_raw)
    kp_planetary_aspects = calculate_planetary_aspects(planets_kp)
    kp_house_aspects = calculate_house_aspects(kp_cusps, planets_kp)
    kp_ruling_planets = calculate_kp_ruling_planets(
        planets_kp, kp_asc, birth_dt, latitude, longitude, retrograde_planets=retro_list
    )
    kp_system = {
        "Ruling_Planets": kp_ruling_planets,
        "Ayanamsa": {
            "Name": "KP New (Balachandran 2003)",
            "Mode": "USER",
            "Degree": kp_ayan,
            "Formula": "22d22m30s + (T*50.2388475 + T^2*0.000111)/3600",
        },
        "Planetary_Details": kp_sub_lords,
        "House_Significators": kp_house_significators,
        "Planetary_Significators": kp_planetary_sigs,
        "Planetary_Aspects": kp_planetary_aspects,
        "House_Aspects": kp_house_aspects,
        "Fortuna": calculate_fortuna(kp_asc, planets_kp["Sun"], planets_kp["Moon"]),
    }
    kp_cusps_detailed = []
    for i, c_lon in enumerate(kp_cusps):
        info = kp_sub_and_sublord(c_lon)
        info["cusp_number"] = i + 1
        kp_cusps_detailed.append(info)

    from astrology.constants import SIDM_MAP

    _mode = SIDM_MAP.get(str(ayanamsa).upper())
    if _mode is None:
        raise ValueError(f"Unknown ayanamsa: {ayanamsa}")
    jme.set_sid_mode(_mode)
    return {
        "planets": planets_kp,
        "cusps": kp_cusps,
        "ascendant": kp_asc,
        "ayanamsa_formula": kp_ayan_formula,
        "ayanamsa": kp_ayan,
        "KP_System": kp_system,
        "KP_Cusps_Detailed": kp_cusps_detailed,
    }


def get_varsha_chart(dt, birth):
    """main.py 768-799 (`get_varsha_chart`, with BIRTH passed in)."""
    from astronomy import jme_compat as jme

    jd = jme.jd_from_datetime(dt)
    from astronomy.ephemeris import get_planets

    utc_dt = dt.astimezone(datetime.UTC)
    v_dict = {
        "year": utc_dt.year,
        "month": utc_dt.month,
        "day": utc_dt.day,
        "hour": utc_dt.hour,
        "minute": utc_dt.minute,
        "second": utc_dt.second,
        "microsecond": utc_dt.microsecond,
        "timezone": "UTC",
        "lat": birth["latitude"],
        "lon": birth["longitude"],
    }
    v_planets = get_planets(v_dict)
    res_asc = jme.houses(jd, birth["latitude"], birth["longitude"])[0]
    v_asc = (res_asc[0] - jme.get_ayanamsa_ut(jd, jme.SIDM_TRUE_CITRA)) % 360.0
    return {
        "date": dt,
        "latitude": birth["latitude"],
        "longitude": birth["longitude"],
        "timezone": birth["timezone"],
        "planets": v_planets,
        "ascendant": v_asc,
    }


def add_bhava_bala_ranks(bhava_bala):
    """main.py 868-879 (Bhava Bala relative ranks, in place)."""
    bb_list = []
    for h_num, data in bhava_bala["houses"].items():
        bb_list.append((h_num, data["bhava_bala_total"]))
    bb_list.sort(key=lambda x: x[1], reverse=True)
    ranks = {h: i + 1 for i, (h, val) in enumerate(bb_list)}
    for h_num, data in bhava_bala["houses"].items():
        data["relative_rank"] = ranks[h_num]
    return bhava_bala


def dispositor_chains(planets):
    """main.py 1201-1249 (Core_Horoscope/Dispositors)."""
    from astrology.utils import get_dispositor

    dispositor_chains = {}
    final_dispositors = set()
    std_planets = ["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Rahu", "Ketu"]
    for p in std_planets:
        if p in planets:
            chain = [p]
            visited = {p}
            curr = p
            for _ in range(12):
                disp = get_dispositor(curr, planets)
                if not disp:
                    break
                if disp == curr:
                    final_dispositors.add(disp)
                    break
                if disp in visited:
                    chain.append(disp)
                    final_dispositors.add(disp)
                    final_dispositors.add(curr)
                    break
                chain.append(disp)
                visited.add(disp)
                curr = disp
            dispositor_chains[p] = chain
    return {"chains": dispositor_chains, "final_dispositors": sorted(list(final_dispositors))}


def argala_report(planets):
    """main.py 1255-1268 (Argala for all signs)."""
    from astrology.jaimini import calculate_argala

    argala_report = {}
    h_map = {}
    for p, lon in planets.items():
        s = int(lon / 30)
        if s not in h_map:
            h_map[s] = []
        h_map[s].append(p)
    for i in range(12):
        sign_name = ZODIAC_SIGNS[i]
        argala_report[sign_name] = calculate_argala(h_map, i)
    return argala_report


def kp_horary_seed(c_moon_now):
    """main.py 1046."""
    return (int(c_moon_now * 1000000) % 249) + 1


def kp_horary_from_moon(c_moon_now, now_utc, lat, lon):
    """main.py 1046-1057 (seed and horary chart)."""
    from astrology.kp.engine import calculate_kp_horary_chart

    dynamic_kp_seed = kp_horary_seed(c_moon_now)
    return {
        "seed": dynamic_kp_seed,
        "chart": calculate_kp_horary_chart(dynamic_kp_seed, now_utc, lat, lon),
    }


STD_PLANETS = ["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Rahu", "Ketu"]


def planetary_analysis(planets, asc, planetary_states):
    """main.py 1630-1728 (Core_Horoscope/Planetary_Analysis)."""
    from astrology.horoscope.divisional import divisional
    from astrology.planetary_status import get_planet_status
    from astrology.utils import (
        check_apoklima, check_badhaka, check_dusthana, check_kendra, check_maraka,
        check_panapara, check_purushartha, check_trikona, check_trishadaya,
        check_upachaya, get_functional_nature, get_navamsa_sign,
    )

    asc_sign_idx = int(asc / 30)
    std_planets = STD_PLANETS
    d9_planets_for_varg = {}
    for p_name, p_lon in planets.items():
        d9s, d9d = divisional(p_lon, 9)
        d9_planets_for_varg[p_name] = (d9s * 30.0) + d9d
    planetary_analysis = {}
    for p in std_planets:
        if p not in planets:
            continue
        p_lon = planets[p]
        p_sign = int(p_lon / 30)
        p_house = ((p_sign - asc_sign_idx) % 12) + 1
        status = get_planet_status(
            p, p_lon, planetary_states=planetary_states,
            d1_planets=planets, d9_planets=d9_planets_for_varg,
        )
        func_nature = get_functional_nature(p, asc_sign_idx)
        nav_sign = get_navamsa_sign(p_lon)
        classifications = []
        if check_kendra(p_house):
            classifications.append("Kendra")
        if check_trikona(p_house):
            classifications.append("Trikona")
        if check_panapara(p_house):
            classifications.append("Panapara")
        if check_apoklima(p_house):
            classifications.append("Apoklima")
        if check_dusthana(p_house):
            classifications.append("Dusthana")
        if check_upachaya(p_house):
            classifications.append("Upachaya")
        if check_trishadaya(p_house):
            classifications.append("Trishadaya")
        if check_maraka(p_house):
            classifications.append("Maraka")
        if check_badhaka(p_house, asc_sign_idx):
            classifications.append("Badhaka")
        purushartha = check_purushartha(p_house)
        planetary_analysis[p] = {
            "sign": ZODIAC_SIGNS[p_sign],
            "house": p_house,
            "dignity": status["dignity"],
            "strength_dignity": status["strength_dignity"],
            "sign_relationship": status["sign_relationship"],
            "is_moolatrikona": status["is_moolatrikona"],
            "is_vargottama": status["is_vargottama"],
            "is_exalted": status["is_exalted"],
            "is_debilitated": status["is_debilitated"],
            "is_own_sign": status["is_own_sign"],
            "navamsa_sign": ZODIAC_SIGNS[nav_sign],
            "functional_nature": func_nature,
            "house_classifications": classifications,
            "purushartha": purushartha,
            "is_retrograde": status["is_retrograde"],
            "is_combust": status["is_combust"],
        }
    return planetary_analysis


def house_lords_table(planets, asc):
    """main.py 1733-1753 (Core_Horoscope/House_Lords)."""
    from astrology.utils import get_house_lord

    asc_sign_idx = int(asc / 30)
    house_lords_table = {}
    for h in range(1, 13):
        lord = get_house_lord(h, asc_sign_idx)
        h_sign_idx = (asc_sign_idx + h - 1) % 12
        lord_lon = planets.get(lord, 0)
        lord_sign = int(lord_lon / 30)
        lord_house = ((lord_sign - asc_sign_idx) % 12) + 1
        house_lords_table[f"House_{h}"] = {
            "house_number": h,
            "sign": ZODIAC_SIGNS[h_sign_idx],
            "lord": lord,
            "lord_placed_in_sign": ZODIAC_SIGNS[lord_sign],
            "lord_placed_in_house": lord_house,
        }
    return house_lords_table


def aspect_tables(planets, asc):
    """main.py 1758-1825 (Graha Drishti, Rashi Drishti and Western aspects)."""
    from astrology.horoscope.aspects import (
        calculate_western_aspects, get_aspects_to_house, get_aspects_to_planet,
        get_graha_drishti_houses, get_rashi_aspects, has_mutual_aspect,
    )

    asc_sign_idx = int(asc / 30)
    std_planets = STD_PLANETS
    graha_drishti = {}
    for p in std_planets:
        if p not in planets:
            continue
        p_lon = planets[p]
        p_sign = int(p_lon / 30)
        p_house = ((p_sign - asc_sign_idx) % 12) + 1
        aspect_houses = get_graha_drishti_houses(p)
        aspected_house_nums = [((p_house - 1 + ah - 1) % 12) + 1 for ah in aspect_houses]
        aspected_by = get_aspects_to_planet(p, planets)
        graha_drishti[p] = {
            "from_house": p_house,
            "aspects_houses": aspected_house_nums,
            "aspected_by": aspected_by,
        }
    mutual_aspects = []
    for i, p1 in enumerate(std_planets):
        for p2 in std_planets[i + 1:]:
            if p1 in planets and p2 in planets:
                if has_mutual_aspect(p1, p2, planets):
                    mutual_aspects.append(f"{p1} <-> {p2}")
    houses_aspected_by = {}
    for h in range(1, 13):
        asp_planets = get_aspects_to_house(h, asc_sign_idx, planets)
        houses_aspected_by[f"House_{h}"] = asp_planets
    rashi_drishti = {}
    for i in range(12):
        aspected_signs = get_rashi_aspects(i)
        rashi_drishti[ZODIAC_SIGNS[i]] = [ZODIAC_SIGNS[s] for s in aspected_signs]
    western_aspects = calculate_western_aspects(planets)
    return {
        "Graha_Drishti_Aspects": {
            "Planet_Aspects": graha_drishti,
            "Mutual_Aspects": mutual_aspects,
            "Houses_Aspected_By": houses_aspected_by,
        },
        "Rashi_Drishti_Aspects": rashi_drishti,
        "Western_Aspects": western_aspects,
    }


def nadi_connections(planets):
    """main.py 1888-1906 (Nadi/Nadi_Connections)."""
    from astrology.utils import check_nadi_opposition, check_nadi_trine_connection

    std_planets = STD_PLANETS
    nadi_trines = []
    nadi_oppositions = []
    for i, p1 in enumerate(std_planets):
        for p2 in std_planets[i + 1:]:
            if p1 in planets and p2 in planets:
                if check_nadi_trine_connection(p1, p2, planets):
                    nadi_trines.append(f"{p1} - {p2}")
                if check_nadi_opposition(p1, p2, planets):
                    nadi_oppositions.append(f"{p1} - {p2}")
    return {"Trine_Connections_1_5_9": nadi_trines, "Opposition_Pairs_1_7": nadi_oppositions}


def tajika_aspect_pairs(planets):
    """main.py 1912-1932 (Tajika_Varshphal/Tajika_Aspect_Pairs)."""
    from astrology.utils import check_eshapha, check_ithasala, get_tajika_aspect

    tajika_pairs = {}
    tajika_7 = ["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn"]
    for i, p1 in enumerate(tajika_7):
        for p2 in tajika_7[i + 1:]:
            if p1 in planets and p2 in planets:
                aspect_type = get_tajika_aspect(planets[p1], planets[p2])
                ith_result, ith_aspect = check_ithasala(p1, p2, planets)
                esh_result, esh_aspect = check_eshapha(p1, p2, planets)
                pair_key = f"{p1}-{p2}"
                tajika_pairs[pair_key] = {
                    "aspect_type": aspect_type,
                    "ithasala": ith_result,
                    "ithasala_aspect": ith_aspect,
                    "eshapha": esh_result,
                    "eshapha_aspect": esh_aspect,
                }
    return tajika_pairs


def nakshatra_attributes(planets, asc):
    """main.py 1938-1959 (Core_Horoscope/Nakshatra_Attributes)."""
    from astrology.constants import NAKSHATRA_ATTRS, NAKSHATRA_NAMES

    nakshatra_report = {}
    for p in STD_PLANETS + ["Ascendant"]:
        p_lon = planets.get(p, asc if p == "Ascendant" else None)
        if p_lon is None:
            continue
        nak_idx = int((p_lon * 60) // 800) % 27
        nak_pada = int(((p_lon * 60) % 800) // 200) + 1
        attrs = NAKSHATRA_ATTRS.get(nak_idx, {})
        nakshatra_report[p] = {
            "nakshatra": NAKSHATRA_NAMES[nak_idx],
            "pada": nak_pada,
            "gana": attrs.get("gana", "Unknown"),
            "yoni": attrs.get("yoni", "Unknown"),
            "nadi": attrs.get("nadi", "Unknown"),
            "symbol": attrs.get("symbol", "Unknown"),
        }
    return nakshatra_report


def sign_attributes(planets, asc):
    """main.py 1965-1998 (Core_Horoscope/Sign_Attributes)."""
    from astrology.constants import DUAL_SIGNS, FIXED_SIGNS, MOVABLE_SIGNS, SIGN_LORDS, TATVA_MAPPING

    sign_report = {}
    for p in STD_PLANETS + ["Ascendant"]:
        p_lon = planets.get(p, asc if p == "Ascendant" else None)
        if p_lon is None:
            continue
        s_idx = int(p_lon / 30)
        element = TATVA_MAPPING.get(s_idx, "Unknown")
        if s_idx in MOVABLE_SIGNS:
            modality = "Movable (Chara)"
        elif s_idx in FIXED_SIGNS:
            modality = "Fixed (Sthira)"
        elif s_idx in DUAL_SIGNS:
            modality = "Dual (Dwiswabhava)"
        else:
            modality = "Unknown"
        polarity = "Odd (Masculine)" if s_idx % 2 == 0 else "Even (Feminine)"
        lord = SIGN_LORDS.get(s_idx, "Unknown")
        sign_report[p] = {
            "sign": ZODIAC_SIGNS[s_idx],
            "element": element,
            "modality": modality,
            "polarity": polarity,
            "lord": lord,
        }
    return sign_report
