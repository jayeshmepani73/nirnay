# Verdict: **No — not yet 100% true lossless**

The three files provide **strong practical coverage for common Sanskrit/Indic text**, but they cannot currently be certified as fully lossless or standards-complete across all five areas.

| Area                  | Current status                                                | 100% lossless? |
| --------------------- | ------------------------------------------------------------- | -------------: |
| IAST                  | Strong core coverage, but profile leakage and collisions      |         **No** |
| ISO 15919             | Broad partial inventory, not a complete implementation        |         **No** |
| Hunterian             | Heuristic plain-English conversion, intentionally destructive |         **No** |
| NFD / combining marks | Handled partially without real Unicode normalization          |         **No** |
| Vedic svara marks     | Basic subset only; some mappings are incorrect                |         **No** |

---

## 1. IAST: strong core, but not strictly lossless

Your Devanagari and Gujarati converters cover the standard Sanskrit inventory well: long vowels, vocalic `ṛ/ṝ/ḷ/ḹ`, retroflexes, anusvāra, visarga, candrabindu, avagraha and consonant clusters.  

However, several issues prevent strict IAST conformance.

### A. Case is permanently discarded

Both script converters call:

```dart
.toLowerCase()
```

Therefore these inputs become indistinguishable:

```text
Rāma
rāma
RĀMA
```

Devanagari and Gujarati do not encode letter case, so source-case recovery is impossible without side metadata. That alone prevents **source-string losslessness**.

### B. `strictIast` incorrectly applies extended-Indic ambiguity rules

In strict IAST:

* `ṛ` means vocalic r.
* `ḷ` means vocalic l.

But your contextual logic interprets them as consonants whenever a vowel follows.

For example, conceptually:

```text
ṛa  → ड़
ḷa  → ळ
```

instead of literal strict-IAST grapheme conversion:

```text
ṛa  → ऋअ
ḷa  → ऌअ
```

This happens because the consonant matcher is attempted before the vowel matcher and accepts `ṛ` or `ḷ` when followed by a vowel. The behaviour is not restricted to `extendedIndic`. 

Strict IAST and extended modern-Indic interpretations need separate, non-overlapping tables.

### C. Two advertised options are effectively dead

Your code tests:

```dart
match == 'sh'
match == 'w'
```

but neither `sh` nor `w` exists in the consonant map.

Therefore:

```dart
acceptPlainSh
acceptWAsVa
```

do not actually enable the documented input forms.

For example, `sha` is parsed approximately as:

```text
s + h + a → स्ह
```

rather than:

```text
श
```

The same defect exists in both native-script converters.  

### D. Aliases containing inherent `a` are structurally broken

Entries such as:

```dart
'za'
'gga'
'jja'
'ddda'
'ɗa'
'bba'
'ɓa'
'yya'
```

are stored in the consonant map but processed as consonant tokens. The parser subsequently appends a virama when no additional vowel follows.

Thus:

```text
za → ज़्
```

rather than the probable intended:

```text
ज़
```

These aliases must either lose the embedded `a` or be represented as complete syllable tokens.

### E. Several distinct inputs collapse to one output

Examples include:

```text
e  → ए
ē  → ए

o  → ओ
ō  → ओ

ṃ → ं
ṁ → ं
```

Some of these are acceptable semantic aliases, but once they collapse, the original source representation cannot be reconstructed. Therefore the transformation may be **semantically equivalent**, but it is not source-lossless.

---

## 2. ISO 15919: partial extended coverage, not complete ISO 15919

ISO 15919 is a formal script-specific transliteration standard for Devanagari, Gujarati and other Indic scripts. The existing 2001 edition remains current, although ISO is developing a replacement edition. ([ISO][1])

Your `extendedIndic` profile includes a large useful collection of characters, but it is not yet a complete ISO 15919 reverse transliterator.

### Main limitations

#### Profile mixing

IAST, ISO-style vocalic notation, modern Hindi flap notation, Arabic/Persian transcription and custom ASCII aliases are all placed in overlapping maps.

For example, the same `ṛ` token can mean:

* vocalic r,
* Hindi `ड़`,
* an ambiguous context-selected phoneme.

A standards-compliant implementation cannot resolve that by phonotactic guessing alone. The selected profile must determine the meaning.

#### Gujarati approximations collapse distinctions

The Gujarati converter maps several different inputs to identical or approximate sequences:

```text
oe / ōe / ooe → ઓએ
aw             → ઑ
ue             → ઉએ
ūe / uue       → ઊએ
```

Those may be useful fallbacks, but they are not reversible ISO mappings. 

#### Script repertoire and transliteration repertoire are being conflated

“Support for the entire Unicode block” and “support for ISO 15919” are separate requirements.

Unicode assigns characters to a script; ISO 15919 defines how particular script characters are represented in Latin. A map containing many Unicode letters and multiple informal aliases is not automatically an exhaustive ISO 15919 implementation.

