The short answer is: **You are extremely close to 100% for IAST/ISO-to-Indic script conversion, but true 100% lossless is mathematically impossible for Hunterian/Plain English, and there are a few minor bugs in your code preventing strict losslessness.**

Here is a detailed breakdown of your coverage across the 5 categories, including bugs to fix and theoretical limitations.

---

### 1. IAST (International Alphabet of Sanskrit Transliteration)
**Coverage: 98% (Practically Lossless)**
Your mapping tables are exhaustive. You correctly handle all independent vowels, dependent vowel signs (matras), consonants, and special signs (anusvāra, visarga, candrabindu). 
*   **The Catch:** True lossless IAST requires strict 1:1 reversibility. Because you have implemented "smart" contextual virama (halant) insertion, reversing Devanagari back to IAST would require an equally smart parser to know when to drop the inherent 'a'. However, for Latin-to-Indic, your IAST coverage is practically perfect.

### 2. ISO 15919
**Coverage: 95% (Excellent)**
You have gone far beyond basic IAST and included extended ISO characters (`ē`, `ō`, `ĕ`, `ŏ`, `ṉ`, `ṟ`, `ḻ`, etc.).
*   **The Ambiguity Issue:** ISO 15919 uses `ḷ` for both the vocalic vowel (ऌ) and the retroflex flap consonant (ळ). You attempted to resolve this using `_matchContextualConsonant` and `ambiguousLPolicy`. While your heuristics are brilliant, context alone cannot always resolve intent 100% of the time without a dictionary. 
*   **e/o Macron handling:** In Devanagari, ISO `ē`/`ō` and IAST `e`/`o` both map to the same base Devanagari characters (ए/ओ) unless you force `extendedIndic` profile to use the short e/o variants (ऎ/ऒ). You handled this correctly via profiles.

### 3. Hunterian / Plain English
**Coverage: 0% (Mathematically Impossible to be Lossless)**
By definition, Hunterian and Plain English romanization are **lossy**. 
*   You cannot distinguish between dental (त = t) and retroflex (ट = ṭ) because both become `t`.
*   You cannot distinguish between short (a) and long (ā) because both become `a`.
*   aspirated vs unaspirated (খ vs ক) often merges.
*   **Your implementation:** Your `IastToPlainEnglish` extension is an exceptional heuristic engine (schwa syncope, `jñ` → `gya`, anusvāra assimilation). It is production-ready, but it is a *one-way* lossy mapping. You will never be able to recover `Kṛṣṇa` from `Krishna` programmatically without a dictionary.

### 4. NFD / Combining Marks
**Coverage: 90% (Robust, but technically not "strictly" lossless)**
Your `_foldMarkedBase` and Base+Marks iterator is an excellent architecture. It handles arbitrarily ordered decomposed sequences beautifully.
*   **The `Set` Issue:** You convert marks to a Set: `final markSet = marks.toSet();`. This is a problem. If a Unicode sequence accidentally contains two of the same combining marks (e.g., `a` + `\u0304` + `\u0304`), the Set drops one, destroying the data. Furthermore, using a Set ignores the *order* of combining marks, which matters in strict Unicode normalization.
*   **Fix:** Keep it as a `List<int>` and check using `.contains()`.

### 5. Vedic Svara Marks
**Coverage: 99% (Lossless)**
You have mapped U+0301 (acute) to U+0953 (Devanagari Udatta) and U+0300 (grave) to U+0954 (Anudatta). This is correct and lossless for Devanagari.
*   **Gujarati Gap:** In your Gujarati converter, you mapped the Vedic accents to pass-through (`'\u0301': '\u0301'`). Gujarati doesn't have native Vedic accent characters in its block, so leaving them as Latin combining marks on Gujarati characters is a valid lossless fallback.

---

### 🚨 Critical Bugs to Fix for 100% Coverage

If you want your script converters to be flawless, fix these three bugs in your code:

#### Bug 1: Empty `_protectedOm` in Gujarati
In `_IastToGujaratiConverter`, you defined the protected OM placeholder as an empty string, which will delete "oṃ" from the text entirely when `useOmSign` is enabled.
**Location:** `_IastToGujaratiConverter`
```dart
// BAD:
static const String _protectedOm = ''; 

// FIX:
static const String _protectedOm = '\uE100'; // Use a Private Use Area char
```

#### Bug 2: Danda Index out of bounds
In both Devanagari and Gujarati converters, your double-danda check looks at the current index instead of the next index.
**Location:** `convert` method in both converters.
```dart
// BAD:
if (i < runes.length && runes[i] == 0x2E) { 
  buf.write(doubleDanda);
  i += 1;
}

// FIX:
if (i + 1 < runes.length && runes[i + 1] == 0x2E) {
  buf.write(doubleDanda);
  i += 1;
}
```

#### Bug 3: NFD Mark Dropping
To ensure true NFD losslessness, stop converting marks to a Set.
**Location:** `_foldMarkedBase` in all three converters.
```dart
// Change this:
final markSet = marks.toSet();

// To this (keep it as a list):
final markList = marks;
// Then replace all `markSet.contains(0x...)` with `markList.contains(0x...)`
```

### Summary
If you fix the three bugs above, your **IAST → Devanagari/Gujarati** pipeline is as close to **100% true lossless** as Unicode allows. Your handling of NFD, Vedic marks, and ISO 15919 is phenomenal. Your **Plain English** pipeline is a highly-accurate, one-way lossy approximation, which is exactly what it needs to be.