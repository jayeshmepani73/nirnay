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
