No. Not 100% lossless - and for 2 of those 5 it *can't* be lossless by definition.

Your architecture is excellent for tolerant, real-world input. But "true lossless roundtrip" is a stricter claim.

Here is the breakdown for your Devanagari / Gujarati converters:

### 1. IAST core - ~99% covered, but intentionally lossy
You cover the full Sanskrit IAST set: `ā ī ū ṛ ṝ ḷ ḹ ṃ ḥ ṅ ñ ṭ ḍ ṇ ś ṣ` etc.

Loss points:
- You `toLowerCase()` everything in `_normalizeAndLowercase`. `Rāma` -> `राम` -> `rāma`. Case is gone.
- `ḷ` ambiguity: you have `ambiguousLPolicy` and `_matchLVariant` / `_matchRVariant` which is correct, but the decision `_startsWithVowel` is heuristic. `ṛ` + vowel vs consonant is not 100% reversible.
- `independentVowels` and `vowelSigns` both map `e` and `ē` -> `ए / े` and `o` and `ō` -> `ओ / ो`. That's correct for Devanagari - the script itself doesn't distinguish them - so IAST -> Devanagari -> IAST cannot be lossless.

### 2. ISO 15919 - ~90-95% covered
You went far beyond IAST - you added:

`ṟ -> ऱ , ṉ -> ऩ , ḻ -> ऴ , q -> क़ , ġ -> ग़ , f -> फ़ , x -> ख़ , ġ, ǧ, ž, ẏ, ʔ` etc.

Loss points that break lossless:

```dart
'n': 'न',
'ŋ': 'न', // same output as n
'ƞ': 'न', // same output as n
```

ISO 15919 distinguishes dental `n`, velar `ṅ`, and `ŋ/ƞ`. You collapse them. Same for `s̱, ẕ, g̱` etc - you map to nukta forms but multiple ISO inputs map to one Devanagari output.

You also have tolerant folding in `_foldPrecomposed`:

```dart
'ç' -> 's', 'ł' -> 'l', 'ß' -> 'ss', 'þ' -> 'th'
```

That is great for noisy tolerance, but it destroys information - not lossless.

### 3. Hunterian - cannot be lossless by design
Hunterian is Government of India Romanization that *deliberately* drops distinctions: `ś ṣ s` -> `sh/s`, `ṭ t` -> `t`, `ṇ n` -> `n`, long vowels optional.

Your `iast_to_plain_english.dart` *is* Hunterian-like output, not input. Your Devanagari converter tries to help with:

```dart
acceptPlainSh, acceptPlainXAsKha, acceptWAsVa, acceptAsciiLongVowels
```

That lets you *accept* `sh` as `श` if `acceptPlainSh`, but if the input really was Hunterian `sh` you can't know if it was `ś`, `ṣ`, or `sh` conjunct. Hunterian -> Devanagari is ambiguous. So 100% lossless is impossible.

### 4. NFD / Combining Marks - ~98% covered, this is your strongest part
You did the right thing - a stable Base+Marks iterator:

```dart
_isCombiningMark(rune) => rune >= 0x0300 && rune <= 0x036F
_foldMarkedBase(base, marks)
```

You handle reordered marks: `r + ̣ + ̄` and `r + ̄ + ̣` both -> `ṝ` because you use `markSet.contains()`. Your smoke samples cover `ṝṣi / ṝṣi`, `ḹka`, `ṣ́akti`, `ā̐nanda / a̐̄nanda` etc.

Gaps:
- You only scan `0300-036F`. NFD can also produce `0951-0954` Vedic marks and `1CD0-1CFF` Vedic extensions. Those won't be grouped as marks.
- In `_normalizeAndLowercase` you still emit leftover marks via `outMarks`. That's tolerant but not clean - you'd get Devanagari + stray combining acute `॑` still as combining Latin, not converted.

### 5. Vedic Svara Marks - ~90% covered
You map:

```dart
'\u0301': '॑', '\u0300': '॒', '\u030D': '॑', '\u030E': '\u0953' etc.
```

And you have `preserveVedicAccentMarks` option.

Gaps:
- You don't handle Devanagari Vedic characters themselves `॑ ॒ ᳚ ᳛ U+0951 U+0952` as *input* - if someone passes already-Devanagari Vedic text, `_isLatinRune` will skip it.
- Gujarati version just preserves the Latin combining marks raw: `'\u0301': '\u0301'` instead of mapping to Gujarati Vedic position. So `agním` -> `અગ્નિં´` not `અગ્નિં॑`.
- Jihvāmūlīya `ᳲ` and Upadhmanīya `ᳳ` not in signs.

### Bug that breaks lossless even when it could be:

```dart
_protectOmWords
```
You iterate patterns and do:
```dart
text = text.replaceAll(pattern, _protectedOm);
result = out.toString();
```
You update `text` lowercase tracker but `result` is built from previous iteration's `result[i]`. Multiple OM words in one sentence will get corrupted.

### What you'd need for true lossless:

1. Don't `toLowerCase()` before you store case for roundtrip. Keep a side-car.
2. For ISO 15919, don't collapse `ŋ/ƞ/n` and `e/ē`. Either keep them distinct with annotation like `न[ŋ]` or declare Gujarati/Devanagari target as inherently lossy and make a separate `strict` mode that throws on ambiguous input.
3. Hunterian: mark it as explicitly out-of-scope for lossless. Accept it only with `profile == hunterian` and document as lossy.
4. NFD: normalize input to NFC first with `nfc` then run your Base+Marks parser, and include `0951-0954, 1CD0-1CFF` in `isCombiningMark`.
5. Vedic: add full table for `0951,0952,1CDA,1CDB` etc and map them for both Devanagari and Gujarati.

Your smoke list is great for tolerance testing, but it doesn't prove lossless - it only proves you don't crash. For lossless you need roundtrip tests: `devanagari -> iast -> devanagari` equals original.

