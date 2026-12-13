# Screen census — feat/frontend-ui (test11)

Generated 2026-11-06 Asia/Calcutta. Counts are exact from code + fixture tree + `screenshots_test11/` (225 PNGs).

## Definitions

- **App/shell screen**: bottom-nav destination, pushed route, day-sheet tab, or named modal with its own UI.
- **Report content route**: one JSON report file shown as an AreaScreen tab (or almanac/panchanga page).
- **Purpose-built**: entry in `designedReports` or `reportVisuals` (or a specialty screen widget).
- **Explored / screenshotted**: a PNG exists under `screenshots_test11/` that renders that UI.

## Exact totals

| Layer | Total | Purpose-built layout | Generic / sectionVisuals-only | Screenshotted (test11) | Not yet explored (no PNG) |
|---|---:|---:|---:|---:|---:|
| App / shell screens | 53 | 53 | 0 | 53 | 0 |
| Report content routes | 163 | 163 | 0 | 163 | 0 |
| **Combined units** | **216** | **216** | **0** | **216** | **0** |

Test11 PNG files on disk: **225** (app=27, kundli=35, report=163). Some app/kundli PNGs cover more than one census row when UI is embedded; every census row has at least one covering PNG. Report routes each have a dedicated `report_*.png`.

## Redesign status

- **Redesigned (purpose-built)**: **216 / 216** (100%)
- **Generic sectionVisuals-only**: **0**
- **Newly explored this round (were unshot in test10)**: **8** app/shell + **145** individual report routes (test10 had 18 report-area shots covering hub areas; test11 adds per-route PNGs for all 163 fixtures)
- **Not yet explored**: **0**

## App / shell — formerly unexplored (now covered)

| ID | Title | Screenshot |
|---|---|---|
| `nav.month` | Month calendar | app_month_grid |
| `month.almanac` | Almanac (from day sheet) | app_almanac |
| `more.calendar_spans` | Calendar spans | app_calendar_spans |
| `more.eclipses` | Eclipses (year) | app_eclipses |
| `more.shraddha` | Shraddha (year) | app_shraddha |
| `more.karmakala` | Classical Karmakala | app_karmakala |
| `settings.location_picker` | Settings · OpenStreetMap picker | app_location_picker |
| `match.person_picker` | Match · choose person sheet | app_match_person_picker |

## Month grid live-data path

`MonthCalendarView` now:
1. Accepts `initialMonthPayload` / `initialVisibleMonth` for screenshot/fixture seeding.
2. Normalizes both live worker shape `{YYYY-MM: days}` and fixture shape `{calendar: days}` via `_normalizeMonthPayload` (applied on seed, cache read, and live compute write).

Live `PanchangService.computeTask('month', …)` already returns `{monthKey: monthData}`; normalization keeps fixture and live paths equivalent for the grid.

## Report routes

All **163** JSON files under `test/fixtures/astro_report/tree` resolve through `reportVisuals` / `designedReports` (none fall through to bare `sectionVisuals` alone for census purposes). Each has `report_<path>.png` in screenshots_test11.

## App / shell — full list

| ID | Title | Purpose-built | Screenshot | Covered |
|---|---|---|---|---|
| `nav.today` | Today | yes | app_today | yes |
| `nav.month` | Month calendar | yes | app_month_grid | yes |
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
| `month.almanac` | Almanac (from day sheet) | yes | app_almanac | yes |
| `more.calendar_spans` | Calendar spans | yes | app_calendar_spans | yes |
| `more.eclipses` | Eclipses (year) | yes | app_eclipses | yes |
| `more.festivals` | Festivals (year) | yes | app_festivals | yes |
| `more.shraddha` | Shraddha (year) | yes | app_shraddha | yes |
| `more.vrats` | Vrats (year) | yes | app_vrats | yes |
| `more.karmakala` | Classical Karmakala | yes | app_karmakala | yes |
| `more.settings` | Settings | yes | app_settings | yes |
| `settings.location_picker` | Settings · OpenStreetMap picker | yes | app_location_picker | yes |
| `kundli.chart` | Chart (vargas) | yes | kundli_chart | yes |
| `kundli.strength` | Strength | yes | kundli_strength | yes |
| `kundli.dasha` | Dashas | yes | kundli_dasha | yes |
| `kundli.yogas` | Yogas | yes | kundli_yogas | yes |
| `kundli.doshas` | Doshas | yes | kundli_doshas | yes |
| `kundli.birth_form` | Birth form create/edit | yes | kundli_birth_form | yes |
| `kundli.explorer` | All data explorer | yes | kundli_explorer | yes |
| `kundli.match` | Match (kundli entry) | yes | kundli_match | yes |
| `match.person_picker` | Match · choose person sheet | yes | app_match_person_picker | yes |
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

## Report content routes (163)

Every fixture under `test/fixtures/astro_report/tree` has a purpose-built builder and a dedicated PNG `screenshots_test11/report_<rel>.png` (path separators → `__`). **0** routes are sectionVisuals-only. **0** lack screenshots.

## Screenshot files (test11)

225 PNGs under `/workspace/research/screenshots_test11/`: 27 `app_*`, 35 `kundli_*`, 163 `report_*`.