### Result

You may accurately call this:

> **IAST plus broad extended-Indic input support**

You should not yet call it:

> **complete ISO 15919-compliant transliteration**

---

## 3. Hunterian: definitely not lossless

Your plain-English file deliberately performs transformations such as:

* removing diacritics,
* merging dental and retroflex distinctions,
* `ś` and `ṣ` → `sh`,
* anusvāra assimilation,
* `jñ` → `gy`, `jny` or `jn`,
* schwa deletion,
* `v` → `w`,
* avagraha removal,
* vowel-length collapse.

These operations are inherently many-to-one and cannot be reversed. 

For example:

```text
śa  → sha
ṣa  → sha
```

The output no longer contains enough information to decide whether the input was `śa` or `ṣa`.

### The `hunterian` profile is not independently implemented

Your `_applyRomanizationProfile` function has only this meaningful split:

```dart
if (profile == RomanizationProfile.strictIast) return word;

// Everything else follows the same path.
```

Consequently:

```text
extendedIndic
hunterian
```

use essentially the same profile preprocessing.

There is no complete Hunterian mapping table or separate language-specific Hunterian engine.

### Hunterian-like options are active outside Hunterian mode

These default to `true` for every profile:

```dart
enableInternalSchwaSyncope
useWForVAfterConsonants
```

Therefore even `strictIast` plain-English conversion can receive Hunterian-style modifications.

### Schwa syncope is only hard-coded for two fragments

The current implementation contains:

```dart
.replaceAll('machan', 'mchan')
.replaceAll('khapur', 'khpur')
```

That is not a general schwa-deletion algorithm. It handles selected examples rather than the full phonological or geographic-name system.

### Proper classification

Hunterian output should be labelled:

```text
lossyRomanization
displayRomanization
searchFriendlyRomanization
```

It must never be included under a “true lossless” guarantee.

---

## 4. NFD and combining marks: partial, not Unicode-complete

Unicode normalization is more than detecting a few combining marks. Unicode Normalization Form D requires canonical decomposition and canonical combining-mark ordering under UAX #15. ([Unicode][2])

Your implementation does not actually apply Unicode NFD or NFC. It manually recognizes:

```text
U+0300–U+036F
```

and folds a selected subset.

### Limitations

#### Only one combining-mark block is recognized

The Unicode combining-mark repertoire also includes blocks such as:

```text
U+1AB0–U+1AFF  Combining Diacritical Marks Extended
U+1DC0–U+1DFF  Combining Diacritical Marks Supplement
U+FE20–U+FE2F  Combining Half Marks
```

Your `_isCombiningMark` excludes all of them.

That may be sufficient for basic IAST, but it does not support the broader claim “arbitrary combining marks.”

#### No canonical normalization pass

A correct architecture should first perform something equivalent to:

```text
input → Unicode NFD → tokenize canonical grapheme clusters
```

Your code instead manually folds precomposed characters and then processes marks. This can behave differently for mixed precomposed-plus-combining sequences.

#### Leftover mark order is preserved rather than canonically reordered

Recognized properties use a set, but unconsumed marks are emitted in their original order. Thus canonically equivalent or visually similar sequences are not guaranteed to produce a single normalized result.

#### Devanagari nukta output is not guaranteed NFC

Your maps emit precomposed forms such as:

```text
क़ ख़ ग़ ज़ ड़ ढ़ फ़ य़
```

Unicode lists these characters as composition exclusions; their NFC representation is the base consonant followed by U+093C DEVANAGARI SIGN NUKTA. 

Therefore output normalization needs an explicit policy:

```text
preserveMappedCodePoints
emitNFC
emitNFD
```

### Verdict

You have:

> good manual support for common decomposed IAST diacritics

You do not yet have:

> complete Unicode NFD, arbitrary combining-order and normalized-output support

---

## 5. Vedic svara marks: only a small subset, with incorrect mappings

Full Unicode Vedic support spans at least:

* Devanagari Vedic marks in U+0900–U+097F,
* Devanagari Extended U+A8E0–U+A8FF,
* Vedic Extensions U+1CD0–U+1CFA.

Unicode explicitly states that Vedic tone characters occur across the Devanagari, Devanagari Extended and Vedic Extensions blocks. ([Unicode][3])

Your implementation handles only a small generic accent subset.

### A. Missing full Vedic Extensions

There is no parser or mapping model for marks including:

```text
U+1CD0–U+1CFA
U+A8E0–U+A8FF
```

These include Sāmaveda tone marks, Yajurvedic marks, specialized svarita forms, Vedic visarga variants, anusvāra variants, jihvāmūlīya and upadhmānīya. 

Characters from these blocks may pass through unchanged because they are outside the Latin run, but that is not the same as:

* recognizing them,
* validating placement,
* transliterating them,
* applying `preserveVedicAccentMarks`,
* maintaining canonical ordering.

### B. Two mappings are plainly incorrect

