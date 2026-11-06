# Screen census — feat/frontend-ui @ 41de1b5 (pre-test11)

Generated 2026-11-06 Asia/Calcutta. Counts are exact from code + fixture tree + `screenshots_test10/` (54 PNGs).

## Definitions

- **App/shell screen**: bottom-nav destination, pushed route, day-sheet tab, or named modal with its own UI.
- **Report content route**: one JSON report file shown as an AreaScreen tab (or almanac/panchanga page).
- **Purpose-built**: entry in `designedReports` or `reportVisuals` (or a specialty screen widget).
- **Explored / screenshotted**: a PNG exists under `screenshots_test10/` that renders that UI.

## Exact totals

| Layer | Total | Purpose-built layout | Generic / sectionVisuals-only | Screenshotted (test10) | Not yet explored (no PNG) |
|---|---:|---:|---:|---:|---:|
| App / shell screens | 53 | 53 | 0 | 45 | 8 |
| Report content routes | 163 | 163 | 0 | 18 | 145 |
| **Combined units** | **216** | **216** | **0** | **63** | **153** |

Test10 PNG files on disk: **54** (some PNGs cover more than one census row when UI is embedded).

## App / shell — not yet explored (8)

| ID | Title | Notes |
|---|---|---|
| `nav.month` | Month calendar | Bottom nav index 1 — NEVER screenshotted |
| `month.almanac` | Almanac (from day sheet) | Pushed AlmanacScreen — NEVER screenshotted |
| `more.calendar_spans` | Calendar spans | NEVER screenshotted |
| `more.eclipses` | Eclipses (year) | NEVER screenshotted |
| `more.shraddha` | Shraddha (year) | NEVER screenshotted |
| `more.karmakala` | Classical Karmakala | NEVER screenshotted |
| `settings.location_picker` | Settings · OpenStreetMap picker | NEVER screenshotted |
| `match.person_picker` | Match · choose person sheet | Modal sheet — NEVER screenshotted |

## App / shell — full list

| ID | Title | Purpose-built | Screenshot | Covered |
|---|---|---|---|---|
| `nav.today` | Today | yes | app_today | yes |
| `nav.month` | Month calendar | yes | — | **NO** |
| `nav.muhurta` | Muhurta & Electional | yes | app_muhurta | yes |
| `nav.kundli` | Kundli hub | yes | kundli_hub | yes |
| `nav.match` | Matchmaking | yes | app_match | yes |
| `nav.more` | More menu | yes | app_more | yes |
| `today.twilight` | Today · Twilight phases | yes | app_today | yes |
| `today.solar` | Today · Solar transits | yes | app_today | yes |
| `month.day_sheet.day` | Day sheet · Day | yes | app_month_day_sheet | yes |
| `month.day_sheet.muhurt` | Day sheet · Muhurt | yes | app_muhurta_tab_muhurt | yes |
| `month.day_sheet.choghadiya` | Day sheet · Choghadiya | yes | app_muhurta_tab_choghadiya | yes |
| `month.day_sheet.hora` | Day sheet · Hora | yes | app_muhurta_tab_hora | yes |
| `month.day_sheet.lagna` | Day sheet · Lagna | yes | app_muhurta_tab_lagna | yes |
| `month.day_sheet.panchak` | Day sheet · Panchak | yes | app_muhurta_tab_panchak | yes |
| `month.almanac` | Almanac (from day sheet) | yes | — | **NO** |
| `more.calendar_spans` | Calendar spans | yes | — | **NO** |
| `more.eclipses` | Eclipses (year) | yes | — | **NO** |
| `more.festivals` | Festivals (year) | yes | app_festivals | yes |
| `more.shraddha` | Shraddha (year) | yes | — | **NO** |
| `more.vrats` | Vrats (year) | yes | app_vrats | yes |
| `more.karmakala` | Classical Karmakala | yes | — | **NO** |
| `more.settings` | Settings | yes | app_settings | yes |
| `settings.location_picker` | Settings · OpenStreetMap picker | yes | — | **NO** |
| `kundli.chart` | Chart (vargas) | yes | kundli_chart | yes |
| `kundli.strength` | Strength | yes | kundli_strength | yes |
| `kundli.dasha` | Dashas | yes | kundli_dasha | yes |
| `kundli.yogas` | Yogas | yes | kundli_yogas | yes |
| `kundli.doshas` | Doshas | yes | kundli_doshas | yes |
| `kundli.birth_form` | Birth form create/edit | yes | kundli_birth_form | yes |
| `kundli.explorer` | All data explorer | yes | kundli_explorer | yes |
| `kundli.match` | Match (kundli entry) | yes | kundli_match | yes |
| `match.person_picker` | Match · choose person sheet | yes | — | **NO** |
| `match.birth_form` | Match · enter person form | yes | app_birth_form | yes |
| `area.birth_summary` | Area · Birth summary | yes | kundli_natal_analysis | yes |
| `area.planets` | Area · Planets & Houses | yes | kundli_planets_houses | yes |
| `area.transits` | Area · Transits | yes | kundli_transits_area | yes |
| `area.rhythms` | Area · Rhythms | yes | kundli_bio_rhythm | yes |
| `area.jaimini` | Area · Jaimini | yes | kundli_jaimini | yes |
| `area.kp` | Area · KP | yes | kundli_kp | yes |
| `area.nadi` | Area · Nadi & Bhrigu | yes | kundli_nadi | yes |
| `area.tajika` | Area · Tajika | yes | kundli_tajika | yes |
| `area.lal_kitab` | Area · Lal Kitab | yes | kundli_lal_kitab | yes |
| `area.health` | Area · Health & Longevity | yes | kundli_health | yes |
| `area.relationship` | Area · Relationship | yes | kundli_marriage | yes |
| `area.remedies` | Area · Remedies | yes | kundli_remedies | yes |
| `area.chakras` | Area · Chakras | yes | kundli_chakras | yes |
| `extra.vastu` | Vastu visuals | yes | app_vastu | yes |
| `extra.arudha` | Arudha padas | yes | app_arudha | yes |
| `extra.transits_overlay` | Transit overlay | yes | app_transits | yes |
| `extra.divisional_d1` | Divisional D1 visuals | yes | app_divisional_d1 | yes |
| `extra.divisional_d9` | Divisional D9 | yes | kundli_divisional_d9 | yes |
| `extra.shadbala_report` | Shadbala report | yes | kundli_shadbala | yes |
| `extra.ashtakavarga` | Ashtakavarga report | yes | kundli_ashtakavarga | yes |

