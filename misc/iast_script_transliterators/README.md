# IAST / ISO-style Latin to Indic script transliterators

This package contains two standalone Dart scripts:

- `iast_to_devanagari.dart` — IAST / ISO-style Latin → Devanagari
- `iast_to_gujarati.dart` — IAST / ISO-style Latin → Gujarati

Both scripts are standalone and can be copied into `lib/` directly.

## Usage

```dart
import 'iast_to_devanagari.dart';
import 'iast_to_gujarati.dart';

void main() {
  print('kṛṣṇa'.toDevanagariFromIast()); // कृष्ण
  print('kṛṣṇa'.toGujaratiFromIast());   // કૃષ્ણ
}
```

## Notes

- These are script transliterators, not plain-English converters.
- They handle core Sanskrit IAST and broader ISO-style Indic Latin forms.
- Some global/regional ISO-style sounds have no perfect one-character equivalent in Gujarati; those use nukta or documented composite fallbacks.
- Devanagari support includes many extended vowels and nukta letters.
- Gujarati support includes Gujarati block vowels/consonants, nukta sequences, digits, signs, and OM.
