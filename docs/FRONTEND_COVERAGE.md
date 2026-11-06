# Frontend coverage

Updated 2026-11-06 Asia/Calcutta for **v2.0.0-test11**.

| Metric | Count |
|---|---:|
| App/shell screens | 53 |
| Report content routes (fixture JSON) | 163 |
| Combined user-reachable units | 216 |
| Purpose-built layouts | 216 |
| Generic / sectionVisuals-only | 0 |
| Screenshotted (test11 PNGs on disk) | 225 |
| Not yet explored | 0 |

Every user-reachable screen and every fixture report route has a purpose-built
builder (`designedReports` / `reportVisuals` / specialty screen). Nothing falls
back to generic `sectionVisuals` alone for census purposes.

Full enumeration: `docs/SCREEN_CENSUS.md` and `/workspace/research/screen_census.md`.
Screenshots: `/workspace/research/screenshots_test11/` (225 PNGs: 27 app, 35 kundli, 163 report).

## Fixture tree

| Source | Count | Notes |
|---|---:|---|
| Astrology report fixtures | 157 | Under `test/fixtures/astro_report/tree` (excl. panchanga) |
| Panchanga parity fixtures | 6 | Shown by panchang / almanac screens |
| Total fixture JSON under tree | 163 | |

## Month calendar live path

`MonthCalendarView` seeds from fixtures for shots and normalizes both
`{calendar: days}` (fixture) and `{YYYY-MM: days}` (live `PanchangService`)
via `_normalizeMonthPayload` on seed, cache read, and compute write.
