# Frontend plan

## Architecture (reused)
- `lib/main.dart` `MainDashboard` keeps its Material 3 `NavigationBar`, `AppTheme`, `AppSettingsController`
  and `Navigator.push` routing. Today, Month and More stay unchanged.
- New 4th destination **Kundli** (between Month and More). It opens `KundliHubScreen`.
- Data source: `lib/astrology/report/` is a port of the astrology `main.py` integration run.
  It writes the same JSON output tree as Python (`Divisional_Charts/D9.json`, `Dashas/...`) to an app cache directory.
  Screens only read that real engine output. Nothing is invented or recomputed in the UI.
  Parity: for a fixed birth and `ASTRO_NOW_UTC`, the Dart tree is compared byte-for-byte against `python main.py`.
- State: one `KundliController` (ChangeNotifier) holds the birth profile and loaded report, and runs generation in an isolate.
- Birth profiles are stored with `shared_preferences`. Default profile = `config.py` BIRTH.

## Shared widgets (`lib/ui/astro/widgets/`)
`InfoCard`, `StatTile`/`StatGrid`, `SectionAccordion`, `KeyValueTable`, `DataTableCard`, `ChipWrap`, `BulletList`,
`BarChartView`, `LineChartView`, `RadarChartView`, `TimelineView` (dasha/period bars), `NorthIndianChart` and `SouthIndianChart` (CustomPainter),
and `JsonTreeView` (a generic accordion and table renderer, so every output field is reachable).
No chart package is in pubspec (only `flutter_map`), so all plots use CustomPainter.

## Information architecture: Kundli hub -> screens
| Screen (tabs) | Module(s) / output | Visualisations |
|---|---|---|
| Birth data & profiles | `core/config` BIRTH, settings | profile list (add, edit, delete, switch), form with map picker and sex, chips |
| Chart | `Divisional_Charts/D1..D300, Sun/Moon_Chart`, `Core_Horoscope/Bhava_Chalit_Chart` | North/South chart toggle, varga chips, planet table, yogas list |
| Planets & Houses | `Core_Horoscope/*` (Planetary_Analysis, States, Combustion, House_Lords, Dispositors, aspects, Special_Lagnas, Sphutas, Nakshatra/Sign attributes, BPHS_Deep_Features, Natal analysis) | tables, chips, aspect matrix, accordions |
| Strength | `Shadbala_Avasthas/*`, `Ashtakavarga/Ashtakavarga` | shadbala bar + radar, bhava bala bars, SAV bar, BAV grid heat-table, avastha chips |
| Dashas | `Dashas/*` (Vimsottari, Yogini, Chara, Kalachakra, conditional, BPHS, Jaimini, Ashtakavarga, Satyacharya, Mudda) | timeline bars, current-period stat, nested accordions |
| Yogas | engine output in chart files + `assets/astrology/yogas_merged_comprehensive.json` catalog | read-only searchable list, chips per varga, rule text |
| Doshas | `doshas/engine` via natal analysis output | status cards, bullet lists |
| Jaimini | `Jaimini/*` | karaka table, arudha chart, argala, shoola dasha timeline, transits |
| KP | `KP/*` | cusp table, significators, ruling planets chips, horary |
| Nadi & Bhrigu | `Nadi/*`, `Satyacharya_Bhrigu/*` | tables, progression line chart, accordions |
| Tajika / Varshaphal | `Tajika_Varshphal/*` | year lord stats, saham table, patyayini timeline |
| Lal Kitab | `Lal_Kitab/*` | house grid, debts list, 35-year timeline |
| Relationship (Match tab for two people) | `Relationship/Master_Marriage_Analysis`, `matchmaking/engine` | score gauge bars, koota table |
| Transits, Rhythms | natal `Dynamic_Anchors/*` (see the area table below) | time stepper, cards, tables, chips |
| Health, Longevity & Gemology | `Medical_Gemology/*` (ayurveda, gemology, longevity, death prediction) | stat tiles, bar charts, lists |
| Muhurta tab (electional) | moment-only and fixed-input sections (see below) | time stepper, tabs, tables, cards |
| Chakras | `Esoteric_Mystic/*` (sudarshana, sarvatobhadra, tripataki, magic squares) | grid painters, tables |
| Panchang/calendar, eclipse | existing Today/Month/More screens (`lib/src`) | unchanged |
| Settings | existing settings screen + Kundli chart style (North/South) | unchanged + one toggle |

Every output file is listed in a "All data" explorer (JsonTreeView), so no field is hidden even before it gets a dedicated visual.

## Build order
1. Shared widgets with widget and golden tests.
2. Report generator (main.py port), in parts, with parity against Python.
3. Hub, birth input, Chart, Strength, Dashas.
4. The remaining areas, one at a time.
5. Analyze, test, Linux desktop build, screenshots.

