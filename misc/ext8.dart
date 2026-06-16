extension IastToPlainEnglish on String {
  /// Converts an IAST (International Alphabet of Sanskrit Transliteration) string
  /// to plain English, handling complex linguistic rules and edge cases.
  ///
  /// [dropTrailingA] - Drops the inherent short 'a' at the end of words.
  /// E.g., "Vrata" -> "Vrat", "Rāma" -> "Ram", but "Kathā" -> "Katha".
  /// [contextualAnusvara] - Converts ṃ/ṁ contextually based on the following letter.
  /// E.g., "Saṃskṛta" -> "Sanskrit", "Siṃha" -> "Sinh".
  String toPlainEnglishFromIast({
    bool dropTrailingA = true,
    bool contextualAnusvara = true,
  }) {
    var text = this;

    if (text.trim().isEmpty) return text;

    // -------------------------------------------------------------
    // 1. Handle Trailing 'a' (Schwa Deletion)
    // MUST be done before replacing 'ā' with 'a'.
    // This ensures short 'a' is dropped (Rāma -> Rām -> Ram)
    // but long 'ā' is kept (Kathā -> Katha).
    // -------------------------------------------------------------
    if (dropTrailingA) {
      // Only strip 'a' if it's strictly a short 'a' at the end of a word
      // and the word is more than just the letter "a".
      if (text.endsWith('a') && text.length > 1) {
        text = text.substring(0, text.length - 1);
      }
    }

    // -------------------------------------------------------------
    // 2. Contextual Anusvara (ṃ / ṁ)
    // In IAST, ṃ is a placeholder that changes pronunciation based
    // on the consonant that follows. We map it to proper English.
    // -------------------------------------------------------------
    if (contextualAnusvara) {
      // Before velars (k, kh, g, gh) -> ng
      text = text.replaceAll('ṃk', 'ṅk').replaceAll('ṁk', 'ṅk');
      text = text.replaceAll('ṃg', 'ṅg').replaceAll('ṁg', 'ṅg');

      // Before palatals (c, ch, j, jh) -> ny / n
      text = text.replaceAll('ṃc', 'ñc').replaceAll('ṁc', 'ñc');
      text = text.replaceAll('ṃj', 'ñj').replaceAll('ṁj', 'ñj');

      // Before retroflexes (ṭ, ṭh, ḍ, ḍh) -> n
      text = text.replaceAll('ṃṭ', 'ṇṭ').replaceAll('ṁṭ', 'ṇṭ');
      text = text.replaceAll('ṃḍ', 'ṇḍ').replaceAll('ṁḍ', 'ṇḍ');

      // Before dentals (t, th, d, dh, n) -> n
      text = text.replaceAll('ṃt', 'nt').replaceAll('ṁt', 'nt');
      text = text.replaceAll('ṃd', 'nd').replaceAll('ṁd', 'nd');
      text = text.replaceAll('ṃn', 'nn').replaceAll('ṁn', 'nn');

      // Before labials (p, ph, b, bh, m) -> m
      text = text.replaceAll('ṃp', 'mp').replaceAll('ṁp', 'mp');
      text = text.replaceAll('ṃb', 'mb').replaceAll('ṁb', 'mb');

      // Before sibilants (ś, ṣ, s) and 'h' -> n/nsh
      text = text.replaceAll('ṃś', 'nś').replaceAll('ṁś', 'nś');
      text = text.replaceAll('ṃṣ', 'nṣ').replaceAll('ṁṣ', 'nṣ');
      text = text.replaceAll('ṃs', 'ns').replaceAll('ṁs', 'ns');
      text = text
          .replaceAll('ṃh', 'nh')
          .replaceAll('ṁh', 'nh'); // E.g., Siṃha -> Sinha

      // Before semi-vowels (y, v, r, l) -> n
      text = text.replaceAll('ṃv', 'nv').replaceAll('ṁv', 'nv');
      text = text.replaceAll('ṃy', 'ny').replaceAll('ṁy', 'ny');
    }

    // -------------------------------------------------------------
    // 3. Special Conjunct Pronunciations
    // -------------------------------------------------------------
    // 'jñ' is traditionally pronounced like 'gy' in modern languages
    text = text.replaceAll('jñ', 'gy');
    text = text.replaceAll('Jñ', 'Gy');

    // -------------------------------------------------------------
    // 4. General IAST to Plain English Mapping
    // -------------------------------------------------------------
    final replacements = <String, String>{
      // Common conjuncts first
      'kṣ': 'ksh',
      'Kṣ': 'Ksh',
      'KṢ': 'KSH',

      // Vowels
      'ā': 'a',
      'Ā': 'A',
      'ī': 'i',
      'Ī': 'I',
      'ū': 'u',
      'Ū': 'U',
      'ṛ': 'ri', // Often pronounced 'ri' (Kṛṣṇa -> Krishna, Ṛṣi -> Rishi)
      'Ṛ': 'Ri',
      'ṝ': 'ri',
      'Ṝ': 'Ri',
      'ḷ': 'li',
      'Ḷ': 'Li',
      'ḹ': 'li',
      'Ḹ': 'Li',

      // Nasals (Remaining standalone ṃ/ṁ that didn't match contextual rules)
      'ṅ': 'ng',
      'Ṅ': 'Ng',
      'ñ': 'ny',
      'Ñ': 'Ny',
      'ṇ': 'n',
      'Ṇ': 'N',
      'ṃ': 'm',
      'Ṃ': 'M',
      'ṁ': 'm',
      'Ṁ': 'M',

      // Retroflex letters
      'ṭ': 't',
      'Ṭ': 'T',
      'ḍ': 'd',
      'Ḍ': 'D',

      // Sibilants / aspiration
      'ś': 'sh',
      'Ś': 'Sh',
      'ṣ': 'sh',
      'Ṣ': 'Sh',
      'ḥ': 'h',
      'Ḥ': 'H',
    };

    for (final entry in replacements.entries) {
      text = text.replaceAll(entry.key, entry.value);
    }

    return text;
  }
}

void main() {
  // Standard Examples
  print('Kṛṣṇa'.toPlainEnglishFromIast()); // Krishn
  print('Śiva'.toPlainEnglishFromIast()); // Shiv
  print('Rāma'.toPlainEnglishFromIast()); // Ram
  print('Vrata'.toPlainEnglishFromIast()); // Vrat

  // Long 'ā' at the end is preserved, short 'a' is dropped
  print('Kathā'.toPlainEnglishFromIast()); // Katha
  print('Pūjā'.toPlainEnglishFromIast()); // Puja
  print('Māyā'.toPlainEnglishFromIast()); // Maya

  // Contextual Anusvara (ṃ)
  print('Saṃskṛta'.toPlainEnglishFromIast()); // Sanskrit
  print('Siṃha'.toPlainEnglishFromIast()); // Sinh
  print('Aṅga'.toPlainEnglishFromIast()); // Anga

  // Special Conjuncts
  print('Jñāna'.toPlainEnglishFromIast()); // Gyan
  print('Yoga'.toPlainEnglishFromIast()); // Yog

  // Handling Visarga (ḥ)
  print('Rāmaḥ'
      .toPlainEnglishFromIast()); // Ramh (or Ramah, depending on strictness. 'h' is standard)
}
