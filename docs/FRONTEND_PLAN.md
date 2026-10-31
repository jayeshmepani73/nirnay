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
| Birth data & profiles | `core/config` BIRTH, settings | form, map-less lat/lon/tz fields, chips |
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
| Matchmaking & Relationship | `Relationship/Master_Marriage_Analysis`, `matchmaking/engine` | score gauge bars, koota table |
| Transits & Prashna | `Dynamic_Anchors/*` (transits, vedha, prashna, sakuna, svara, samhita, numerology, samudrika, biological rhythm) | cards, tables, chips |
| Health, Longevity & Gemology | `Medical_Gemology/*` (ayurveda, gemology, longevity, death prediction) | stat tiles, bar charts, lists |
| Muhurta & Vastu | `Panchanga_Muhurta/*`, `Classical_Texts/*` (vastu ayadi, kala nirnaya, surya siddhanta, anka yantra, hemadri) | tables, cards |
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
