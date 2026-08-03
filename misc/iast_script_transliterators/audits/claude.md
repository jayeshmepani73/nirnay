Short answer: **no — not 100% lossless**, and I want to be precise about why rather than reassure you. I read `iast_to_devanagari.dart` and `iast_to_gujarati.dart` in full (I don't have a Dart runtime in this sandbox and can't pull the SDK from network — only npm/pypi/cargo/github domains are whitelisted — so this is a static read, not an executed one). Here's the honest breakdown against your five targets.

## 1. IAST — mostly solid, but one real bug
Core IAST (ā ī ū ṛ ṝ ḷ ḹ ṅ ñ ṭ ḍ ṇ ś ṣ ḥ ṃ) round-trips correctly through both scripts.

**Bug found:** Dart map literals silently keep the *last* duplicate key. In both files:
```dart
'ĕ': 'ऍ',
'ê': 'ऍ',
'ĕ': 'ऎ',   // duplicate 'ĕ' key — silently overwrites the first entry
```
and the same pattern for `'ŏ'`. So `ĕ` never actually maps to ऍ — that branch is dead code, and you've silently lost a distinction you thought you'd encoded. This isn't a corner case, it's a data-loss bug sitting in your core map. Worth grepping both files for repeated map keys generally (this is exactly the kind of thing that won't throw an error and will just quietly drop coverage).

## 2. ISO 15919 — partial
ISO 15919 diverges from IAST mainly in: `ē`/`ō` vs `e`/`o` for the long-mid vowels, `ḷ` for retroflex lateral (vs IAST's overloaded ḷ), nukta consonants (q, ḵh/x, ġ, z, ṛ, ṛh, f), and candra vowels (ĕ, ŏ, æ). Your maps do reach for these — but the ĕ/ŏ collision above means ISO 15919's candra-e distinction is broken exactly where ISO differs from IAST. That's not a peripheral miss, it's a hit on the standard's own differentiator.

## 3. Hunterian — not actually covered, and can't be under this architecture
This is the one to flag hardest. Hunterian isn't a diacritic superset of IAST — it's a **different, inherently lossy digraph convention**:
- Hunterian `ch` = च (unaspirated), `chh` = छ (aspirated) — the *opposite* assignment from your map, where `'c':'च', 'ch':'छ'` follows IAST/ISO conventions.
- Hunterian typically collapses ś/ṣ → `sh` (no distinction), and drops most retroflex/dental distinctions and vowel-length marks in casual usage.

Feed `"Chandra"` through your converter and it'll parse `ch` as छ (chha) and produce a wrong consonant, because your tokenizer is IAST-first. There's no code path here for Hunterian at all — no flag, no profile, nothing tries to disambiguate `ch` by scheme. And more fundamentally: Hunterian *itself* is not a lossless scheme (that's why Sanskritists don't use it for scholarly work) — so "100% lossless Hunterian" isn't achievable in principle, only "best-effort heuristic Hunterian," which isn't in the code at all right now.

## 4. NFD / combining marks — good engineering, one honest gap
The base+marks iterator (`_normalizeAndLowercase` → `_foldMarkedBase`) is genuinely well built: order-independent mark collection, correct precomposed folding, correct handling of things like `Kr̥ṣṇa` vs `Kṛṣṇa`. I didn't find a bug here. The mark-consumption logic (the `outMarks` loop that drops marks already absorbed into `out`) looks correct on inspection.

## 5. Vedic svara marks — only partially covered
You handle udatta/anudatta at a basic level, but with a real collision:
```dart
'\u0300': '॒',   // grave
'\u0329': '॒',   // syllabic mark below
'\u0331': '॒',   // macron below
'\u0320': '॒',   // minus sign below
```
Four distinct Latin encodings for anudatta all collapse to one output — meaning if two source texts use different Vedic-accent notation conventions (which they do — Rigvedic editions vs. Samavedic vs. general Vedic-tolerant IAST all differ here), your output can't distinguish them anymore. Same collision on the udatta side (`0301` and `030D` → same symbol).

You also don't touch the dedicated **Vedic Extensions Unicode block (U+A8E0–U+A8FF)** — the combining tone/digit marks actually used in printed Rigveda/Samaveda editions for svarita variants (independent svarita, kampa, etc.). Your coverage is "generic udatta/anudatta," not full Vedic accentuation.

**Devanagari vs. Gujarati asymmetry**: in the Gujarati file, most Vedic combining marks map to *themselves* (identity) rather than to a script-native accent sign, because Gujarati's Unicode block has no dedicated Vedic accent characters. That's not a bug exactly — there's genuinely nowhere better to put them — but it does mean the two converters aren't at parity, and raw Latin combining marks stapled onto Gujarati consonants won't render meaningfully in most fonts.

---

### Bottom line
- **IAST/ISO 15919 core**: very close, but fix the duplicate-key bug first — it's silently eating your candra-vowel coverage.
- **Hunterian**: not implemented, and can't be "100% lossless" by definition — at best you could add a Hunterian *input profile* that makes documented, lossy best-guess decisions (and flags ambiguous cases rather than guessing silently), consistent with your usual T0–T4 rigor approach elsewhere.
- **NFD**: solid, no issues found on inspection.
- **Vedic svara**: real but partial — good enough for basic udatta/anudatta tagging, not comprehensive across Vedic recension conventions.

