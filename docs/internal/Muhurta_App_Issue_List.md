# Muhurta and app-wide issue list

Status: Fixed, Open (needs engine work, tracked), or Verified (already in order).

| # | Area | Issue | Status |
|---|---|---|---|
| 1 | Muhurta | "Whose event?" asked on activities where no rule reads a birth (griha pravesh, pumsavana, vastu shanti, dviragamana) | Fixed: asked only on the 28 of 59 activities whose rules read a birth, year of life or birth offset |
| 2 | Muhurta | Keshanta, sagai and vidyarambha lost the card although their rules count the year of life | Fixed |
| 3 | Muhurta | Saved kundlis were never offered; the user had to type the birth again | Fixed: every saved kundli is a one-tap choice, last pick first, kept in step with edits |
| 4 | Muhurta | Typed-in births were stored with the place "Event place" | Fixed: Add new opens the saved-kundli form and saves the profile |
| 5 | Muhurta | Adding a person for someone else's event replaced the user's own active kundli | Fixed: the form can save without activating |
| 6 | Muhurta | Screens showed working notes: rule-spec statements, source-checking labels, review tags, raw error text | Fixed: plain classical-source wording, with a rendered-screen test |
| 7 | Muhurta | Footer showed version and review labels | Fixed |
| 8 | Muhurta | Each answer re-ran the engine after every relaunch (46 to 134 s) | Fixed: kept on disk |
| 9 | Muhurta | Answers could not be stored: results held non-JSON values | Fixed |
| 10 | Muhurta | Opening an activity right after the tab loaded waited for the engine | Fixed for the last opened activity: worked out in the background |
| 11 | Muhurta | A first-ever answer takes 44 to 129 s (40-day sky 8.8 s, window scan 33 s per 40 days) | Open: needs a faster engine path, to be done in the astrology repo first and then ported with parity tests |
| 12 | Muhurta | A sky is rebuilt for every activity | Open: share one sky per place and date range (engine change) |
| 13 | Muhurta | Generated flow report disagreed with the shipped person slots | Fixed |
| 14 | Code | Three unawaited futures and one block body in the details card | Fixed |
| 15 | Kundli, Match, Area, Explorer, Electional | Internal keys on screen | Verified by the existing rendered-screen test |
| 16 | Muhurta | Internal keys or snake_case on screen | Verified: the Muhurta screens are now scanned for them too |
| 17 | App | Ellipsis in text | Verified: none in lib |
| 18 | Panchang, calendar, eclipses, today, kundli reports | Recomputed on every open | Verified: daily and per-month disk caches and a per-profile report cache already exist |
| 19 | Engine data | Rule ids with a review suffix remain inside the bundled data (not shown) | Open in the astrology data; hidden from the screen |

Timings (Muhurta tab, real engine, one place, this build box):

| Step | Before | After |
|---|---:|---:|
| Open the tab (day verdicts), first launch | 0.9 s | 0.9 s |
| Open the tab, relaunch | 0.77 s | 0.66 s |
| Activity list, first launch (7 days) | 14.6 s | 14.5 s |
| Activity list, relaunch | 0.84 s | 0.74 s |
| Answer for vivah, relaunch | 64.6 s | 0.07 s |
| Answer for travel, relaunch | 134.2 s | 0.02 s |
| Answer for annaprashana, relaunch | 45.8 s | 0.01 s |
| Answer, first ever | 44 to 135 s | 44 to 129 s |
| Longest main-isolate stall during all of it | 51 ms | 52 ms |
