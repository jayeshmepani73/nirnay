extension IastToPlainEnglish on String {
  /// Converts an IAST transliteration to a plain‑English (lossy) form.
  ///
  /// By default the final inherent 'a' is dropped (e.g. "vrata" → "vrat").
  /// Set [dropFinalA] to `false` to keep it.
  String toPlainEnglishFromIast({bool dropFinalA = true}) {
    if (isEmpty) return '';

    var text = this;

    // ---------- 1. Handle multi‑character conjuncts first ----------
    const conjuncts = <String, String>{
      'jñ': 'gy',
      'Jñ': 'Gy',
      'JÑ': 'GY',
      'kṣ': 'ksh',
      'Kṣ': 'Ksh',
      'KṢ': 'KSH',
    };

    for (final entry in conjuncts.entries) {
      text = text.replaceAll(entry.key, entry.value);
    }

    // ---------- 2. Replace all remaining diacritic characters ----------
    const replacements = <String, String>{
      // Vowels
      'ā': 'a', 'Ā': 'A',
      'ī': 'i', 'Ī': 'I',
      'ū': 'u', 'Ū': 'U',
      'ṛ': 'ri', 'Ṛ': 'Ri',
      'ṝ': 'ri', 'Ṝ': 'Ri',
      'ḷ': 'li', 'Ḷ': 'Li',
      'ḹ': 'li', 'Ḹ': 'Li',
      // Nasals
      'ṅ': 'ng', 'Ṅ': 'Ng',
      'ñ': 'ny', 'Ñ': 'Ny',
      'ṇ': 'n', 'Ṇ': 'N',
      'ṃ': 'm', 'Ṃ': 'M',
      'ṁ': 'm', 'Ṁ': 'M',
      // Sibilants / aspiration
      'ś': 'sh', 'Ś': 'Sh',
      'ṣ': 'sh', 'Ṣ': 'Sh',
      'ḥ': 'h', 'Ḥ': 'H',
      // Retroflex stops
      'ṭ': 't', 'Ṭ': 'T',
      'ḍ': 'd', 'Ḍ': 'D',
      // (The consonant 'k'/'K' is already plain.)
    };

    for (final entry in replacements.entries) {
      text = text.replaceAll(entry.key, entry.value);
    }

    // ---------- 3. Drop final inherent 'a' (if requested) ----------
    if (dropFinalA && text.length > 1) {
      // Original input (before any changes) is `this`.
      final originalLastChar = this[this.length - 1];
      if (originalLastChar == 'a' && text.endsWith('a')) {
        text = text.substring(0, text.length - 1);
      } else if (originalLastChar == 'A' && text.endsWith('A')) {
        text = text.substring(0, text.length - 1);
      }
    }

    return text;
  }
}

// ---------------- Example usage ----------------
void main() {
  // With final 'a' dropped (default)
  print('Kṛṣṇa'.toPlainEnglishFromIast()); // Krishn
  print('vrata'.toPlainEnglishFromIast()); // vrat
  print('Rāma'.toPlainEnglishFromIast()); // Ram
  print('Śiva'.toPlainEnglishFromIast()); // Shiv
  print('vidyā'.toPlainEnglishFromIast()); // vidya  (ends with ā, so kept)
  print('gaṅgā'.toPlainEnglishFromIast()); // ganga  (same reason)
  print('yajña'.toPlainEnglishFromIast()); // yagya  (jñ → gy)
  print('a'.toPlainEnglishFromIast()); // a      (too short to drop)
  print('kaḥ'.toPlainEnglishFromIast()); // kah    (ends with ḥ, not a)

  // Keep the final 'a'
  print('Rāma'.toPlainEnglishFromIast(dropFinalA: false)); // Rama
}