## Report content routes — not individually screenshotted (145)

Every report file already has a purpose-built `designedReports` / `reportVisuals` builder (0 sectionVisuals-only). The gap is **screenshot / visual QA coverage**, not missing builders.

<details><summary>145 routes</summary>

| Report | Builder |
|---|---|
| `Classical_Texts/Anka_Yantra_Report` | `ankaYantraVisuals` |
| `Classical_Texts/Hemadri_Remedial_Report` | `remedyVisuals` |
| `Classical_Texts/Kala_Nirnaya_Report` | `kalaNirnayaVisuals` |
| `Classical_Texts/Surya_Siddhanta_Ephemeris` | `suryaSiddhantaVisuals` |
| `Classical_Texts/Vastu_Ayadi_Shadvarga_Report` | `vastuShadvargaReportVisuals` |
| `Core_Horoscope/BPHS_Deep_Features` | `planetKeyedTableVisuals` |
| `Core_Horoscope/Bhava_Chalit_Chart` | `bhavaChalitVisuals` |
| `Core_Horoscope/Combustion_Details` | `planetKeyedTableVisuals` |
| `Core_Horoscope/Dispositors` | `dispositorVisuals` |
| `Core_Horoscope/Graha_Drishti_Aspects` | `aspectVisuals` |
| `Core_Horoscope/House_Lords` | `houseLordVisuals` |
| `Core_Horoscope/Nakshatra_Attributes` | `planetKeyedTableVisuals` |
| `Core_Horoscope/Planetary_Analysis` | `planetKeyedTableVisuals` |
| `Core_Horoscope/Planetary_States` | `planetaryStateVisuals` |
| `Core_Horoscope/Rashi_Drishti_Aspects` | `aspectVisuals` |
| `Core_Horoscope/Sign_Attributes` | `planetKeyedTableVisuals` |
| `Core_Horoscope/Special_Lagnas` | `specialLagnaVisuals` |
| `Core_Horoscope/Sphutas` | `planetKeyedTableVisuals` |
| `Core_Horoscope/Western_Aspects` | `westernAspectVisuals` |
| `Dashas/Ashtakavarga_Dasha` | `dashaTimelineVisuals` |
| `Dashas/BPHS_Amshayu_Ayur_Dasha` | `dashaTimelineVisuals` |
| `Dashas/BPHS_Chakra_Dasha` | `dashaTimelineVisuals` |
| `Dashas/BPHS_Karaka_Dasha` | `dashaTimelineVisuals` |
| `Dashas/BPHS_Kendra_Dasha` | `dashaTimelineVisuals` |
| `Dashas/BPHS_Naisargika_Dasha` | `dashaTimelineVisuals` |
| `Dashas/BPHS_Panchasvara_Dasha` | `dashaTimelineVisuals` |
| `Dashas/BPHS_Pindayu_Ayur_Dasha` | `dashaTimelineVisuals` |
| `Dashas/BPHS_Sandhya_Dasha` | `dashaTimelineVisuals` |
| `Dashas/BPHS_Saptashiti_Dasha` | `dashaTimelineVisuals` |
| `Dashas/BPHS_Shastihayani_Dasha` | `dashaTimelineVisuals` |
| `Dashas/BPHS_Shishu_Dasha` | `dashaTimelineVisuals` |
| `Dashas/BPHS_Sthira_Dasha` | `dashaTimelineVisuals` |
| `Dashas/BPHS_Tara_Dasha` | `dashaTimelineVisuals` |
| `Dashas/BPHS_Trikona_Dasha` | `dashaTimelineVisuals` |
| `Dashas/BPHS_Yogardha_Dasha` | `dashaTimelineVisuals` |
| `Dashas/Conditional_Dasha_Status` | `dashaTimelineVisuals` |
| `Dashas/Conditional_Dashas_Full` | `dashaTimelineVisuals` |
| `Dashas/Jaimini_Chara_Dasha` | `dashaTimelineVisuals` |
| `Dashas/Jaimini_Chara_Paryaya` | `dashaTimelineVisuals` |
| `Dashas/Jaimini_Drekkana_Dasha` | `dashaTimelineVisuals` |
| `Dashas/Jaimini_Drig_Dasha` | `dashaTimelineVisuals` |
| `Dashas/Jaimini_Mandooka_Dasha` | `dashaTimelineVisuals` |
| `Dashas/Jaimini_Moola_Dasha` | `dashaTimelineVisuals` |
| `Dashas/Jaimini_Narayana_Dasha` | `dashaTimelineVisuals` |
| `Dashas/Jaimini_Navamsha_Dasha` | `dashaTimelineVisuals` |
| `Dashas/Jaimini_Sthira_Dasha` | `dashaTimelineVisuals` |
| `Dashas/Jaimini_Surya_Dasha` | `dashaTimelineVisuals` |
| `Dashas/Jaimini_Trikona_Dasha` | `dashaTimelineVisuals` |
| `Dashas/Kaala_Chakra_Dasha` | `dashaTimelineVisuals` |
| `Dashas/Satyacharya_Dasha_Timeline` | `dashaTimelineVisuals` |
| `Dashas/Tajika_Mudda_Dasha` | `dashaTimelineVisuals` |
| `Dashas/Vimsottari_Dasha_Timeline` | `dashaTimelineVisuals` |
| `Dashas/Yogini_Dasha_Timeline` | `dashaTimelineVisuals` |
| `Divisional_Charts/D10` | `divisionalChartVisuals` |
| `Divisional_Charts/D108` | `divisionalChartVisuals` |
| `Divisional_Charts/D11` | `divisionalChartVisuals` |
| `Divisional_Charts/D12` | `divisionalChartVisuals` |
| `Divisional_Charts/D144` | `divisionalChartVisuals` |
| `Divisional_Charts/D150` | `divisionalChartVisuals` |
| `Divisional_Charts/D16` | `divisionalChartVisuals` |
| `Divisional_Charts/D2` | `divisionalChartVisuals` |
| `Divisional_Charts/D20` | `divisionalChartVisuals` |
| `Divisional_Charts/D24` | `divisionalChartVisuals` |
| `Divisional_Charts/D27` | `divisionalChartVisuals` |
| `Divisional_Charts/D3` | `divisionalChartVisuals` |
| `Divisional_Charts/D30` | `divisionalChartVisuals` |
| `Divisional_Charts/D300` | `divisionalChartVisuals` |
| `Divisional_Charts/D4` | `divisionalChartVisuals` |
| `Divisional_Charts/D40` | `divisionalChartVisuals` |
| `Divisional_Charts/D45` | `divisionalChartVisuals` |
| `Divisional_Charts/D5` | `divisionalChartVisuals` |
| `Divisional_Charts/D6` | `divisionalChartVisuals` |
| `Divisional_Charts/D60` | `divisionalChartVisuals` |
| `Divisional_Charts/D7` | `divisionalChartVisuals` |
| `Divisional_Charts/D72` | `divisionalChartVisuals` |
| `Divisional_Charts/D8` | `divisionalChartVisuals` |
| `Divisional_Charts/D81` | `divisionalChartVisuals` |
| `Divisional_Charts/Moon_Chart` | `divisionalChartVisuals` |
| `Divisional_Charts/Sun_Chart` | `divisionalChartVisuals` |
| `Dynamic_Anchors/Dual_Reference_Transits` | `dualReferenceVisuals` |
| `Dynamic_Anchors/Katapayadi_Numerology_Report` | `katapayadiVisuals` |
| `Dynamic_Anchors/Prasna_Gochara_Transits` | `prasnaGocharaVisuals` |
| `Dynamic_Anchors/Prasna_Mathematics` | `prasnaMathVisuals` |
| `Dynamic_Anchors/Sakuna_Omen_Report` | `sakunaVisuals` |
| `Dynamic_Anchors/Samhita_Mundane_Report` | `samhitaVisuals` |
| `Dynamic_Anchors/Samudrika_Physiognomy_Report` | `samudrikaVisuals` |
| `Dynamic_Anchors/Saptashalaka_Chakra` | `saptashalakaVisuals` |
| `Dynamic_Anchors/Transit_Vedha_Full_Report` | `vedhaVisuals` |
| `Esoteric_Mystic/Navagraha_Magic_Squares` | `magicSquareVisuals` |
| `Esoteric_Mystic/Sarvatobhadra_Chakra` | `sarvatobhadraVisuals` |
| `Esoteric_Mystic/Sudarshana_Chakra` | `sudarshanaVisuals` |
| `Esoteric_Mystic/TriPataki_Chakra` | `tripatakiVisuals` |
| `Jaimini/Arudha_Padas` | `arudhaVisuals` |
| `Jaimini/Chara_Karakas` | `charaKarakaVisuals` |
| `Jaimini/Jaimini_AL_Transits` | `jaiminiTransitVisuals` |
| `Jaimini/Jaimini_Advanced_Report` | `jaiminiAdvancedVisuals` |
| `Jaimini/Jaimini_Amsha_Lagna_Transits` | `jaiminiTransitVisuals` |
| `Jaimini/Jaimini_Argala` | `argalaVisuals` |
| `Jaimini/Jaimini_Arudha_Padas` | `arudhaVisuals` |
| `Jaimini/Jaimini_Karakamsha_Transits` | `jaiminiTransitVisuals` |
| `Jaimini/Jaimini_Shoola_Dasha` | `shoolaDashaVisuals` |
| `Jaimini/Jaimini_Sthira_Karakas` | `sthiraKarakaVisuals` |
| `Jaimini/Jaimini_Trinity_Transits` | `jaiminiTransitVisuals` |
| `Jaimini/Jaimini_Upapada_Transits` | `jaiminiTransitVisuals` |
| `Jaimini/Varga_Deities` | `vargaDeityVisuals` |
| `KP/KP_Cusps_Detailed` | `kpCuspsVisuals` |
| `KP/KP_Horary_Seed_241` | `kpHoraryVisuals` |
| `KP/KP_System` | `kpSystemVisuals` |
| `Lal_Kitab/Lal_Kitab_35Y_Dasha` | `lalKitabDashaVisuals` |
| `Lal_Kitab/Lal_Kitab_Debts` | `lalKitabDebtVisuals` |
| `Lal_Kitab/Lal_Kitab_Report` | `lalKitabReportVisuals` |
| `Medical_Gemology/Death_and_Longevity_Prediction` | `deathLongevityVisuals` |
| `Medical_Gemology/Gemology_Ratna_Report` | `gemologyVisuals` |
| `Medical_Gemology/Longevity_Report` | `longevityVisuals` |
| `Medical_Gemology/Medical_Astrology_Report` | `medicalVisuals` |
| `Medical_Gemology/Varahamihira_Longevity` | `longevityVisuals` |
| `Nadi/Bhrigu_Annual_Progression` | `bhriguProgressionVisuals` |
| `Nadi/Bhrigu_Nandi_Nadi` | `bhriguNandiVisuals` |
| `Nadi/Nadi_600_Amsha_Micro_Transits` | `microTransitVisuals` |
| `Nadi/Nadi_600_Amsha_Progression` | `nadiAmshaProgressionVisuals` |
| `Nadi/Nadi_Amsa_Projections` | `nadiAmsaProjectionVisuals` |
| `Nadi/Nadi_Connections` | `nadiConnectionVisuals` |
| `Nadi/Nadi_Directional_Transits` | `nadiTransitVisuals` |
| `Nadi/Nadi_Navamsa_Tulya_Rasi` | `nadiTransitVisuals` |
| `Nadi/Nadi_Report` | `nadiReportVisuals` |
| `Nadi/Nadi_Transit_Timing` | `nadiTimingVisuals` |
| `Panchanga_Muhurta/Vastu_Ayadi_Report` | `vastuAyadiReportVisuals` |
| `Satyacharya_Bhrigu/Bhrigu_Bindu` | `bhriguBinduVisuals` |
| `Satyacharya_Bhrigu/Bhrigu_Keys` | `bhriguKeysVisuals` |
| `Satyacharya_Bhrigu/Satyacharya_Report` | `satyacharyaVisuals` |
| `Shadbala_Avasthas/Avasthas_Classic` | `avasthaVisuals` |
| `Shadbala_Avasthas/Ishta_Kashta_Phala` | `ishtaKashtaVisuals` |
| `Shadbala_Avasthas/Planetary_Avasthas_Enhanced` | `avasthaVisuals` |
| `Shadbala_Avasthas/Vimshopaka_Bala` | `vimshopakaVisuals` |
| `Tajika_Varshphal/Tajika_Annual_Yogini_Dasha` | `tajikaYoginiVisuals` |
| `Tajika_Varshphal/Tajika_Aspect_Pairs` | `tajikaAspectVisuals` |
| `Tajika_Varshphal/Tajika_Elements` | `tajikaElementVisuals` |
| `Tajika_Varshphal/Tajika_Natal_Yogas` | `tajikaNatalYogaVisuals` |
| `Tajika_Varshphal/Tajika_Patyayini_Dasha` | `tajikaPatyayiniVisuals` |
| `Tajika_Varshphal/Tajika_Sahams` | `tajikaSahamVisuals` |
| `Tajika_Varshphal/Tajika_Yogas` | `tajikaYogaVisuals` |
| `Tajika_Varshphal/Year_Lord` | `yearLordVisuals` |
| `panchanga/eclipses_2026_2032` | `panchangaAlmanacVisuals` |
| `panchanga/festivals_2026` | `panchangaAlmanacVisuals` |
| `panchanga/month_2026_06` | `panchangaAlmanacVisuals` |

