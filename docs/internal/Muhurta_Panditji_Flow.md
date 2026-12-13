# Muhurta Panditji Flow

Internal design for how every activity is asked and answered. Written before the
UI work. Engine rules (supplement FINAL, RULES-1.0.0, exact arithmetic, Python/Dart
parity, contributing texts only in the text classifier) do not change.

Date: 4 December 2026 (IST). Artifact: `muhurta_activity_rules.json`.
Companion table: `Muhurta_Panditji_Field_Buckets.json`.

## What the user should get

The user asks a panditji question: “Can I do vivah (or one vivah rite, or the
whole vivah) on this date? If not, what is the next good date and time?”
The same shape applies to all 59 activities.

Nirnay works the almanac and the texts out itself. A real priest asks only for
the kundli of the people involved, or their birth date, time and place if there
is no kundli book, and then a few plain life facts. Everything personal is
derived from those charts. The same shape applies to all 59 activities.
With no person given, the activity is still answered from the almanac, plus one
line: “Add birth details for a personal answer.”

## 1. Input audit

Every one of the 224 caller fields in `caller_field_info` is in exactly one bucket.

| Bucket | Fields | Meaning |
| --- | ---: | --- |
| AUTO | 99 | Computed from nirnay’s engine, the place, the chosen activity, or derived from a genuine answer or a saved kundli. Never asked. |
| DEFAULT | 30 | A standing default is applied (Arsha / sage-attributed texts first, then non-sage; ordinary form of the ceremony). Not asked. Variants stay in the engine and in a closed Advanced sheet. |
| GENUINE | 20 | Fields that feed the few optional questions below. Asked only when they cannot be computed and they change the result, and only on the activities that need them. |
| DROP | 75 | Niche or ritual-procedure facts that do not decide timing for a normal user. Kept in the engine at a safe default. Listed in the companion JSON. |
| **Total** | **224** | |

AUTO broken down:

| AUTO sub-bucket | Fields |
| --- | ---: |
| Planet states, panchang, festivals, eclipses, season, day/night, lagna | 51 |
| Region rules from the event coordinates (including Ganga–Godavari Simhastha) | 4 |
| New / old / after-travel house entry, from the activity already chosen | 3 |
| Ages, tara bala, elapsed months, kshaya-derived counts, once a genuine fact or kundli is known | 41 |
| **AUTO total** | **99** |

### Standing rules for the buckets

- Never ask for a planet state (combust or asta of Jupiter or Venus, retrograde,
  Venus direction or visible side, Jupiter in Leo, the Sun’s sign, sankranti).
  Nirnay already computes them, including classical combustion orbs (Jupiter 11°,
  Venus 10°).
- Never ask Vishnu’s sleep, kshaya paksha, adhika masa, eclipses, the day/night
  split, lagna or navamsha.
- Never ask “is this between the Ganga and the Godavari?” Location rules are
  derived from the event coordinates.
- Form of marriage, preparation, and “which text should I follow?” are not
  questions. The default is an ordinary dharmic marriage and the default variant
  policy below. Disagreement among texts still appears under Why, but the user
  gets one verdict, not “depends on the text”.
- Puberty, navel-cord, omen, “are you a king?”, wish-for-a-daughter, and similar
  procedure facts are dropped from the UI. Safe defaults stay in the engine.
- Never ask anything technical (planet states, rashi names as a quiz, varna,
  shakha, pada, ayanamsha, combustion). The only person input is “Whose event?”:
  pick a saved profile, or enter birth date, time and place.
- Every extra question must be a plain life fact an ordinary, non-technical,
  not highly literate person would know without help. Otherwise it is
  DEFAULT or AUTO, never asked.
- Never ask the Veda, shakha, varna, ritukala, or any other ritual-knowledge
  question. The common rule all the sutras agree on is always used.
- With no person given, still answer from the almanac, plus one line: “Add
  birth details for a personal answer.”

### Whose event? (the person picker, not a technical question)

Each activity that uses a personal chart starts with **Whose event?**: pick a
saved nirnay profile, or enter the birth date, time and place. From that chart
nirnay derives, and never asks:

- janma rashi and nakshatra;
- tara bala, chandra bala and ashtama chandra;
- avoiding the birth month, birth tithi and birth star;
- ages and age in months, and year counts from birth or from the wedding
  where the dates allow;
- any compatibility checks that texts tie to vivah timing.

Slots:

- **Vivah, sagai, bride entry, dviragamana:** the bride and the groom.
- **Child samskaras** (jatakarma, namkarana, annaprashana, nishkramana, mundan,
  karnavedha, chhathi, cradling, upaveshana): the child. Parents would be
  asked only if a text needed their chart; none of the current caller fields
  do, so parent slots stay hidden.
- **Garbhadhana, pumsavana, simanta:** the mother.
- **Travel, griha pravesh, vastu, property and similar:** the doer.

### Extra questions (the only ones the UI may ask besides Whose event?)

