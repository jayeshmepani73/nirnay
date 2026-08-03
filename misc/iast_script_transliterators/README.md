# IAST / ISO-style Latin to Indic script transliterators

Standalone Dart converters:

| File | Direction | Type |
|------|-----------|------|
| `iast_to_devanagari.dart` | IAST / ISO Latin → Devanagari | Transliteration |
| `iast_to_gujarati.dart` | IAST / ISO Latin → Gujarati | Transliteration |
| `iast_to_plain_english.dart` | IAST / ISO Latin → Plain English | Transcription / anglicisation |

## Usage

```dart
import 'iast_to_devanagari.dart';
import 'iast_to_gujarati.dart';
import 'iast_to_plain_english.dart';

void main() {
  print('kṛṣṇa'.toDevanagariFromIast()); // कृष्ण
  print('kṛṣṇa'.toGujaratiFromIast());   // કૃષ્ણ
  print('Kṛṣṇa'.toPlainEnglishFromIast()); // Krishna

  // Hunterian-style English (lossy by design)
  print('Rāmacandra'.toPlainEnglishFromIast(
    options: const IastPlainEnglishOptions(
      profile: RomanizationProfile.hunterian,
    ),
  )); // Ramchandra

  // Flapped ṛ / ḷ (ड़ / ळ) only in extendedIndic — not in strict IAST
  print('ṛa'.toDevanagariFromIast(
    options: const IastToDevanagariOptions(
      profile: RomanizationProfile.extendedIndic,
    ),
  )); // ड़
}
```

## Profiles (important)

### Script converters (Devanagari / Gujarati)

| Profile | Behaviour |
|---------|-----------|
| `strictIast` (default) | Classical IAST: `ṛ`/`ḷ` are always vocalic (ऋ/ऌ). |
| `extendedIndic` | Broader ISO/Hindi: `ṛa`→ड़, `ḷa`→ळ when context says so. |

### Plain English

| Profile | Behaviour |
|---------|-----------|
| `strictIast` (default) | Diacritic fold + smart final-*a*; **no** v→w or internal schwa syncope. |
| `extendedIndic` | Flap `ṛ` before vowel → `r`, plus extended letter tolerance. |
| `hunterian` | Lossy administrative English: v→w after consonants, internal schwa syncope, visarga absorption. **Not reversible.** |

Hunterian features (`enableInternalSchwaSyncope`, `useWForVAfterConsonants`) default **off** and auto-enable only when `profile: hunterian`.

## Notes

- One-way converters (Latin → script / English). Not a multi-scheme engine like sanscript.
- Handles precomposed IAST and common NFD combining-mark forms (U+0300–U+036F).
- Vedic: common Latin accents map to udātta/anudātta (॑/॒); not a full Vedic Extensions engine.
- Gujarati uses nukta / composite fallbacks where the Gujarati block has no dedicated letter.
- Plain English is intentionally lossy (ś/ṣ→sh, schwa policies, etc.).

## Audit follow-ups already applied

See `audits/` for the source reviews. Implemented from those:

1. **strictIast no longer leaks** flap-ṛ/ḷ consonant rules (chatgpt, claude, gemini, meta).
2. **Consonant aliases** without embedded inherent `a` (`gg`, `jj`, …) so `za`→ज़ not ज़् (chatgpt).
3. **Vedic mark maps** corrected (no bogus U+0953/U+0954 pairing); U+0331/U+0329 not treated as accents (chatgpt, qwen).
4. **Stray NFD marks** dropped instead of leaking into script output (qwen).
5. **OM protection** single-pass regex (meta).
6. **Hunterian defaults** no longer pollute strictIast; broader syncope for hunterian profile (chatgpt).
7. **`marks` kept as List**, not `toSet()` (z).
8. **Gujarati Vedic** uses U+0951/U+0952 instead of raw Latin pass-through (claude, chatgpt).