</details>

## Report content routes — already screenshotted (18)

| Report | Screenshot | Builder |
|---|---|---|
| `Ashtakavarga/Ashtakavarga` | `kundli_ashtakavarga` | `ashtakavargaVisuals` |
| `Core_Horoscope/Natal_Horoscope_Analysis` | `kundli_natal_analysis` | `natalAnalysisVisuals` |
| `Divisional_Charts/D1` | `app_divisional_d1` | `divisionalChartVisuals` |
| `Divisional_Charts/D9` | `kundli_divisional_d9` | `divisionalChartVisuals` |
| `Doshas/Dosha_Analysis` | `kundli_doshas` | `doshaAnalysisVisuals` |
| `Dynamic_Anchors/Biological_Rhythm_Report` | `kundli_bio_rhythm` | `bioRhythmVisuals` |
| `Dynamic_Anchors/Individual_Transit_Report` | `kundli_individual_transit` | `individualTransitVisuals` |
| `Dynamic_Anchors/Prashna_Horary_Report` | `kundli_prashna` | `prashnaVisuals` |
| `Dynamic_Anchors/Svara_Shastra_Report` | `kundli_svara` | `svaraVisuals` |
| `Panchanga_Muhurta/Kunda_Lagna_Rectification` | `kundli_kunda_lagna` | `kundaVisuals` |
| `Panchanga_Muhurta/Muhurta_Report` | `kundli_muhurta` | `muhurtaVisuals` |
| `Panchanga_Muhurta/Panchanga_Predictions` | `kundli_panchanga_predictions` | `panchangaPredictionVisuals` |
| `Panchanga_Muhurta/Sankranti_Phala_Report` | `kundli_sankranti` | `sankrantiVisuals` |
| `Relationship/Master_Marriage_Analysis` | `kundli_marriage` | `marriageVisuals` |
| `Shadbala_Avasthas/Shadbala_Report` | `kundli_shadbala` | `shadbalaVisuals` |
| `panchanga/festivals_only_2026` | `kundli_festivals` | `panchangaAlmanacVisuals` |
| `panchanga/today` | `kundli_panchanga_today` | `panchangaAlmanacVisuals` |
| `panchanga/vrats_2026` | `kundli_vrats` | `panchangaAlmanacVisuals` |

