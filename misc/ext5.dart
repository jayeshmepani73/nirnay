extension IastToPlainEnglish on String {
  /// Converts an IAST (International Alphabet of Sanskrit Transliteration)
  /// string to plain English/Hunterian spelling.
  ///
  /// [dropSchwa] controls whether to drop the trailing 'a' at the end of words
  /// (common in modern Hindi/Indo-Aryan transliteration).
  /// E.g., if true: 'vrata' -> 'vrat', 'Śiva' -> 'Shiv'.
  /// Conjunct endings naturally retain the 'a': 'Kṛṣṇa' -> 'Krishna'.
  String toPlainEnglishFromIast({bool dropSchwa = true}) {
    if (this.isEmpty) return this;

    // Matches strictly alphabetic words including all IAST special characters.
    // This allows us to process word-by-word while perfectly preserving
    // spaces, punctuation, and newlines.
    final wordRegex = RegExp(r'[a-zA-ZāĀīĪūŪṛṚṝṜḷḶḹḸṅṄñÑṇṆṃṂṁṀḥḤṭṬḍḌśŚṣṢ]+');

    return this.splitMapJoin(
      wordRegex,
      onMatch: (Match match) {
        String word = match.group(0)!;
        return _processIastWord(word, dropSchwa);
      },
      onNonMatch: (String nonMatch) =>
          nonMatch, // Keep punctuation/spaces intact
    );
  }

  String _processIastWord(String word, bool dropSchwa) {
    String processed = word;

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
  MapEntry(RegExp(r'jñ'), 'gy'), MapEntry(RegExp(r'Jñ'), 'Gy'),
  MapEntry(RegExp(r'JÑ'), 'GY'),
  MapEntry(RegExp(r'kṣ'), 'ksh'), MapEntry(RegExp(r'Kṣ'), 'Ksh'),
  MapEntry(RegExp(r'KṢ'), 'KSH'),

  // ṅ before k/g sounds better as 'n' (e.g. aṅga -> anga, not angga)
  MapEntry(RegExp(r'ṅ(?=[kKgG])'), 'n'), MapEntry(RegExp(r'Ṅ(?=[kKgG])'), 'N'),
  // ñ before palatals sounds better as 'n' (e.g. pañca -> pancha, not panycha)
  MapEntry(RegExp(r'ñ(?=[cCjJ])'), 'n'), MapEntry(RegExp(r'Ñ(?=[cCjJ])'), 'N'),
  // ṃ (anusvara) before velars/palatals/dentals usually read as 'n'
  MapEntry(RegExp(r'[ṃṁ](?=[kKgGcCjJṭṬḍḌtTdD])'), 'n'),
  MapEntry(RegExp(r'[ṂṀ](?=[kKgGcCjJṭṬḍḌtTdD])'), 'N'),

  // --- 2. The C / CH Overlap ---
  // We MUST replace 'ch' to 'chh' BEFORE 'c' to 'ch' to avoid infinite overlap.
  MapEntry(RegExp(r'ch'), 'chh'), MapEntry(RegExp(r'Ch'), 'Chh'),
  MapEntry(RegExp(r'CH'), 'CHH'),
  MapEntry(RegExp(r'c'), 'ch'), MapEntry(RegExp(r'C'), 'Ch'),

  // --- 3. Vowels ---
  MapEntry(RegExp(r'ā'), 'a'), MapEntry(RegExp(r'Ā'), 'A'),
  MapEntry(RegExp(r'ī'), 'i'), MapEntry(RegExp(r'Ī'), 'I'),
  MapEntry(RegExp(r'ū'), 'u'), MapEntry(RegExp(r'Ū'), 'U'),
  MapEntry(RegExp(r'ṛ'), 'ri'), MapEntry(RegExp(r'Ṛ'), 'Ri'),
  MapEntry(RegExp(r'ṝ'), 'ri'), MapEntry(RegExp(r'Ṝ'), 'Ri'),
  MapEntry(RegExp(r'ḷ'), 'li'), MapEntry(RegExp(r'Ḷ'), 'Li'),
  MapEntry(RegExp(r'ḹ'), 'li'), MapEntry(RegExp(r'Ḹ'), 'Li'),

  // --- 4. Remaining Nasals ---
  MapEntry(RegExp(r'ṅ'), 'ng'), MapEntry(RegExp(r'Ṅ'), 'Ng'),
  MapEntry(RegExp(r'ñ'), 'ny'), MapEntry(RegExp(r'Ñ'), 'Ny'),
  MapEntry(RegExp(r'ṇ'), 'n'), MapEntry(RegExp(r'Ṇ'), 'N'),
  MapEntry(RegExp(r'ṃ'), 'm'), MapEntry(RegExp(r'Ṃ'), 'M'),
  MapEntry(RegExp(r'ṁ'), 'm'), MapEntry(RegExp(r'Ṁ'), 'M'),

  // --- 5. Retroflex Consonants ---
  MapEntry(RegExp(r'ṭ'), 't'), MapEntry(RegExp(r'Ṭ'), 'T'),
  MapEntry(RegExp(r'ḍ'), 'd'), MapEntry(RegExp(r'Ḍ'), 'D'),

  // --- 6. Sibilants & Visarga ---
  MapEntry(RegExp(r'ś'), 'sh'), MapEntry(RegExp(r'Ś'), 'Sh'),
  MapEntry(RegExp(r'ṣ'), 'sh'), MapEntry(RegExp(r'Ṣ'), 'Sh'),
  MapEntry(RegExp(r'ḥ'), 'h'), MapEntry(RegExp(r'Ḥ'), 'H'),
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
