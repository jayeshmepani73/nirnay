# IAST / Extended Roman Support Matrix

This file documents the current intended scope and the declared contract of
[`toPlainEnglishFromIast()`](./iast_to_plain_english.dart).

The extension accepts:

- classical Sanskrit IAST
- decomposed Unicode equivalents of IAST letters/marks
- a broad extended Indic / ISO-style Roman inventory
- some noisy Latin-side diacritic variants that appear in mixed scholarly text
- practical `x -> kh` folding by default, while preserving `q` as `q`

The extension does **not** accept raw Devanagari script input. That is out of
scope for this API.

The contract described here is enforced by
[`test/iast_support_contract_test.dart`](../test/iast_support_contract_test.dart)
and supplemented by broader behavioral tests in
[`test/iast_to_plain_english_test.dart`](../test/iast_to_plain_english_test.dart).

## Modes

### `RomanizationProfile.strictIast`

Use for classical Sanskrit transliteration.

- preserves Sanskrit interpretation of `ṛ`, `ṝ`, `ḷ`, `ḹ`
- does not reinterpret overloaded regional flap-style forms

### `RomanizationProfile.extendedIndic`

Use for broader Devanagari-equivalent Roman input.

- accepts additional ISO-style / regional Latin forms
- resolves some overloaded regional forms like `ṛa`, `ṛha` more permissively

## Additional Rendering Options

### `GlottalStopPolicy`

Controls how the glottal-stop symbol `ʔ` is rendered.

- `GlottalStopPolicy.remove` (default): `ʔāgama -> agama`
- `GlottalStopPolicy.apostrophe`: `ʔāgama -> 'agama`

## Explicitly Supported

### Core IAST vowels

| Input | Plain English |
|---|---|
| `a ā i ī u ū e ai o au` | `a a i i u u e ai o au` |
| `ṛ ṝ ḷ ḹ` | `ri ri li li` |

### Core IAST consonants / signs

| Input | Plain English |
|---|---|
| `ṅ ñ ṇ` | `n n n` |
| `ṭ ḍ` | `t d` |
| `ś ṣ` | `sh sh` |
| `ḥ` | `h` |
| `ṃ ṁ` | `m m` |

### Default practical Latin-side folds

| Input | Plain English |
|---|---|
| `x` | `kh` |
| `q` | `q` |

### Decomposed mark handling

Supported combining-mark behavior includes:

- macron
- dot below
- ring below
- dot above
- acute-on-`s`
- chandrabindu / nasalization combinations

Examples:

| Input | Plain English |
|---|---|
| `ṛ`, `r̥`, `ṝ`, `ṝ` | `ri` |
| `ḷ`, `l̥`, `ḹ`, `ḹ` | `li` |
| `ś`, `ṣ` | `sh` |
| `a̐`, `ā̐`, `a̐̄` | `a` |
| `m̐` | `m` |

### Extended Indic / ISO-style vowels

| Input | Plain English |
|---|---|
| `ĕ`, `ă`, `ê`, `ĕ` | `e`, `a`, `e`, `e` |
| `ŏ`, `ŏ` | `o`, `o` |
| `æ` | `ae` |
| `oe`, `ōe`, `ooe` | `oe`, `oe`, `ooe` |
| `aw` | `aw` |
| `ue`, `ūe`, `uue` | `ue`, `ue`, `uue` |

Upper/titlecase forms of the above are also explicitly tested where relevant.

### Extended Indic / ISO-style consonants

| Input | Plain English |
|---|---|
| `ṉ`, `ṟ`, `ḻ` | `n`, `r`, `l` |
| `ġ`, `ǧ` | `g`, `g` |
| `ž`, `ẏ` | `zh`, `y` |
| `ɗ`, `ɓ` | `d`, `b` |
| `ʔ` | removed by default; apostrophe when configured |
| `k͟ha` | `kha` |
| `x` | `kh` |
| `q` | `q` |

### Additional noisy Latin-side folds

These are tolerated to keep output plain/readable when mixed Roman text
contains unrelated diacritics or modified Latin letters:

| Input | Plain English |
|---|---|
| `ç` | `c` |
| `œ`, `Œ` | `oe`, `Oe` |
| `ø`, `Ø` | `o`, `O` |
| `ł`, `Ł` | `l`, `L` |
| `ß` | `ss` |
| `þ`, `Þ` | `th`, `Th` |
| `ð`, `Ð` | `d`, `D` |
| `ź`, `Ź`, `ż`, `Ż` | `z`, `Z`, `z`, `Z` |
| `ŋ`, `Ŋ`, `ƞ`, `Ƞ` | `n`, `N`, `n`, `N` |
| `ħ`, `Ħ`, `ḫ`, `Ḫ`, `ẖ` | `h`, `H`, `h`, `H`, `h` |
| `ṯ`, `Ṯ` | `t`, `T` |
| `ḏ`, `Ḏ` | `d`, `D` |
| `ḳ`, `Ḳ`, `ḵ`, `Ḵ` | `k`, `K`, `k`, `K` |
| `ẓ`, `Ẓ` | `z`, `Z` |
| `ṡ`, `Ṡ` | `s`, `S` |
| `ṙ`, `Ṙ` | `r`, `R` |

## Ambiguous-by-Policy

These forms are not universally interpretable across Sanskrit IAST and broader
regional Romanization:

| Input | `strictIast` | `extendedIndic` |
|---|---|---|
| `ṛa` | `ria` | `ra` |
| `ṛha` | `riha` | `rha` |

This behavior is intentional and covered by tests.

## Productive Word-Level Rules

The extension also applies word-level heuristics after letter folding:

- configurable `jñ` handling via `JnaPolicy`
- contextual anusvara assimilation
- `c -> ch` / `ch -> chh`
- smart final `a` dropping with phonotactic guards

Examples:

| Input | Plain English |
|---|---|
| `Kṛṣṇa` | `Krishna` |
| `yajña` | `yagya` |
| `mitra` | `mitra` |
| `vrata` | `vrat` |
| `cā̐da` | `chanda` |

## Explicitly Covered Within This Latin-Side Scope

The following categories were previously left as open gaps and are now covered
explicitly within the scope of this API:

- alternate multi-letter regional spellings such as `xa -> kha`, `k͟ha`, `ḫa`,
  `g̱a`, `zha`, `ōe`, `uue`, `yya`, `ddda`, `bba`
- Vedic-style / accent-mark tolerance on Latin transliteration such as
  `á`, `à`, `a̍`, `a̎`, `a̱`, `a̲`, `ṛ̀`, `ṛ́`
- a broader noisy Latin-side fallback layer for modified letters and ligatures

These are covered by explicit regression tests.

## Still Outside This API's Scope

This extension still does **not** claim:

- raw Devanagari-script parsing
- a semantically complete chanting/recitation interpretation for every Vedic or
  manuscript mark outside Latin transliteration input
- universal equivalence for every imaginable transliteration convention in the
  wild when that convention conflicts with Sanskrit IAST semantics

Those would require either a separate parser or additional mode-specific
semantics beyond the current Latin-input design.
