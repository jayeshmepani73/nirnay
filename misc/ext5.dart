extension IastToPlainEnglish on String {
  /// Converts an IAST (International Alphabet of Sanskrit Transliteration)
  /// string to plain English/Hunterian spelling.
  ///
  /// [dropSchwa] controls whether to drop the trailing 'a' at the end of words
  /// (common in modern Hindi/Indo-Aryan transliteration).
  /// E.g., if true: 'vrata' -> 'vrat', 'Śiva' -> 'Shiv'.
  /// Conjunct endings naturally retain the 'a': 'Kṛṣṇa' -> 'Krishna'.
  String toPlainEnglishFromIast({bool dropSchwa = true}) {
    if (isEmpty) return this;

    // Matches strictly alphabetic words including all IAST special characters.
    // This allows us to process word-by-word while perfectly preserving
    // spaces, punctuation, and newlines.
    final wordRegex = RegExp('[a-zA-ZāĀīĪūŪṛṚṝṜḷḶḹḸṅṄñÑṇṆṃṂṁṀḥḤṭṬḍḌśŚṣṢ]+');

    return splitMapJoin(
      wordRegex,
      onMatch: (match) {
        final word = match.group(0)!;
        return _processIastWord(word, dropSchwa);
      },
      onNonMatch: (nonMatch) => nonMatch, // Keep punctuation/spaces intact
    );
  }

  String _processIastWord(String word, bool dropSchwa) {
    var processed = word;

    // 1. SCHWA DELETION: Drop the trailing 'a' based on phonetic rules
    if (dropSchwa && processed.length > 2) {
      // Regex explained:
      // Group 1: Preceding Vowel (ensures we don't drop 'a' from words like 'sta')
      // Group 2: Optional Anusvara/Visarga (ṃ, ḥ)
      // Group 3: EXACTLY ONE consonant (can be an aspirate like 'bh', 'th', or a single char)
      // Group 4: The trailing 'a' or 'A' (Long 'ā' is deliberately excluded so 'pūjā' stays 'puja')
      final schwaRegex = RegExp(
        r'([aāiīuūṛṝḷḹeāoAĀIĪUŪṚṜḶḸEAO])([ṃṁḥṂṀḤ])?([kKgGcCjJṭṬḍḌtTdDpPbB][hH]|[kKgGcCjJṭṬḍḌtTdDpPbBñÑṅṄṇṆnNmMyYrRlLvVśŚṣṢsShH])([aA])$',
      );

      processed = processed.replaceAllMapped(schwaRegex, (m) {
        // Return everything EXCEPT the trailing 'a' (Group 4)
        return '${m.group(1)}${m.group(2) ?? ''}${m.group(3)}';
      });
    }

    // 2. APPLY REPLACEMENTS
    // The order here is highly intentional to prevent edge-case collisions.
    for (final rule in _iastToEnglishRules) {
      processed = processed.replaceAll(rule.key, rule.value);
    }

    return processed;
  }
}

