# Frontend coverage of the astrology report

Every file the report generator writes (same tree as the Python 733e3fd output, plus `Doshas/Dosha_Analysis`) and its top-level sections, against the screen that shows it. All sections are computed by the engines in-app; the screens read the values kept in memory from the run, with the written files as the cache.

- **Dedicated**: purpose-built cards, stat tiles, tables, charts or timelines.
- **Generic**: reachable from a hub area tab, drawn by the generic view (key/value tables, record tables, accordions, timelines when dates are present). Readable, no raw keys, but no purpose-built visual yet.
- Nothing is reachable only through the All data explorer: every folder has a hub area.

## Summary

| | Files | Notes |
|---|---|---|
| Dedicated (purpose-built builder) | 157 | Every astrology report file has `designedReports` or `reportVisuals` |
| Structured / generic-only | 0 | None remain on `sectionVisuals` fallback |
| Panchanga parity fixtures | 6 | Shown by panchang / almanac screens |
| Total fixture JSON under tree | 163 | |

**UI screen census (shell + reports):** see `/workspace/research/screen_census.md`.
App/shell screens: **53** (8 never screenshotted as of test10). Report routes: **163** purpose-built, **145** lacking individual PNGs in test10.

The matrix below still lists per-file sections; the Coverage column historically said "Structured" for auto section layouts. As of test11 those files are wired to named builders (see census). Treat any remaining "Structured" row as **Dedicated** unless `sectionVisuals` is the only builder (currently none).

## Matrix