## Builder frequency (designedReports)

| Builder | Files |
|---|---:|
| `dashaTimelineVisuals` | 34 |
| `divisionalChartVisuals` | 28 |
| `planetKeyedTableVisuals` | 6 |
| `panchangaAlmanacVisuals` | 6 |
| `jaiminiTransitVisuals` | 5 |
| `aspectVisuals` | 2 |
| `arudhaVisuals` | 2 |
| `longevityVisuals` | 2 |
| `nadiTransitVisuals` | 2 |
| `avasthaVisuals` | 2 |
| `ashtakavargaVisuals` | 1 |
| `ankaYantraVisuals` | 1 |
| `remedyVisuals` | 1 |
| `kalaNirnayaVisuals` | 1 |
| `suryaSiddhantaVisuals` | 1 |
| `vastuShadvargaReportVisuals` | 1 |
| `bhavaChalitVisuals` | 1 |
| `dispositorVisuals` | 1 |
| `houseLordVisuals` | 1 |
| `natalAnalysisVisuals` | 1 |
| `planetaryStateVisuals` | 1 |
| `specialLagnaVisuals` | 1 |
| `westernAspectVisuals` | 1 |
| `doshaAnalysisVisuals` | 1 |
| `bioRhythmVisuals` | 1 |
| `dualReferenceVisuals` | 1 |
| `individualTransitVisuals` | 1 |
| `katapayadiVisuals` | 1 |
| `prashnaVisuals` | 1 |
| `prasnaGocharaVisuals` | 1 |
| `prasnaMathVisuals` | 1 |
| `sakunaVisuals` | 1 |
| `samhitaVisuals` | 1 |
| `samudrikaVisuals` | 1 |
| `saptashalakaVisuals` | 1 |
| `svaraVisuals` | 1 |
| `vedhaVisuals` | 1 |
| `magicSquareVisuals` | 1 |
| `sarvatobhadraVisuals` | 1 |
| `sudarshanaVisuals` | 1 |
| `tripatakiVisuals` | 1 |
| `charaKarakaVisuals` | 1 |
| `jaiminiAdvancedVisuals` | 1 |
| `argalaVisuals` | 1 |
| `shoolaDashaVisuals` | 1 |
| `sthiraKarakaVisuals` | 1 |
| `vargaDeityVisuals` | 1 |
| `kpCuspsVisuals` | 1 |
| `kpHoraryVisuals` | 1 |
| `kpSystemVisuals` | 1 |
| `lalKitabDashaVisuals` | 1 |
| `lalKitabDebtVisuals` | 1 |
| `lalKitabReportVisuals` | 1 |
| `deathLongevityVisuals` | 1 |
| `gemologyVisuals` | 1 |
| `medicalVisuals` | 1 |
| `bhriguProgressionVisuals` | 1 |
| `bhriguNandiVisuals` | 1 |
| `microTransitVisuals` | 1 |
| `nadiAmshaProgressionVisuals` | 1 |
| `nadiAmsaProjectionVisuals` | 1 |
| `nadiConnectionVisuals` | 1 |
| `nadiReportVisuals` | 1 |
| `nadiTimingVisuals` | 1 |
| `kundaVisuals` | 1 |
| `muhurtaVisuals` | 1 |
| `panchangaPredictionVisuals` | 1 |
| `sankrantiVisuals` | 1 |
| `vastuAyadiReportVisuals` | 1 |
| `marriageVisuals` | 1 |
| `bhriguBinduVisuals` | 1 |
| `bhriguKeysVisuals` | 1 |
| `satyacharyaVisuals` | 1 |
| `ishtaKashtaVisuals` | 1 |
| `shadbalaVisuals` | 1 |
| `vimshopakaVisuals` | 1 |
| `tajikaYoginiVisuals` | 1 |
| `tajikaAspectVisuals` | 1 |
| `tajikaElementVisuals` | 1 |
| `tajikaNatalYogaVisuals` | 1 |
| `tajikaPatyayiniVisuals` | 1 |
| `tajikaSahamVisuals` | 1 |
| `tajikaYogaVisuals` | 1 |
| `yearLordVisuals` | 1 |

## Stale docs note

`docs/FRONTEND_COVERAGE.md` still said 78 dedicated / 79 structured. Code now maps **all 163** fixture reports (157 astrology + 6 panchanga) through purpose-built builders. That doc is updated in the same change set as test11.
