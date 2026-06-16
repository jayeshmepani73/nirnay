extension IastToPlainEnglish on String {
  /// Converts IAST (International Alphabet of Sanskrit Transliteration)
  /// to a simplified plain English / common Roman spelling.
  ///
  /// Handles diacritics, common conjuncts, and has an option to remove
  /// trailing short 'a' (e.g. vrata → vrat, rāma → ram).
  ///
  /// This is a lossy conversion optimized for readability in English context.
  String toPlainEnglishFromIast({bool removeTrailingA = false}) {
    var text = this;

    // Comprehensive replacement map - ordered from longest/most specific to shortest
    final replacements = <String, String>{
      // Common conjuncts and digraphs first (order matters)
      'kṣ': 'ksh',
      'Kṣ': 'Ksh',
      'KṢ': 'KSH',
      'jñ': 'gy', // or 'jn' - gy is common in many words like jñāna → gyan
      'Jñ': 'Gy',
      'JÑ': 'GY',
      'ñj': 'nj',
      'śr': 'shr',
      'Śr': 'Shr',
      'ṣṭ': 'sht',
      'Ṣṭ': 'Sht',

      // Vowels with diacritics
      'ā': 'a',
      'Ā': 'A',
      'ī': 'i',
      'Ī': 'I',
      'ū': 'u',
      'Ū': 'U',
      'ṛ': 'ri',
      'Ṛ': 'Ri',
      'ṝ': 'ri',
      'Ṝ': 'Ri',
      'ḷ': 'li',
      'Ḷ': 'Li',
      'ḹ': 'li',
      'Ḹ': 'Li',

      // Diphthongs (keep as is or simplify)
      'ai': 'ai',
      'au': 'au',
      // 'e' and 'o' are usually kept as is

      // Nasals / Anusvara / Visarga
      'ṅ': 'ng',
      'Ṅ': 'Ng',
      'ñ': 'ny',
      'Ñ': 'Ny',
      'ṇ': 'n',
      'Ṇ': 'N',
      'ṃ': 'm', // or 'n' depending on context - m is common simplification
      'Ṃ': 'M',
      'ṁ': 'm',
      'Ṁ': 'M',
      'ḥ': 'h',
      'Ḥ': 'H',

      // Retroflex / special consonants
      'ṭ': 't',
      'Ṭ': 'T',
      'ḍ': 'd',
      'Ḍ': 'D',
      'ṭh': 'th',
      'Ṭh': 'Th',
      'ḍh': 'dh',
      'Ḍh': 'Dh',

      // Sibilants
      'ś': 'sh',
      'Ś': 'Sh',
      'ṣ': 'sh',
      'Ṣ': 'Sh',

      // Single letters (fallback)
      'ṭ': 't',
      'Ṭ': 'T',
      'ḍ': 'd',
      'Ḍ': 'D',
      'ṇ': 'n',
      'Ṇ': 'N',
    };

    // Apply replacements in order
    for (final entry in replacements.entries) {
      text = text.replaceAll(entry.key, entry.value);
    }

    // Additional common cleanups / phonetic adjustments
    text = text
            // Handle remaining common patterns
            .replaceAll('ch', 'ch') // already fine
            .replaceAll('c', 'ch') // c in IAST is often "ch" sound in English
            .replaceAll('C', 'Ch')
        // Visarga sometimes becomes 'h' or dropped - already handled
        // Anusvara before consonants often 'n' - but m is a good default
        ;

    // Optional: Remove trailing short 'a' (very common in modern/Hindi usage)
    if (removeTrailingA && text.toLowerCase().endsWith('a')) {
      // Avoid removing if the word is too short (e.g. "a", "ma")
      if (text.length > 3) {
        text = text.substring(0, text.length - 1);
      }
    }

    return text;
  }
}

void main() {
  // Test cases
  print('Kṛṣṇa'.toPlainEnglishFromIast()); // Krishna
  print('Kṛṣṇa'.toPlainEnglishFromIast(removeTrailingA: true)); // Krishn

  print('Śiva'.toPlainEnglishFromIast()); // Shiva
  print('Rāma'.toPlainEnglishFromIast()); // Rama
  print('Rāma'.toPlainEnglishFromIast(removeTrailingA: true)); // Ram

  print('Vrata'.toPlainEnglishFromIast(removeTrailingA: true)); // Vrat
  print('Jñāna'.toPlainEnglishFromIast()); // Gyan (common spelling)
  print('Śrī'.toPlainEnglishFromIast()); // Shri
  print('Arjuna'.toPlainEnglishFromIast(removeTrailingA: true)); // Arjun
  print('Mahābhārata'
      .toPlainEnglishFromIast(removeTrailingA: true)); // Mahabharat

  // Edge cases
  print('Pārthiva'.toPlainEnglishFromIast()); // Parthiva
  print('Dharma'.toPlainEnglishFromIast(removeTrailingA: true)); // Dharm
  print('Saṃskṛta'.toPlainEnglishFromIast()); // Samskrita
}