| File | Coverage | Screen / widget | Sections |
|---|---|---|---|
| Ashtakavarga/Ashtakavarga | Dedicated | Strength → SAV/BAV charts | Sarvashtakavarga, Bhinnashtakavarga, Shodhya_Pindas, Prastharashtakavarga |
| Classical_Texts/Anka_Yantra_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Navagraha_Yantras |
| Classical_Texts/Hemadri_Remedial_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | planetary_remedies, tithi_vrata, source_text |
| Classical_Texts/Kala_Nirnaya_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Ekadashi_Smarta, Ekadashi_Vaishnava, Punya_Kaal_Makara |
| Classical_Texts/Surya_Siddhanta_Ephemeris | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Datetime_UTC, Julian_Day_UTC, Surya_Siddhanta_Ahargana, Vedanga_Jyotisha, Planets |
| Classical_Texts/Vastu_Ayadi_Shadvarga_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | input_dimensions, aaya, vyaya, yoni, rksha_nakshatra, vara, amsha, master_verdict |
| Core_Horoscope/BPHS_Deep_Features | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Sun, Moon, Mars, Mercury, Jupiter, Venus, Saturn, Rahu, Ketu, Lagna |
| Core_Horoscope/Bhava_Chalit_Chart | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | chart, system, ayanamsa, houses |
| Core_Horoscope/Combustion_Details | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Moon, Mars, Mercury, Jupiter, Venus, Saturn, Rahu, Ketu |
| Core_Horoscope/Dispositors | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | chains, final_dispositors |
| Core_Horoscope/Graha_Drishti_Aspects | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Planet_Aspects, Mutual_Aspects, Houses_Aspected_By |
| Core_Horoscope/House_Lords | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | House_1, House_2, House_3, House_4, House_5, House_6, House_7, House_8, House_9, House_10, House_11, House_12 |
| Core_Horoscope/Nakshatra_Attributes | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Sun, Moon, Mars, Mercury, Jupiter, Venus, Saturn, Rahu, Ketu, Ascendant |
| Core_Horoscope/Natal_Horoscope_Analysis | Dedicated | Birth summary → Natal analysis visuals | Basic_Details, Hindu_Calendar, Chart_Auxiliary, Dosha_Analysis, Panchanga, Avkahada_Chakra, Ghatak_Chakra, Favourable_Points, Birth_Details, Configuration |
| Core_Horoscope/Planetary_Analysis | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Sun, Moon, Mars, Mercury, Jupiter, Venus, Saturn, Rahu, Ketu |
| Core_Horoscope/Planetary_States | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Moon, Mars, Mercury, Jupiter, Venus, Saturn, Ketu, Rahu |
| Core_Horoscope/Rashi_Drishti_Aspects | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Aries, Taurus, Gemini, Cancer, Leo, Virgo, Libra, Scorpio, Sagittarius, Capricorn, Aquarius, Pisces |
| Core_Horoscope/Sign_Attributes | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Sun, Moon, Mars, Mercury, Jupiter, Venus, Saturn, Rahu, Ketu, Ascendant |
| Core_Horoscope/Special_Lagnas | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Hora Lagna, Ghatika Lagna, Vighati Lagna, Bhava Lagna, Pranapada Lagna, Sree Lagna, Indu Lagna, Varnada Lagna |
| Core_Horoscope/Sphutas | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Beeja Sphuta, Kshetra Sphuta, Tithi Sphuta, Yoga Sphuta, TriSphuta, ChatusSphuta, PanchaSphuta |
| Core_Horoscope/Western_Aspects | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | (whole list) |
| Dashas/Ashtakavarga_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/BPHS_Amshayu_Ayur_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/BPHS_Chakra_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/BPHS_Karaka_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/BPHS_Kendra_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/BPHS_Naisargika_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/BPHS_Panchasvara_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/BPHS_Pindayu_Ayur_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/BPHS_Sandhya_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/BPHS_Saptashiti_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/BPHS_Shastihayani_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/BPHS_Shishu_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/BPHS_Sthira_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/BPHS_Tara_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/BPHS_Trikona_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/BPHS_Yogardha_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/Conditional_Dasha_Status | Dedicated | Dashas → timeline strip + period tree | Shodashottari, Dwisaptati_Sama, Dwadashottari, Shat_Trimshat_Sama |
| Dashas/Conditional_Dashas_Full | Dedicated | Dashas → timeline strip + period tree | Ashtottari, Shodashottari, Dwisaptati_Sama, Dwadashottari, Shat_Trimshat_Sama, Panchottari, Shatabdika, Chaturashiti_Sama, Varnada |
| Dashas/Jaimini_Chara_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/Jaimini_Chara_Paryaya | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/Jaimini_Drekkana_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/Jaimini_Drig_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/Jaimini_Mandooka_Dasha | Dedicated | Dashas → timeline strip + period tree | is_applicable, planets_in_kendra_count, dashas |
| Dashas/Jaimini_Moola_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/Jaimini_Narayana_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/Jaimini_Navamsha_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/Jaimini_Sthira_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/Jaimini_Surya_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/Jaimini_Trikona_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/Kaala_Chakra_Dasha | Dedicated | Dashas → timeline strip + period tree | type, nakshatra_pada, deha_sign, jeeva_sign, dashas |
| Dashas/Satyacharya_Dasha_Timeline | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/Tajika_Mudda_Dasha | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/Vimsottari_Dasha_Timeline | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Dashas/Yogini_Dasha_Timeline | Dedicated | Dashas → timeline strip + period tree | (whole list) |
| Divisional_Charts/D1 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D10 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D108 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D11 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D12 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D144 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D150 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D16 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D2 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D20 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D24 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D27 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D3 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D30 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D300 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D4 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D40 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D45 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D5 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D6 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D60 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D7 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D72 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D8 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D81 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/D9 | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/Moon_Chart | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Divisional_Charts/Sun_Chart | Dedicated | Chart (web-style North/South chart) + Yogas | chart, system, ayanamsa, source, houses, yogas |
| Doshas/Dosha_Analysis | Dedicated | Doshas → status tiles + cards | Mangal_Dosha, Pitra_Dosha, Kaalsarp_Dosha |
| Dynamic_Anchors/Biological_Rhythm_Report | Dedicated | Rhythms & Prashna → dosha bars, ayurveda, panchapakshi, svara | Ayurvedic_Profile, Svara_Shastra, Panchapakshi_Biorhythms, Hindu_Calendar_Ritu |
| Dynamic_Anchors/Dual_Reference_Transits | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Sun, Moon, Mars, Mercury, Jupiter, Venus, Saturn, Rahu, Ketu |
| Dynamic_Anchors/Individual_Transit_Report | Dedicated | Rhythms & Prashna → tarabala/chandrabala tiles, Kota table, BNN accordions | Bhrigu_Nandi_Nadi_Transits, Kota_Chakra_Analysis, Tarabala, Chandrabala |
| Dynamic_Anchors/Katapayadi_Numerology_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | input, syllable_values, reversed_digits, final_number, rule, applies_to |
| Dynamic_Anchors/Prashna_Horary_Report | Dedicated | Rhythms & Prashna → verdict tile + score bar, factors, strength, houses | source, system_1_arudha_rashi, system_2_chhatra_rashi, system_3_directional_significator, system_4_mook_prashna, system_5_prashna_lagna_strength, system_6_prashna_verdict, reference_house_meanings |
| Dynamic_Anchors/Prasna_Gochara_Transits | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Sun, Moon, Mars, Mercury, Jupiter, Venus, Saturn, Rahu, Ketu |
| Dynamic_Anchors/Prasna_Mathematics | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Sample_Ashtamangala_108_Pile, Navamsa_Number_Mapping |
| Dynamic_Anchors/Sakuna_Omen_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | paradigm, omen_observed, direction, base_interpretation, final_interpretation, astrological_weather, details |
| Dynamic_Anchors/Samhita_Mundane_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | report_type, timestamp, ephemeris_context, astrological_meta, geopolitical_kurma_vibhaga, earthquake_prediction, rainfall_megha_garbha, commodity_teji_mandi, active_planetary_wars, eclipse_potential_analysis, jupiter_saturn_junction |
| Dynamic_Anchors/Samudrika_Physiognomy_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | paradigm, harmony_percentage, dimensional_analysis, qualitative_analysis, astrological_correlations, overall_verdict |
| Dynamic_Anchors/Saptashalaka_Chakra | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | natal_moon_nak, obstructions |
| Dynamic_Anchors/Svara_Shastra_Report | Dedicated | Rhythms & Prashna → svara tiles + accordions | source, timing, system_1_nadi_dominance, system_2_tattva_cycle, system_3_breath_length, system_4_directional_prediction, system_5_activity_compatibility, system_6_prashna_svara, overall_auspiciousness, reference_constants |
| Dynamic_Anchors/Transit_Vedha_Full_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Sun, Moon, Mars, Mercury, Jupiter, Venus, Saturn, Rahu, Ketu |
| Esoteric_Mystic/Navagraha_Magic_Squares | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Sun, Moon, Mars, Mercury, Jupiter, Venus, Saturn, Rahu, Ketu |
| Esoteric_Mystic/Sarvatobhadra_Chakra | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | nakshatra_placements, vedhas |
| Esoteric_Mystic/Sudarshana_Chakra | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Lagna_Wheel, Moon_Wheel, Sun_Wheel |
| Esoteric_Mystic/TriPataki_Chakra | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Points, Vedha_on_Lagna, Vedha_on_Moon |
| Jaimini/Arudha_Padas | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | AL, A2, A3, A4, A5, A6, A7, A8, A9, A10, A11, A12, UL |
| Jaimini/Chara_Karakas | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Atmakaraka, Amatyakaraka, Bhratrikaraka, Matrikaraka, Putrakaraka, Gnatikaraka, Darakaraka |
| Jaimini/Jaimini_AL_Transits | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Arudha_Lagna_Sign, Transits |
| Jaimini/Jaimini_Advanced_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Brahma, Rudra, Maheshwara, Longevity_3Pairs, Karakamsha_Info, Yogada |
| Jaimini/Jaimini_Amsha_Lagna_Transits | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Amsha_Lagna_Sign, Transits |
| Jaimini/Jaimini_Argala | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Aries, Taurus, Gemini, Cancer, Leo, Virgo, Libra, Scorpio, Sagittarius, Capricorn, Aquarius, Pisces |
| Jaimini/Jaimini_Arudha_Padas | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | AL, A2, A3, A4, A5, A6, A7, A8, A9, A10, A11, A12, UL |
| Jaimini/Jaimini_Karakamsha_Transits | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Karakamsha_Sign, Atmakaraka, Transits |
| Jaimini/Jaimini_Shoola_Dasha | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | (whole list) |
| Jaimini/Jaimini_Sthira_Karakas | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Father (Pitri), Mother (Matru), Younger_Sibling (Bhratri), Relatives (Gnati), Children (Putra), Spouse (Dara), Longevity (Ayush) |
| Jaimini/Jaimini_Trinity_Transits | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Brahma, Rudra, Maheshwara, Transits |
| Jaimini/Jaimini_Upapada_Transits | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Upapada_Lagna_Sign, Darakaraka, Transits |
| Jaimini/Varga_Deities | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Sun, Moon, Mars, Mercury, Jupiter, Venus, Saturn, Rahu, Ketu, Ascendant |
| KP/KP_Cusps_Detailed | Dedicated | KP → key cusp sub-lord tiles, cusp lord table | (whole list) |
| KP/KP_Horary_Seed_241 | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | seed, asc, ayanamsa, planets |
| KP/KP_System | Dedicated | KP → ayanamsa/fortuna tiles, ruling planets, star/sub lords, significator tables, aspect accordions | Ruling_Planets, Ayanamsa, Planetary_Details, House_Significators, Planetary_Significators, Planetary_Aspects, House_Aspects, Fortuna |
| Lal_Kitab/Lal_Kitab_35Y_Dasha | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | system, cycle_number, maha_dasha, duration, start_age, end_age, balance_remaining |
| Lal_Kitab/Lal_Kitab_Debts | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | (whole list) |
| Lal_Kitab/Lal_Kitab_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Chart_Houses, Blind_Horoscope, Dharmi_Teva, Artificial_Planets, Sleeping_Condition |
| Medical_Gemology/Death_and_Longevity_Prediction | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Part_1_Ayurdaya_Calculated_Longevity_Ages, Part_2_The_Timing_Engine_When_Dasha_Transits, Part_3_The_Mode_Engine_How, Part_4_The_Location_Engine_Where, Part_5_The_Karmic_Engine_Why, Part_6_The_Astringent_Modifiers_Vulnerabilities, Part_7_Protective_Factors, Part_8_Final_Synthesis |
| Medical_Gemology/Gemology_Ratna_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | ascendant_sign, 1_life_stone, 2_auspicious_benefic_stones, 3_neutral_conditional_stones, 4_destructive_malefic_stones, antagonistic_warnings, classical_rules_applied |
| Medical_Gemology/Longevity_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Pindayu, Amsayu, Nisargayu, BPHS_Selection, Shadbala_Virupas, Jaimini_Lung_Factors |
| Medical_Gemology/Medical_Astrology_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | constitutional_dosha, vitality_and_immunity, bphs_critical_health_points, kala_purusha_anatomy, sapta_dhatu_tissue_analysis, pathological_susceptibilities, dusthana_house_health_analysis, ayurvedic_advice |
| Medical_Gemology/Varahamihira_Longevity | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Pindayu_Years, Amsayu_Years, Nisargayu_Years, Strength_Source, Method_Selected, Selected_Years, Tied_Methods, Strengths_Virupas, Reason, Result |
| Nadi/Bhrigu_Annual_Progression | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Age_0, Age_1, Age_12, Age_24, Age_36, Age_48, Age_60, Age_72, Age_84, Age_96 |
| Nadi/Bhrigu_Nandi_Nadi | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Sun, Moon, Mars, Mercury, Jupiter, Venus, Saturn, Rahu, Ketu |
| Nadi/Nadi_600_Amsha_Micro_Transits | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Transits |
| Nadi/Nadi_600_Amsha_Progression | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Sun, Moon, Mars, Mercury, Jupiter, Venus, Saturn, Rahu, Ketu |
| Nadi/Nadi_Amsa_Projections | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Nadi_Amsa_D150_Chart_Projection, Ardha_Nadi_Amsa_D300_Chart_Projection |
| Nadi/Nadi_Connections | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Trine_Connections_1_5_9, Opposition_Pairs_1_7 |
| Nadi/Nadi_Directional_Transits | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Transits |
| Nadi/Nadi_Navamsa_Tulya_Rasi | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Transits |
| Nadi/Nadi_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Agastya_Nadi, Bhrigu_Nandi_Nadi, Saptarishi_Nadi, Dhruva_Nadi, Kaushika_Nadi, Planetary_Nadis, Standard_Nadi_Systems |
| Nadi/Nadi_Transit_Timing | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Saturn_Trine_Sun, Jupiter_Trine_Moon, Saturn_Trine_Jupiter |
| Panchanga_Muhurta/Kunda_Lagna_Rectification | Dedicated | Birth summary → Kunda tiles + zodiac bar | kunda_longitude, nakshatra, pada, lord, formula |
| Panchanga_Muhurta/Muhurta_Report | Dedicated | Muhurta now → tiles, periods table, Abhijit, mahadoshas, chandrabala chips | Hora, Chogadiya, Rahu_Kaal_Gulika_Yamaganda, Panchaka_Rahita, Mahadoshas, Tarabala, Chandrabala, Abhijit_Muhurta |
| Panchanga_Muhurta/Panchanga_Predictions | Dedicated | Birth summary → predictions card | predictions, is_vishti_karana |
| Panchanga_Muhurta/Sankranti_Phala_Report | Dedicated | Muhurta now → ingress tile, panchanga table, forecast accordions | year, ingress_moment, panchanga_at_ingress, sankranti_phala_comprehensive_forecast |
| Panchanga_Muhurta/Vastu_Ayadi_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Ayadi_Shadvarga, Vastu_Purusha_Mandala |
| Relationship/Master_Marriage_Analysis | Dedicated | Relationship → tiles, dasha window table, transit strip, spouse portrait, system accordions | Metadata, Primary_Systems, Dasha_Timeline_Analysis, Classical_Library, Biological_Spatial_Ethical, Spouse_Portrait, Future_Transit_Summary, Temporal_Confluence_Filter, Practical_Synthesis, Scholarly_Audit_Logs, Horary_Prasna_Systems |
| Satyacharya_Bhrigu/Bhrigu_Bindu | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | longitude, sign, house, longitude_dms |
| Satyacharya_Bhrigu/Bhrigu_Keys | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Permutation_Keys, Bhrigu_Chakra_Paddhati |
| Satyacharya_Bhrigu/Satyacharya_Report | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Birth_Star_Determination, Planetary_Rays, Satyacharya_Longevity_Gross |
| Shadbala_Avasthas/Avasthas_Classic | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Sun, Moon, Mars, Mercury, Jupiter, Venus, Saturn, Rahu, Ketu |
| Shadbala_Avasthas/Ishta_Kashta_Phala | Dedicated | Strength → ishta/kashta bars | Sun, Moon, Mars, Mercury, Jupiter, Venus, Saturn |
| Shadbala_Avasthas/Planetary_Avasthas_Enhanced | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Sun, Moon, Mars, Mercury, Jupiter, Venus, Saturn, Rahu, Ketu |
| Shadbala_Avasthas/Shadbala_Report | Dedicated | Strength → shadbala bars + radar | Breakdown, Totals, Analysis, Drig_Bala_Matrix, Shodashvarga, Shodashvarga_Bhav, Friendship_Compound, Friendship_Permanent, Friendship_Temporal, Bhava_Bala |
| Shadbala_Avasthas/Vimshopaka_Bala | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Shadvarga, Saptavarga, Dashavarga, Shodashavarga |
| Tajika_Varshphal/Tajika_Annual_Yogini_Dasha | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | (whole list) |
| Tajika_Varshphal/Tajika_Aspect_Pairs | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Sun-Moon, Sun-Mars, Sun-Mercury, Sun-Jupiter, Sun-Venus, Sun-Saturn, Moon-Mars, Moon-Mercury, Moon-Jupiter, Moon-Venus, Moon-Saturn, Mars-Mercury, Mars-Jupiter, Mars-Venus, Mars-Saturn, Mercury-Jupiter, Mercury-Venus, Mercury-Saturn, Jupiter-Venus, Jupiter-Saturn, Venus-Saturn |
| Tajika_Varshphal/Tajika_Elements | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Pancha_Vergiya_Bala, Harsha_Bala, Muntha_Natal_Age_0 |
| Tajika_Varshphal/Tajika_Natal_Yogas | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Pair, Yogas |
| Tajika_Varshphal/Tajika_Patyayini_Dasha | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | (whole list) |
| Tajika_Varshphal/Tajika_Sahams | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Punya, Vidya, Yashas, Mitra, Mahatmya, Asha, Samartha, Bhratri, Gaurava, Pitri, Matri, Putra, Jivana, Karma, Roga, Kali, Shastra, Bandhu, Mrityu, Paradesha, Artha, Vanik, Vivaha |
| Tajika_Varshphal/Tajika_Yogas | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | (whole list) |
| Tajika_Varshphal/Year_Lord | Structured | Area tab, generic view (tables/accordions/timeline auto-detected) | Year, Varsha_Pravesh, Muntha, Year_Lord_Data |

## Structured visuals

As of test11 there are **0** files left on the generic `sectionVisuals` fallback.
`section_visuals.dart` remains as a safety net for unknown shapes. Full destination
coverage (shell screens + every report route screenshot) is tracked in
`/workspace/research/screen_census.md`.