/// Ordered list of transliteration rules. Order prevents overlaps
/// (e.g. mapping 'ch' before 'c', or changing nasals before replacing their anchors).
final List<MapEntry<RegExp, String>> _iastToEnglishRules = [
  // --- 1. Complex Conjuncts & Modern Nasal Assimilations ---
  MapEntry(RegExp('jñ'), 'gy'), MapEntry(RegExp('Jñ'), 'Gy'),
  MapEntry(RegExp('JÑ'), 'GY'),
  MapEntry(RegExp('kṣ'), 'ksh'), MapEntry(RegExp('Kṣ'), 'Ksh'),
  MapEntry(RegExp('KṢ'), 'KSH'),

  // ṅ before k/g sounds better as 'n' (e.g. aṅga -> anga, not angga)
  MapEntry(RegExp('ṅ(?=[kKgG])'), 'n'), MapEntry(RegExp('Ṅ(?=[kKgG])'), 'N'),
  // ñ before palatals sounds better as 'n' (e.g. pañca -> pancha, not panycha)
  MapEntry(RegExp('ñ(?=[cCjJ])'), 'n'), MapEntry(RegExp('Ñ(?=[cCjJ])'), 'N'),
  // ṃ (anusvara) before velars/palatals/dentals usually read as 'n'
  MapEntry(RegExp('[ṃṁ](?=[kKgGcCjJṭṬḍḌtTdD])'), 'n'),
  MapEntry(RegExp('[ṂṀ](?=[kKgGcCjJṭṬḍḌtTdD])'), 'N'),

  // --- 2. The C / CH Overlap ---
  // We MUST replace 'ch' to 'chh' BEFORE 'c' to 'ch' to avoid infinite overlap.
  MapEntry(RegExp('ch'), 'chh'), MapEntry(RegExp('Ch'), 'Chh'),
  MapEntry(RegExp('CH'), 'CHH'),
  MapEntry(RegExp('c'), 'ch'), MapEntry(RegExp('C'), 'Ch'),

  // --- 3. Vowels ---
  MapEntry(RegExp('ā'), 'a'), MapEntry(RegExp('Ā'), 'A'),
  MapEntry(RegExp('ī'), 'i'), MapEntry(RegExp('Ī'), 'I'),
  MapEntry(RegExp('ū'), 'u'), MapEntry(RegExp('Ū'), 'U'),
  MapEntry(RegExp('ṛ'), 'ri'), MapEntry(RegExp('Ṛ'), 'Ri'),
  MapEntry(RegExp('ṝ'), 'ri'), MapEntry(RegExp('Ṝ'), 'Ri'),
  MapEntry(RegExp('ḷ'), 'li'), MapEntry(RegExp('Ḷ'), 'Li'),
  MapEntry(RegExp('ḹ'), 'li'), MapEntry(RegExp('Ḹ'), 'Li'),

  // --- 4. Remaining Nasals ---
  MapEntry(RegExp('ṅ'), 'ng'), MapEntry(RegExp('Ṅ'), 'Ng'),
  MapEntry(RegExp('ñ'), 'ny'), MapEntry(RegExp('Ñ'), 'Ny'),
  MapEntry(RegExp('ṇ'), 'n'), MapEntry(RegExp('Ṇ'), 'N'),
  MapEntry(RegExp('ṃ'), 'm'), MapEntry(RegExp('Ṃ'), 'M'),
  MapEntry(RegExp('ṁ'), 'm'), MapEntry(RegExp('Ṁ'), 'M'),

  // --- 5. Retroflex Consonants ---
  MapEntry(RegExp('ṭ'), 't'), MapEntry(RegExp('Ṭ'), 'T'),
  MapEntry(RegExp('ḍ'), 'd'), MapEntry(RegExp('Ḍ'), 'D'),

  // --- 6. Sibilants & Visarga ---
  MapEntry(RegExp('ś'), 'sh'), MapEntry(RegExp('Ś'), 'Sh'),
  MapEntry(RegExp('ṣ'), 'sh'), MapEntry(RegExp('Ṣ'), 'Sh'),
  MapEntry(RegExp('ḥ'), 'h'), MapEntry(RegExp('Ḥ'), 'H'),
];

// ==========================================
// TEST CASES
// ==========================================
void main() {
  // 1. Schwa Deletion (Drops 'a' properly)
  print('vrata'.toPlainEnglishFromIast()); // vrat
  print('Rāma'.toPlainEnglishFromIast()); // Ram
  print('Śiva'.toPlainEnglishFromIast()); // Shiv
  print('Arjuna'.toPlainEnglishFromIast()); // Arjun

  // 2. Schwa Retention (Keeps 'a' if ending is a Conjunct cluster)
  print('Kṛṣṇa'.toPlainEnglishFromIast()); // Krishna
  print('Dharma'.toPlainEnglishFromIast()); // Dharma
  print('Tattva'.toPlainEnglishFromIast()); // Tattva
  print('Aśvattha'.toPlainEnglishFromIast()); // Ashvattha
  print('Sūrya'.toPlainEnglishFromIast()); // Surya

  // 3. Complex C/Ch overlap & Conjuncts
  print('pañcatantra'.toPlainEnglishFromIast()); // panchatantra
  print('Yajña'.toPlainEnglishFromIast()); // Yagya
  print('Cakra'.toPlainEnglishFromIast()); // Chakra
  print('Gacha'.toPlainEnglishFromIast()); // Gachha

  // 4. Checking long words & non-dropping long 'ā'
  print('pūjā'.toPlainEnglishFromIast()); // puja (Long 'ā' is never dropped)
  print('aṅkagaṇita'.toPlainEnglishFromIast()); // ankaganit

  // 5. Preserving Punctuation natively
  print('Hare Kṛṣṇa, Rāma-Rāma!'
      .toPlainEnglishFromIast()); // Hare Krishna, Ram-Ram!

  // 6. Optional Sanskrit Strict Mode (Disable Schwa Deletion)
  print('Rāma'.toPlainEnglishFromIast(dropSchwa: false)); // Rama
  print('vrata'.toPlainEnglishFromIast(dropSchwa: false)); // vrata
}
