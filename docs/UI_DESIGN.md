# UI design notes

Principles for the app's screens (research: `/workspace/research/ui_research.md`
on the build box). Mock-ups below are proposals, not the current app.

1. Each tab opens with a hero answer (what runs now, best window, score).
2. One home per fact: hora, choghadiya, Rahu Kaal and Abhijit live on Today.
3. At most two collapsible levels (`AccordionLevel.max`); deeper content is
   inline or on its own page.
4. One to three cards per row (`CardRows`); values wrap, never ellipsize;
   checked at 360 and 412 dp and with large text.
5. Colour carries meaning only (good / avoid / accent).

| Today | Muhurta | Kundli | Chart | Dasha | Match |
|---|---|---|---|---|---|
| ![](mockups/01_today.png) | ![](mockups/02_muhurta.png) | ![](mockups/03_kundli_hub.png) | ![](mockups/04_chart.png) | ![](mockups/05_dasha.png) | ![](mockups/06_match.png) |


## Peer-app chart and report patterns (2026-11-06)

Research across Drik Panchang, AstroSage, AstroTalk, Astro-Seek, Prokerala and
Jagannatha Hora style UIs; applied to Nirnay charts and report screens.

### Charts (Rasi / varga / transit)
- North Indian diamond with thin gold lines on a dark surface; small **sign
  numbers** in house corners; planet **short names + in-sign degree** in the
  house; status markers with a legend: `*` retrograde, `^` combust,
  `¤` vargottama, `↑` exalted, `↓` debilitated (only when the export JSON
  carries those flags — never invent).
- A **DMS table** under the chart (body, sign, degree″, flags).
- **Lagna chart / Moon chart** toggle reorients house 1 (Chandra Lagna view),
  used on Chart and Transit overlays alongside North/South and D1/D9.

### Panchang and festivals
- Lead with “today’s five” (tithi, nakshatra, yoga, karana, vara) and end times,
  then sunrise/sunset; festivals/vrats as a dated list with location-aware
  names (Drik). Keep muhurta windows on Today/Muhurta, not buried in dumps.

### Dashas
- Running mahadasha › antardasha hero (“now”), then a scrollable timeline;
  system chips (Vimshottari, Yogini, Chara, …). Match our Dasha screen +
  per-file timeline builders.

### Ashtakavarga / Shadbala
- SAV bindu bars by sign, BAV per planet, shodhya pindas; Shadbala as total
  bars plus six-fold breakdown (already in designed reports). Prefer charts
  over raw matrices.

### Match
- Score out of 36 with pass band, then the eight (or ten) koota rows — our
  Ashtakoota/Dashakoota heroes already follow this.

### Divisional charts
- One chart surface + **division stepper** (D1…D60), not a raw JSON dump per
  file; planet DMS and house tables under the figure (Chart screen pattern).


### Concrete takeaways applied in test8
- **Drik / Astro-Seek chart tables**: body short name, sign, full DMS, R/C (and
  dignity) under the figure — Nirnay `ChartDmsList` + in-house degree text.
- **AstroSage**: North/South styles, double-tap degrees, house-as-ascendant
  rotation → Lagna/Moon origin toggle; Shodashvarga via `VargaStepper` on Chart
  and on designed divisional report views when a report scope is present.
- **AstroSage / Drik calendar**: day’s five limbs first, then sunrise/sunset;
  festivals and vrats as dated tables (not nested JSON dumps).
- **Hora Prakash / Jagannatha-style**: dual natal+transit overlay with status
  glyphs; keep transit painter sharing the same markers and DMS list.
- **Match / dasha / strength**: score heroes and bindu/bala bars stay preferred
  over matrices; no change to yoga engines or electional_engine.

### Status markers (export flags only)
Supported when present on a planet map: `is_retrograde`, `is_combust`,
`is_vargottama`, `is_exalted`, `is_debilitated`. Legend and glyphs never invent
states (e.g. moolatrikona / own-sign are not drawn as chart markers unless a
dedicated glyph is added later from the same flags).