The Devanagari converter currently contains:

```dart
'\u030E': '\u0953',
'\u0302': '\u0954',
```

But Unicode defines:

```text
U+030E = COMBINING DOUBLE VERTICAL LINE ABOVE
U+0302 = COMBINING CIRCUMFLEX ACCENT

U+0953 = DEVANAGARI GRAVE ACCENT
U+0954 = DEVANAGARI ACUTE ACCENT
```

Therefore these pairs do not correspond. ([Unicode][4])

The appropriate generic relationships are:

```text
U+0300 grave  ↔ U+0953 legacy grave
U+0301 acute  ↔ U+0954 legacy acute
```

However, Unicode now discourages using U+0953 and U+0954 with Devanagari and recommends generic U+0300 and U+0301 for Latin transliteration instead. They have no Indic shaping properties. ([Unicode][5])

### C. Svara meanings are being collapsed

The converter maps several distinct input marks to the same output:

```text
U+0301 → U+0951
U+030D → U+0951

U+0300 → U+0952
U+0329 → U+0952
U+0331 → U+0952
U+0320 → U+0952
```

Even when these are accepted input aliases, they are not source-lossless.

### D. Gujarati Vedic handling is not correct

The Gujarati converter outputs generic Latin combining marks unchanged:

```dart
'\u0301': '\u0301',
'\u0300': '\u0300',
...
```

Unicode says U+0951 and U+0952 can also be used in Vedic texts written in scripts other than Devanagari. ([Unicode][6])

Also, Gujarati U+0AFA–U+0AFF are **not Vedic marks**. They are transliteration signs used for representing Arabic script in Gujarati by Ismaili Khoja communities. 

Therefore including them in the general `signs` map does not add Vedic coverage.

---

# What is genuinely lossless?

You need to define three different guarantees.

## 1. Source-byte lossless

```text
output can reconstruct the exact input code points,
case, normalization and aliases
```

This is impossible when converting to Devanagari/Gujarati alone. You need metadata containing the original token stream.

## 2. Transliteration-grapheme lossless

```text
every source grapheme maps uniquely to a target grapheme
and can be reversed under the same profile
```

This is achievable for a carefully restricted strict IAST or script-specific ISO profile, but not with the current ambiguous aliases and heuristic context rules.

## 3. Phonological or readable equivalence

```text
the output remains readable and approximately pronounced correctly
```

Your Hunterian/plain-English converter primarily provides this level.

---

# Minimum architecture required for a true certification

1. **Separate the profiles completely**

```dart
strictIastSanskrit
iso15919Devanagari
iso15919Gujarati
extendedInformalIndic
hunterianLossy
plainEnglishLossy
```

No contextual `ṛ/ḷ` reinterpretation should leak into `strictIastSanskrit`.

2. **Apply real Unicode normalization**

```text
NFD input
→ canonical combining-order processing
→ internal token model
→ documented NFC or NFD output
```

3. **Use a lossless intermediate representation**

Each token should retain:

```dart
sourceCodePoints
canonicalToken
profile
base
lexicalDiacritics
vedicMarks
capitalization
normalizationForm
```

4. **Implement the full Vedic Unicode inventories**

At minimum:

```text
U+0951–U+0952
U+A8E0–U+A8FF
U+1CD0–U+1CFA
```

along with ordering, valid attachment classes and cross-script behaviour.

5. **Add exhaustive round-trip conformance tests**

Required assertions:

```text
NFC(input) == NFC(reverse(convert(input)))
NFD(input) == NFD(reverse(convert(input)))
```

for every profile-supported token, every precomposed/NFD pair, multi-mark sequence, Vedic mark and consonant-vowel boundary.

## Defensible current description

> Comprehensive practical IAST and extended-Indic transliteration to Devanagari and Gujarati, with partial decomposed-diacritic handling, heuristic plain-English/Hunterian-style rendering and basic Vedic accent support.

The following claims are not yet defensible:

```text
100% lossless
complete ISO 15919
complete Hunterian
arbitrary NFD/combining marks
complete Vedic svara support
```

[1]: https://www.iso.org/standard/28333.html?utm_source=chatgpt.com "Transliteration of Devanagari and related Indic scripts into ..."
[2]: https://unicode.org/reports/tr15/?utm_source=chatgpt.com "UAX #15: Unicode Normalization Forms"
[3]: https://www.unicode.org/versions/Unicode16.0.0/core-spec/chapter-12/?utm_source=chatgpt.com "Chapter 12 – Unicode 16.0.0"
[4]: https://www.unicode.org/charts/nameslist/n_0300.html?utm_source=chatgpt.com "none"
[5]: https://www.unicode.org/versions/Unicode17.0.0/core-spec/chapter-12/?utm_source=chatgpt.com "Chapter 12 – Unicode 17.0.0"
[6]: https://unicode.org/charts/nameslist/n_0900.html?utm_source=chatgpt.com "none"