a question stays only if an ordinary, non-technical, not highly literate
person would know the answer without help. The Veda / shakha / tradition
question is removed everywhere; the common rule all the sutras agree on (the
old Don't-know path) is always used. Ritukala, varna, kind of journey,
boy-or-girl as a standalone quiz, and the upanayana date are not asked.

What may remain, besides Whose event?:

- Any death in the close family in the last year? (vivah only; default Not sure)
- Month of pregnancy, or the expected due date (pumsavana, simanta, garbhadhana)
- The wedding date (bride entry, dviragamana)
- Travel direction, or the destination city (the direction is derived from
  the city when possible)
- For a return or entering the house after travel: when you left (a date
  anyone knows)

Death is asked only on vivah; on travel, mundan and a new-house entry the
same condition is a Why caution when it is unknown.

| Id | Question | How it is asked | If left blank |
| --- | --- | --- | --- |
| `birth` | Whose event?: Pick a saved nirnay profile, or enter the birth date, time and place. | This is the person picker, not a technical question. Janma rashi and nakshatra, tara bala, chandra bala, ashtama chandra, birth month, tithi and star, ages, and any vivah compatibility the texts tie to timing are all derived from the chart. Sex is taken from the profile when present. | The activity is still answered from the almanac and the texts alone, plus one line: “Add birth details for a personal answer.” |
| `sex` | Boy or girl: (removed) Taken from the Whose-event? profile when given. | Never asked as a standalone question. | Doable in general; some month-count rules differ for a boy and a girl. |
| `tradition` | Your family follows: (removed) The common rule all the sutras agree on is always used. | Never asked. This is the old Don't-know path. | The common householder reading, which all the sutras agree on, is used. |
| `pregnancy` | Month of pregnancy: Which month of pregnancy is this, and is it the first? | One stepper and one optional “first pregnancy” chip. | Doable in general in the months the texts allow; the exact months are listed under Why. |
| `ritukala` | Fertile days: (removed) A ritual-knowledge question; never asked. | Never asked. Garbhadhana is timed from the almanac; the texts' ritukala condition is listed under Why. | Doable in general on a good tithi in the fertile window. |
| `direction` | Direction of travel: Which way are you going, or to which city? East, south, west or north, or a destination city. | Four direction chips, or a city name from which the direction is derived when possible. | Doable in general; weekday and nakshatra rules that depend on direction are listed under Why. |
| `travel_kind` | Kind of journey: (removed) Treated as an ordinary departure. | Never asked. Special exemptions (pilgrimage, famine, a wedding) are not applied unless already implied by the activity. | Ordinary departure. |
| `depart_return` | When you left: When did you leave, and when do you return? | Date chips, shown when the journey is a return or the activity is entering the house after travel. | Doable in general; rules that count the months since departure are listed under Why. |
| `marriage_date` | Date of the wedding: When was the wedding? | One date, for bride entry and dviragamana. | Doable in general; odd or even month and year rules from the wedding are listed under Why. |
| `upanayana_date` | Date of the thread ceremony: (removed) Later samskaras assume the thread ceremony is already done. | Never asked. | Treated as already done when the activity is a later samskara. |
| `death` | Any death in the close family in the last year?: Yes / No / Not sure | Plain chips. Default: Not sure. Asked on vivah. The texts (pratikula / asaucha) forbid a wedding during family mourning. On travel, mundan and a new-house entry it is not asked; the Why line states the mourning condition instead. | Not sure: doable in general; not during family mourning (pratikula), as the named texts require. |

### Questions that remain, per activity

Counts below are **extra life-fact questions only**. “Whose event?” is the
person picker and is listed separately; it is not a technical question.

Activities with zero extra questions: **51** of 59.
Maximum extra questions on any activity: **1**.
Sum of field-switches in today’s Your-details UI: **485**.
Sum of extra questions after this design: **8**.

| Activity | Questions today | Whose event? | Extra questions after | Remaining extras |
| --- | ---: | --- | ---: | --- |
| Annaprashana (`annaprashana`) | 13 | The child | 0 | — |
| Bath after illness (`bath_after_illness`) | 5 | Whose event is this | 0 | — |
| Bhoomi pujan and shilanyas (`bhoomi_pujan_shilanyas`) | 13 | Whose event is this | 0 | — |
| Boat building (`boat_building`) | 2 | — | 0 | — |
| Bride's entry into the husband's house (`bride_entry`) | 19 | The bride, The groom | 1 | marriage_date |
| Opening a shop or business (`business_shop_opening`) | 4 | Whose event is this | 0 | — |
| Cattle trade (`cattle_trade`) | 3 | — | 0 | — |
| Chhathi (Shashthi) puja (`chhathi_shashthi_puja`) | 2 | The child | 0 | — |
| Coin minting (`coin_minting`) | 1 | — | 0 | — |
| Contracts (`contracts`) | 2 | — | 0 | — |
| Cradling (`cradling`) | 4 | The child | 0 | — |
| Repaying a debt (`debt_repayment`) | 1 | — | 0 | — |
| Diksha (`diksha`) | 5 | — | 0 | — |
| Dviragamana (`dviragamana`) | 7 | — | 1 | marriage_date |
| Garbhadhana (`garbhadhana`) | 18 | The mother | 1 | pregnancy |
| Buying gold or jewellery (`gold_jewellery_purchase`) | 2 | — | 0 | — |
| Storing grain (`grain_storage`) | 2 | — | 0 | — |
| Entering the house after travel (`griha_pravesh_after_travel`) | 7 | — | 1 | depart_return |
| Griha pravesh (new house) (`griha_pravesh_new`) | 9 | — | 0 | — |
| Entering an old or repaired house (`griha_pravesh_old`) | 2 | — | 0 | — |
| Harvest (`harvest`) | 3 | Whose event is this | 0 | — |
| Idol pratishtha (`idol_pratishtha`) | 13 | — | 0 | — |
| Jatakarma (`jatakarma`) | 7 | The child | 0 | — |
| Making jewellery (`jewellery_manufacture`) | 2 | — | 0 | — |
| Wearing jewellery (`jewellery_wearing`) | 7 | Whose event is this | 0 | — |
| Karnavedha (`karnavedha`) | 13 | The child | 0 | — |
| Keshanta (`keshanta`) | 6 | Whose event is this | 0 | — |
| Legal matters (`legal_matters`) | 3 | — | 0 | — |
| Loans (`loans`) | 4 | Whose event is this | 0 | — |
| Preparing medicine (`medicine_preparation`) | 1 | — | 0 | — |
| Mundan (chudakarana) (`mundan_chudakarana`) | 28 | The child | 0 | — |
| Namkarana (`namkarana`) | 11 | The child | 0 | — |
| New clothes (`new_clothes`) | 6 | — | 0 | — |
| Eating new grain (`new_grain_eating`) | 4 | — | 0 | — |
| Starting a new job (`new_job`) | 1 | — | 0 | — |
| Nishkramana (`nishkramana`) | 9 | The child | 0 | — |
| Ploughing (`ploughing`) | 1 | — | 0 | — |
| Buying property (`property_purchase`) | 3 | — | 0 | — |
| Pumsavana (`pumsavana`) | 9 | — | 1 | pregnancy |
| Royal coronation (`royal_coronation`) | 7 | Whose event is this | 0 | — |
| Sagai (vagdana) (`sagai_vagdana`) | 5 | The bride, The groom | 0 | — |
| Samavartana (`samavartana`) | 6 | — | 0 | — |
| Shaving (`shaving`) | 23 | Whose event is this | 0 | — |
| Simantonnayana (`simantonnayana`) | 12 | The mother | 1 | pregnancy |
| Sowing (`sowing`) | 2 | — | 0 | — |
| Starting medicine (`starting_medicine`) | 5 | Whose event is this | 0 | — |
| Surgery (`surgery_medical`) | 1 | — | 0 | — |
| Travel (`travel`) | 29 | Who is travelling | 1 | direction |
| Planting a tree (`tree_planting`) | 4 | — | 0 | — |
| Upakarma (`upakarma`) | 14 | — | 0 | — |
| Upanayana (`upanayana`) | 30 | Whose event is this | 0 | — |
| Upaveshana (`upaveshana`) | 2 | The child | 0 | — |
| Vastu shanti (`vastu_shanti`) | 3 | — | 0 | — |
| Vedarambha (`vedarambha`) | 15 | — | 0 | — |
| Buying a vehicle (`vehicle_purchase`) | 3 | — | 0 | — |
| Vidyarambha (`vidyarambha`) | 7 | Whose event is this | 0 | — |
| Vivah (`vivah`) | 50 | The bride, The groom | 1 | death |
| Digging a well (`well_digging`) | 5 | — | 0 | — |
| Yajna or havan (`yajna_havan`) | 10 | Whose event is this | 0 | — |

Today’s “Your details” screen puts a switch or field on every caller input,
including every planet state and the Ganga–Godavari place. After this design
, vivah goes from 50 fields to two people plus one extra (a death in
the close family last year); travel from 29 to the traveller plus direction
(or destination city); a new-house griha pravesh from 9 to the doer and no
extras; entering an old house from 2 to the doer and no extras. No activity
is asked about Veda, ritukala, or any other ritual-knowledge fact.

### Default and dropped values (safe defaults)

These are applied silently and listed so a later Advanced sheet can expose them.

- `marriage.form`: ordinary dharmic form (not Asura, Gandharva, Rakshasa, Paishacha).
- `girl.post_puberty`: true; `girl.pre_puberty` / `near_puberty`: false.
- First-born / eldest flags: false unless the kundli already says so.
- Preparation, shanti, cow-gift, betrothal-redone: false (no exemptions granted).
- Omens and portents: absent.
- Performer is an ordinary householder, not a king, not assumed to have a pregnant wife.
- Wishes (son, daughter, kamya): false.
- Travel is a real journey, not a same-day errand; dviragamana is led by the husband.
- Combined rites (`rite.with_simanta`, `rite.with_upanayana`): false.
- Object and procedure details (cloth colour, deity name, well location, animal): “other”.
- Trade side and loan side follow the rite the user already opened, or “other”.

The full 224-row field table, with bucket, sub-bucket, question id, and note, is
`docs/internal/Muhurta_Panditji_Field_Buckets.json`. A compact copy is in the
appendix of this document.

## 2. Answer screen

One screen per activity, panditji style. No deep accordions. One to three cards
across the width. No ellipsis. No snake_case. Fast and cached.

1. **Verdict** for the chosen date (or now): **Doable**, **Not doable**, or
   **Doable with a caution**. A caution is used when the text window is good but
   a popular almanac check fails, or when a genuine fact is missing and the
   result is only “doable in general”.
2. **If not doable** (and also when the user wants a better time): the **next 3
   good windows**, searched up to about 12 months ahead, ranked by grade, each
   with its date and exact start and end in IST.
3. **Why**: a short list of the conditions that are fine (ticks) and the ones
   that fail (crosses), in plain words, naming the dimension (tithi, nakshatra,
   yoga, karana, weekday, lagna, month or solar month, Jupiter or Venus set,
   panchak, bhadra, choghadiya, rahu kaal, …) and naming the texts.
4. **Vivah and other multi-rite activities**: one answer for the whole event,
   plus each sub-rite (for vivah: the groom setting out, and the marriage).
5. **Popular almanac checks**: a clearly labelled layer, on by default, with one
   switch to turn it off (see section 3).
6. **Whose event?** at the top, then 0–2 compact optional life-fact taps
   (never more than three extras). Changing one recomputes the verdict.
   With no person given, the almanac answer still appears, plus the line
   “Add birth details for a personal answer.”
7. **Advanced**, closed by default, is the only way to reach variant readings,
   dropped defaults, and “follow this text instead”.

The old “Your details” panel of switches is removed from the main flow.
Nothing in the main flow asks for Ganga/Godavari, the form of marriage,
preparation, puberty, or a planet state.

### Cache

Cache key: activity, date, place, genuine answers, almanac switch, include-extended,
and the default (or Advanced) variant selection. A 12-month scan is memoized by
place + activity + genuine answers + switches, so moving the chosen date inside
an already-scanned year is cheap.

## 3. Popular almanac checks

The user wants choghadiya, rahu kaal, panchak and the other popular almanac
checks used. This overrides the earlier “texts only” display rule **for
this layer only**.

The text-based classifier stays exactly as specified: exact arithmetic, parity,
contributing texts, note 52..note 63 and VC-01..C05. Gulika as a *text-classifier*
input remains out (note 59). Gulika as a *popular almanac* interval is in.

Reuse nirnay’s existing panchang code. Do not write a second implementation.

| Check | Existing API to reuse |
| --- | --- |
| Choghadiya | Dart `calculateChogadiya` / `MuhurtaEngine.calculateChoghadiyaTable`; Python panchang counterpart |
| Rahu kaal, Yamaganda, Gulika | Dart `calculateBadTimes` |
| Dur muhurta | `MuhurtaEngine` dur-muhurta indexes |
| Abhijit | `calculateAbhijitMuhurta` (eighth of the fifteen day muhurtas, note 61) |
| Panchak | `calculatePanchakaRahitaTable` / `calculatePanchakaDosha` |
| Bhadra | existing bhadra / vishti karana in the panchang |
| Varjyam | `ElectionalEvaluator` varjyam |
| Tara bala, Chandra bala | `calculateTarabala` / `calculateChandrabala`, once birth details are known |

Layering:

- The layer is labelled **Popular almanac checks**, **on by default**, with **one
  switch** to turn it off.
- A window must first be good under the text classifier.
- Within a text-good window, prefer the sub-windows that are also almanac-good
  (not in rahu kaal, yamaganda, gulika, dur muhurta or varjyam; not a forbidden
  panchak or bhadra span; prefer a good choghadiya, and Abhijit when it applies).
- Show both: the text window, and the almanac-good sub-window, with ticks and
  crosses for each popular check.
- Turning the layer off leaves the text verdict and the text windows unchanged.

## 4. Default variant policy

Today, with `variant_selection` empty, every reading is enumerated. Vivah then
has 10,240 combinations (extended on) and often a “depends on the text” verdict.
The panditji flow pins one default selection so the user gets one answer, and so
a 12-month scan is feasible.

Policy: **Arsha / sage-attributed texts first, then non-sage.**

Work rank, highest first:

1. Vedic samhita, brahmana, and the Grhyasutras (Asvalayana, Apastamba,
   Baudhayana, Paraskara, Gobhila, Sankhayana, Hiranyakesi, and the other sutras).
2. Early smriti (Manu, Yajnavalkya, Vasishtha, Vishnu, and their kin).
3. Early jyotisha samhitas (for example Varahamihira, Narada).
4. Medieval muhurta nibandhas (Muhurta Chintamani, Nirnayasindhu, Dharmasindhu,
   Samskara Kaustubha, and their kin).
5. Later or regional extended-list works.

For each of the 53 variant groups, score every option by the best (earliest) work
among its member clauses. Pick the unique best. If there is a tie, prefer a
non-implicit option; if still tied, the first option in the artifact. The
Advanced sheet can change any group. Disagreement is still listed under Why
(“also, Nirnayasindhu would forbid this”), but it does not split the verdict.

This default `variant_selection` is part of the classifier configuration in both
Python and Dart, and is in the parity tests.

## 5. Twelve-month search

- Search forward up to 12 months from the chosen instant (or from now).
- Use the existing supplement window scanner with the default variant selection
  pinned, so vivah is one combination rather than 10,240.
- Overlay the almanac layer, prefer almanac-good sub-windows, rank by text grade
  then by almanac quality, and return the next three.
- Times are shown in IST (Asia/Calcutta) with exact start and end.
- Progress and cancellation stay as they are; the scan is cached as in section 2.

## 6. Implementation plan

Design first (this document), then engine, then UI, then test16. Commit and push
often. Do not publish a GitHub release.

Engine, in both Python (`astro_muhurta`) and Dart (`nirnay_muhurta`), with parity:

- `auto_facts` — fill every AUTO field from sky, place, activity, and known genuine facts.
- `default_ctx` — apply DEFAULT and DROP safe defaults.
- `default_variant_selection` — the Arsha-first policy in section 4.
- `almanac_layer` — wrappers around the existing choghadiya, bad-time, panchak,
  bhadra, varjyam and Abhijit APIs; no second implementation.
- `pandit_scan` — 12-month search, next three windows, Why ticks and crosses.

UI, in nirnay:

- Replace the main activity answer with the verdict card, the next three windows,
  Why, the almanac layer and switch, and 0–3 genuine questions.
- Take birth details from `KundliProfile` when one is saved.
- Advanced sheet, closed by default.
- Remove the old switch list from the main flow.
- Keep current visual rules: no deep accordions, 1–3 cards across, no ellipsis,
  no snake_case, fast and cached.

Tests:

- Every caller field is in exactly one bucket; counts match this document.
- The genuine-question list per activity matches the table above.
- The UI does not offer Ganga/Godavari, marriage form, puberty, preparation, or
  planet-state questions.
- Auto-facts and default variants are byte-identical in Python and Dart.
- With the default variant selection, vivah is not a “depends on the text” status
  solely because variants were left unpinned.
- Almanac checks call the existing functions (no second implementation).
- Existing supplement parity, evaluator agreement, and exact-arithmetic tests still pass.
- Format, lint and analyze on changed files only.

## 7. test16

Build `/workspace/release/nirnay-release-test16.apk` at 2.0.0+7 only after this
flow is implemented. Retake `/workspace/release/shots16/` so they show vivah,
griha pravesh and travel on the new flow. Fill the SHA-256 in
`/workspace/release/release-notes-test16.md`. Do not publish.

## Appendix. Field buckets

| Field | Bucket | Sub | Question | Label |
| --- | --- | --- | --- | --- |
| `am` | AUTO | derived | — | Age of the child in months |
| `amo` | AUTO | derived | — | Age of the child in months (odd count) |
| `ams` | AUTO | derived | — | Age of the child in months (solar) |
| `animal.kind` | DROP | procedure | — | Animal |
| `animal.purpose` | DROP | procedure | — | Purpose |
| `birth.navel_cord_uncut` | DROP | infant_state | — | The navel cord is not yet cut |
| `birth.not_yet_suckled` | DROP | infant_state | — | The baby has not yet been fed |
| `birth.one_month_elapsed` | AUTO | derived | — | A month has passed since the birth |
| `birth.one_year_elapsed` | AUTO | derived | — | A year has passed since the birth |
| `birth.sutaka_ended` | AUTO | derived | — | The birth impurity (sutaka) has ended |
| `boat.action` | DEFAULT | rite | — | Boat work |
| `bride.is_eldest` | DROP | eldest | — | The bride is the eldest child |
| `building.kind` | DROP | procedure | — | What is built |
| `building.type` | DROP | procedure | — | Kind of building |
| `child.day_of_month_ordinal` | AUTO | derived | — | Day of the child's month |
| `child.fortnight_ordinal` | AUTO | derived | — | Fortnight of the child's life |
| `child.over_five_years` | AUTO | derived | — | The child is over five years old |
| `child.sex` | AUTO | derived | — | The child is |
| `child.teeth_appeared` | DROP | infant_state | — | The child's teeth have appeared |
| `circumstance.cow_gift_performed` | DROP | preparation | — | A cow was given (godana) |
| `circumstance.death_in_either_family_after_vagdana` | DROP | preparation | — | A death in either family after the betrothal |
| `circumstance.parent_or_brother_death_after_vagdana` | DROP | preparation | — | A parent or brother died after the betrothal |
| `circumstance.shanti_performed` | DROP | preparation | — | A pacification rite (shanti) was performed |
| `circumstance.vagdana_redone` | DROP | preparation | — | The betrothal was done again |
| `clean_time.impossible` | DROP | preparation | — | No clean time can be found |
| `cloth.colour` | DROP | procedure | — | Colour of the cloth |
| `cloth.material` | DROP | procedure | — | Cloth |
| `clothes.first_washing` | DROP | procedure | — | Washing new clothes for the first time |
| `couple.moon_sign_distance` | AUTO | derived | — | Distance between the couple's Moon signs |
| `day.anadhyaya_after_nandi_shraddha` | DROP | household | — | A no-study day after the nandi shraddha |
| `day.has_eclipse` | AUTO | sky | — | There is an eclipse on the day |
| `day.has_halo` | DROP | omens | — | There is a halo round the Sun or Moon |
| `day.has_solar_eclipse` | AUTO | sky | — | There is a solar eclipse on the day |
| `day.is_ashtaka` | AUTO | sky | — | The day is an ashtaka |
| `day.is_galagraha` | AUTO | sky | — | The day is a galagraha tithi |
| `day.is_parent_death_anniversary` | DROP | household | — | The day is a parent's death anniversary |
| `day.is_shraddha_day` | AUTO | sky | — | The day is a shraddha day |
| `day.is_surya_sankranti` | AUTO | sky | — | The Sun changes sign on the day |
| `day.is_vrata_day` | AUTO | sky | — | The day is a vow day (vrata) |
| `day.pradosha` | AUTO | sky | — | It is pradosha |
| `day.spoiled_by_portent` | DROP | omens | — | The day is spoiled by a portent |
| `day.sun_not_seen` | DROP | omens | — | The Sun is not seen |
| `day.tithi_kshaya` | AUTO | sky | — | A tithi is lost on the day (tithi kshaya) |
| `day.touched_by_two_nakshatras` | AUTO | sky | — | The day is touched by two nakshatras |
| `day.touched_by_two_tithis` | AUTO | sky | — | The day is touched by two tithis |
| `deity.is_dakshinayana_exempt_goddess` | DROP | procedure | — | The goddess may be installed in dakshinayana |
| `deity.is_female` | DROP | procedure | — | The deity is a goddess |
| `deity.name` | DROP | procedure | — | Deity |
| `departure.month_ordinal` | AUTO | derived | — | Month since leaving |
| `dir` | GENUINE | asked | direction | Direction of the journey |
| `direction.faces_vatsa` | DROP | procedure | — | The door faces Vatsa |
| `direction.struck_by_mercury_thunderbolt_or_rain` | DROP | omens | — | The direction is struck by Mercury, a thunderbolt or rain |
| `earth.sated_with_rain` | AUTO | sky | — | The earth is sated with rain |
| `entry.house_is_new` | AUTO | activity | — | The house is new |
| `entry.type` | AUTO | activity | — | Kind of house entry |
| `event.before_battle` | DROP | performer_state | — | Just before a battle |
| `event.festival_within_ten_days` | AUTO | sky | — | A festival falls within ten days |
| `event.in_battle` | DROP | performer_state | — | During a battle |
| `events.birth` | GENUINE | asked | birth | Date of the child's birth |
| `events.death` | GENUINE | asked | death | Date of the death in the family |
| `events.departure` | GENUINE | asked | depart_return | Date of leaving (journey or bride's departure) |
| `events.eclipse` | AUTO | sky | — | Date of a recent eclipse |
| `events.eclipse_partial` | AUTO | sky | — | Date of a recent partial eclipse |
| `events.eclipse_total` | AUTO | sky | — | Date of a recent total eclipse |
| `events.marriage` | GENUINE | asked | marriage_date | Date of the marriage |
| `events.menses` | DEFAULT | ritual_knowledge | — | First day of the wife's period |
| `events.portent` | DROP | omens | — | Date of a recent portent (earthquake, meteor) |
| `events.previous_shave` | DROP | procedure | — | Date of the previous shave |
| `events.return` | GENUINE | asked | depart_return | Date of returning home |
| `events.tonsure` | DROP | procedure | — | Date of the tonsure (chudakarana) |
| `events.upanayana` | DEFAULT | ritual_knowledge | — | Date of the thread ceremony |
| `first` | GENUINE | asked | pregnancy | This is the first pregnancy |
| `girl.near_puberty` | DROP | puberty | — | The bride is close to puberty |
| `girl.post_puberty` | DROP | puberty | — | The bride has reached puberty |
| `girl.pre_puberty` | DROP | puberty | — | The bride has not reached puberty |
| `girl.year_ordinal_from_birth` | AUTO | derived | — | Year of life of the bride, from birth |
| `grain.action` | DEFAULT | rite | — | Grain work |
| `groom.is_eldest` | DROP | eldest | — | The groom is the eldest child |
| `groom.year_ordinal_from_birth` | AUTO | derived | — | Year of life of the groom, from birth |
| `herbs.appeared` | AUTO | sky | — | The herbs have appeared |
| `house.not_yet_occupied` | AUTO | activity | — | The house is not yet lived in |
| `household.in_asaucha` | DROP | household | — | The household is in ritual impurity (ashaucha) |
| `household.marriage_in_same_year` | DROP | household | — | A marriage took place in the family this year |
| `installation.preparations_made` | DROP | preparation | — | The installation preparations are made |
| `janma.chandrashtama` | AUTO | derived | — | The Moon is 8th from the birth Moon sign (chandrashtama) |
| `janma.is_birthday` | AUTO | derived | — | The day is the person's birthday |
| `janma.lagna_is_upacaya_from_birth` | AUTO | derived | — | The lagna is 3rd, 6th, 10th or 11th from the birth lagna |
| `janma.masa` | GENUINE | asked | birth | Birth month (lunar) |
| `janma.moon_gocara_weak` | AUTO | derived | — | The Moon's transit from the birth sign is weak |
| `janma.moon_sign` | GENUINE | asked | birth | Birth Moon sign (rashi) |
| `janma.nakshatra` | GENUINE | asked | birth | Birth nakshatra |
| `janma.star_count_from_birth_star` | AUTO | derived | — | Nakshatra count from the birth nakshatra (birth star = 1) |
| `janma.tithi_number` | GENUINE | asked | birth | Birth tithi |
| `journey.led_by_husband` | DEFAULT | journey | — | The bride travels with her husband |
| `lagna.joined_by_benefic` | AUTO | sky | — | The lagna is joined by a benefic |
| `lagna.occupied_by_benefic` | AUTO | sky | — | A benefic occupies the lagna |
| `loan.of_gold` | DEFAULT | rite | — | The loan is of gold |
| `loan.side` | DEFAULT | rite | — | You are |
| `marriage.form` | DEFAULT | ceremony | — | Form of marriage |
| `marriage.in_same_year` | DROP | household | — | A marriage in the family this year |
| `marriage.month_ordinal` | AUTO | derived | — | Month since the marriage |
| `marriage.month_ordinal_is_odd` | AUTO | derived | — | An odd month since the marriage |
| `marriage.months_elapsed_ordinal` | AUTO | derived | — | Months since the marriage |
| `marriage.more_than_a_month_ago` | AUTO | derived | — | The marriage was more than a month ago |
| `marriage.preparations_made` | DROP | preparation | — | The marriage preparations are already made |
| `marriage.shraddha_or_amavasya_within_first_four_days` | AUTO | sky | — | A shraddha or amavasya falls in the first four days of the marriage |
| `marriage.within_first_year` | AUTO | derived | — | Within the first year after the marriage |
| `marriage.year_ordinal` | AUTO | derived | — | Year since the marriage |
| `marriage.year_ordinal_is_odd` | AUTO | derived | — | An odd year since the marriage |
| `masa.is_kshaya` | AUTO | sky | — | The month is a kshaya (lost) month |
| `moon.high` | AUTO | sky | — | The Moon is high |
| `moon.risen_after_sunset` | AUTO | sky | — | The Moon has risen after sunset |
| `mother.is_menstruating` | DROP | performer_state | — | The mother is menstruating |
| `mother.is_pregnant` | DROP | performer_state | — | The mother is pregnant |
| `mother.pregnancy_month` | DROP | performer_state | — | The mother's month of pregnancy |
| `occasion` | DROP | procedure | — | Occasion for wearing it |
| `occasion.is_wedding` | DROP | procedure | — | The occasion is a wedding |
| `omens.favourable` | DROP | omens | — | The omens are favourable |
| `omens.favourable_at_entry` | DROP | omens | — | The omens are favourable at the entry |
| `owner.wife_pregnant` | DROP | performer_state | — | The owner's wife is pregnant |
| `paksha_days` | AUTO | sky | — | Days in this fortnight (13 = kshaya paksha) |
| `performer.after_eating` | DROP | performer_state | — | The performer has just eaten |
| `performer.after_oil_bath` | DROP | performer_state | — | The performer has just had an oil bath |
| `performer.has_son` | DROP | performer_state | — | The performer already has a son |
| `performer.in_royal_service` | DROP | performer_state | — | The performer is in royal service |
| `performer.is_dvija` | AUTO | derived | — | The performer is twice-born (dvija) |
| `performer.is_king` | DROP | performer_state | — | The performer is a king |
| `performer.on_journey` | DROP | performer_state | — | The performer is on a journey |
| `performer.ornamented` | DROP | performer_state | — | The performer is wearing ornaments |
| `performer.shakha` | DEFAULT | tradition | — | Branch (shakha) of the Veda |
| `performer.sutra` | DEFAULT | tradition | — | Grihya-sutra the family follows |
| `performer.under_vow` | DROP | performer_state | — | The performer is under a vow |
| `performer.varna` | DEFAULT | tradition | — | Varna of the person performing the rite |
| `performer.veda` | DEFAULT | tradition | — | Veda (shakha) of the family |
| `performer.wife_is_pregnant` | DROP | performer_state | — | The performer's wife is pregnant |
| `period.holashtaka` | AUTO | sky | — | It is holashtaka (eight days before Holi) |
| `planet.jupiter_asta` | AUTO | sky | — | Jupiter is set (asta) |
| `planet.jupiter_or_venus_asta` | AUTO | sky | — | Jupiter or Venus is set (asta) |
| `planet.jupiter_or_venus_asta_bala_vrddha` | AUTO | sky | — | Jupiter or Venus is set, newly risen or about to set |
| `planet.jupiter_or_venus_bala_vrddha` | AUTO | sky | — | Jupiter or Venus is newly risen or about to set |
| `planet.jupiter_vakra_or_aticara` | AUTO | sky | — | Jupiter is retrograde or in fast motion |
| `planet.jupiter_vrddha` | AUTO | sky | — | Jupiter is about to set |
| `planet.mars_asta` | AUTO | sky | — | Mars is set (asta) |
| `planet.mars_venus_or_mercury_vakra_or_asta` | AUTO | sky | — | Mars, Venus or Mercury is retrograde or set |
| `planet.mercury_asta` | AUTO | sky | — | Mercury is set (asta) |
| `planet.moon_or_venus_asta` | AUTO | sky | — | The Moon or Venus is set (asta) |
| `planet.vara_lord_in_lagna` | AUTO | sky | — | The weekday's lord is in the lagna |
| `planet.venus_asta` | AUTO | sky | — | Venus is set (asta) |
| `planet.venus_bala_vrddha` | AUTO | sky | — | Venus is newly risen or about to set |
| `planet.venus_bala_vrddha_or_asta` | AUTO | sky | — | Venus is set, newly risen or about to set |
| `planet.venus_rises_this_day` | AUTO | sky | — | Venus rises on this day |
| `pm` | GENUINE | asked | pregnancy | Month of pregnancy |
| `pmc` | AUTO | derived | — | Month of pregnancy (from conception) |
| `pmo` | AUTO | derived | — | Month of pregnancy (odd count) |
| `pms` | AUTO | derived | — | Month of pregnancy (solar) |
| `portent.fire_earthquake` | DROP | omens | — | A fire or earthquake has occurred |
| `portent.meteor_earthquake_fire` | DROP | omens | — | A meteor, earthquake or fire has occurred |
| `portents.present` | DROP | omens | — | There are portents |
| `pratikula.active` | GENUINE | asked | death | A recent death in the family (pratikula) applies |
| `pratikula.months_since_death` | AUTO | derived | — | Months since the death |
| `pratikula.relation` | GENUINE | asked | death | Who died |
| `pratikula.ritus_since_death` | AUTO | derived | — | Seasons (ritus) since the death |
| `pratikula.years_since_death` | AUTO | derived | — | Years since the death |
| `pratishtha.is_reinstallation` | DEFAULT | combined_rite | — | It is a re-installation |
| `pregnancy.delivered` | GENUINE | asked | pregnancy | The child has been born |
| `pregnancy.evident` | GENUINE | asked | pregnancy | The pregnancy is evident |
| `pregnancy.is_first` | GENUINE | asked | pregnancy | This is the first pregnancy |
| `pregnancy.known` | GENUINE | asked | pregnancy | The pregnancy is known |
| `pregnancy.quickened` | GENUINE | asked | pregnancy | The child has quickened (moved) |
| `pregnancy.quickening_occurred` | GENUINE | asked | pregnancy | The child has quickened (moved) |
| `region.ganga_godavari_band` | AUTO | place | — | The place lies between the Ganga and Godavari |
| `region.godavari_bhagirathi_band` | AUTO | place | — | The place lies between the Godavari and Bhagirathi |
| `region.name` | AUTO | place | — | Region |
| `region.north_bhagirathi_or_south_godavari` | AUTO | place | — | The place lies north of the Bhagirathi or south of the Godavari |
| `return.is_royal_victory` | DROP | performer_state | — | A king returning in victory |
| `rite` | DEFAULT | rite | — | Which part of the rite |
| `rite.with_simanta` | DEFAULT | combined_rite | — | Done together with simantonnayana |
| `rite.with_upanayana` | DEFAULT | combined_rite | — | Done together with the thread ceremony |
| `sankranti.nadis_distance` | AUTO | sky | — | Nadis from the Sun's sign change |
| `scope.actor` | DROP | performer_state | — | Who travels |
| `season.herbs_appeared` | AUTO | sky | — | The herbs have appeared (start of the rains) |
| `season.start_of_rains` | AUTO | sky | — | It is the start of the rains |
| `shaving.occasion` | DROP | procedure | — | Reason for the shave |
| `sky.stars_fading` | AUTO | sky | — | The stars are fading (dawn) |
| `sowing.kind` | DEFAULT | rite | — | Sowing |
| `student.veda_study_finished` | DEFAULT | combined_rite | — | The student has finished Veda study |
| `subject.is_eldest_child` | DROP | eldest | — | The person is the eldest child |
| `subject.is_first_born` | DROP | eldest | — | The person is the first-born child |
| `subject.sex` | AUTO | derived | — | The child is |
| `subject.year_ordinal_from_birth` | AUTO | derived | — | Year of life of the person, from birth |
| `subject.year_ordinal_from_conception` | AUTO | derived | — | Year of life of the person, from conception |
| `sun.has_risen` | AUTO | sky | — | The Sun has risen |
| `sun.shines_on_great_tree_tops` | AUTO | sky | — | The Sun shines on the tops of great trees |
| `tithi.is_kshaya` | AUTO | sky | — | The tithi is a kshaya (lost) tithi |
| `tithi.touches_three_days` | AUTO | sky | — | The tithi touches three days |
| `trade.side` | DEFAULT | rite | — | You are |
| `travel.is_long_journey` | DEFAULT | journey | — | It is a long journey |
| `travel.kind` | DEFAULT | ritual_knowledge | — | Kind of journey |
| `travel.over_one_gavyuti` | DEFAULT | journey | — | The journey is longer than one gavyuti (about 3 km) |
| `travel.same_day_return` | DEFAULT | journey | — | Returning home the same day |
| `tree.kind` | DEFAULT | rite | — | Kind of tree |
| `upakarma.is_first` | DEFAULT | combined_rite | — | It is the first upakarma |
| `upanayana.done` | AUTO | derived | — | The thread ceremony has been done |
| `upanayana.is_overdue` | AUTO | derived | — | The thread ceremony is overdue |
| `upanayana.one_year_elapsed` | AUTO | derived | — | A year has passed since the thread ceremony |
| `upanayana.six_months_elapsed` | AUTO | derived | — | Six months have passed since the thread ceremony |
| `venus.in_own_friend_or_exaltation_sign` | AUTO | sky | — | Venus is in its own, a friend's or its exaltation sign |
| `venus.relative_position` | AUTO | sky | — | Where Venus stands for the journey |
| `venus.visible_side` | AUTO | sky | — | Side where Venus is seen |
| `wearer.is_child` | DROP | procedure | — | The one who wears it is a child |
| `wearer.sex` | AUTO | derived | — | The one who wears it is |
| `weather.windy` | DROP | omens | — | It is windy |
| `well.location` | DROP | procedure | — | Where the well is |
| `wife.bathed_after_menses` | DEFAULT | ritual_knowledge | — | The wife has bathed after her period |
| `wife.in_rtukala` | DEFAULT | ritual_knowledge | — | The wife is in her fertile season (ritukala) |
| `wife.is_menstruating` | DEFAULT | ritual_knowledge | — | The wife is menstruating |
| `wife.rtumati_flow_stopped` | DEFAULT | ritual_knowledge | — | The wife's monthly flow has stopped |
| `wish.avoid_daughter` | DROP | wish | — | Wish: to avoid a daughter |
| `wish.daughter` | DROP | wish | — | A daughter is wished for |
| `wish.daughter_dear_to_husband` | DROP | wish | — | Wish: the daughter dear to her husband |
| `wish.kamya` | DROP | wish | — | The rite is done for a particular wish |
| `wish.learning` | DROP | wish | — | Wish: learning (Vedic study) |
| `wish.son` | DROP | wish | — | A son is wished for |
| `yajna.type` | DEFAULT | rite | — | Kind of sacrifice |