## Panchanga-dependent reports and coverage (2026-10-31)
- Hub areas added: **Birth summary** (Natal horoscope analysis, panchanga predictions, Kunda lagna), **Muhurta now** (muhurta report, Sankranti phala), **Rhythms & Prashna** (biological rhythm, svara, individual transit, prashna). Master marriage analysis has dedicated visuals in the Relationship area.
- Dedicated builders live in `lib/ui/astro/widgets/report_visuals.dart` and apply wherever the file opens (hub areas and the All data explorer).
- Generation keeps every section in memory from the engine run (`liveSections`); the written files are the cache for later launches.
- Coverage matrix: `docs/FRONTEND_COVERAGE.md` (78 of 157 files / 318 of 793 sections dedicated after the KP piece; the rest render through the generic view in their area tabs). Next pieces: KP, Jaimini, Nadi, Tajika, Lal Kitab, medical/gemology, classical texts, esoteric chakras.

- Structured visuals (section_visuals.dart) now cover the 79 files without a hand-built screen; 158 widget tests pass at 390/1100 px. Generic-only count is 0.

## Navigation by area: natal, electional, matchmaking (2026-10-31)
Bottom bar: **Today · Month · Muhurta · Kundli · Match · More**.

Rule: an area is **natal** when its output depends on the birth details (time-based natal areas also take a snapshot moment). It is **electional** when it depends only on a moment and a place, or on fixed classical inputs. **Matchmaking** needs two people and belongs to neither.

| Area | Tab | Report files | Inputs | Loading |
|---|---|---|---|---|
| Birth summary | Kundli | `Core_Horoscope/Natal_Horoscope_Analysis`, `Panchanga_Muhurta/Panchanga_Predictions`, `Panchanga_Muhurta/Kunda_Lagna_Rectification` | birth | prefetched when the hub shows |
| Chart, Planets & Houses, Strength, Dashas, Yogas, Doshas, Jaimini, KP, Nadi & Bhrigu, Tajika, Lal Kitab, Health, Relationship, Chakras | Kundli | their folders | birth | decoded on open (isolate), memoized per profile |
| Transits (time-based) | Kundli | `Dynamic_Anchors/Individual_Transit_Report`, `Dual_Reference_Transits`, `Transit_Vedha_Full_Report`, `Prasna_Gochara_Transits`, `Saptashalaka_Chakra` | birth + snapshot | time stepper, recomputed in an isolate, memoized per profile and snapshot (last 6) |
| Rhythms (time-based) | Kundli | `Dynamic_Anchors/Biological_Rhythm_Report` | birth + snapshot | as Transits |
| Remedies | Kundli | `Classical_Texts/Hemadri_Remedial_Report` | birth | on open |
| All data | Kundli | every file | birth | on open |
| Muhurta (Hora, Chogadiya, Rahu kaal, Panchaka, Mahadoshas, Abhijit) | Muhurta | `Panchanga_Muhurta/Muhurta_Report` without Tarabala/Chandrabala (those are natal and stay in Individual transit) | moment + place | `electionalSections`, isolate, memoized per place and minute (24) |
| Prashna, Svara, Sankranti, Mundane samhita, Surya Siddhanta, Sakuna | Muhurta | `Dynamic_Anchors/Prashna_Horary_Report`, `Svara_Shastra_Report`, `Panchanga_Muhurta/Sankranti_Phala_Report`, `Dynamic_Anchors/Samhita_Mundane_Report`, `Classical_Texts/Surya_Siddhanta_Ephemeris`, `Dynamic_Anchors/Sakuna_Omen_Report` | moment + place | as Muhurta |
| Vastu, Vastu Shadvarga, Katapayadi, Prasna numbers, Samudrika, Kala Nirnaya, Yantras | Muhurta | `Panchanga_Muhurta/Vastu_Ayadi_Report`, `Classical_Texts/Vastu_Ayadi_Shadvarga_Report`, `Dynamic_Anchors/Katapayadi_Numerology_Report`, `Prasna_Mathematics`, `Samudrika_Physiognomy_Report`, `Classical_Texts/Kala_Nirnaya_Report`, `Anka_Yantra_Report` | fixed classical inputs | `referenceSections`, computed once per session |
| Matchmaking (Ashtakoota, Dashakoota, Kuja, Prasna Marga, with and without cancellations) | Match | `matchmaking/engine` | two saved profiles or details entered for the match | isolate, memoized per pair |
| Marriage analysis (one person) | Kundli > Relationship | `Relationship/Master_Marriage_Analysis` | birth (+ sex) | on open |

The electional and reference sections equal the full report's values (test `electional_sections_test.dart`); the report still writes every file, so the parity test is unchanged.

Sex (Male/Female/Other) is stored per profile. Male or Female goes to the engines that read it: Jaimini Brahma (and Sthira dasha), Trinity transit, marriage analysis. Other leaves the engines' default (Male), as the Python report does when no sex is given. Yoga rules that need the sex still report `requires_gender_confirmation`.
