extension IastToPlainEnglish on String {
  // Ordered roughly longest-key-first; exact ordering is enforced below.
  static final Map<String, String> _replacements = <String, String>{
    // --- Multi-letter conjuncts / readable clusters (must come first) ---
    'kṣ': 'ksh', 'Kṣ': 'Ksh', 'KṢ': 'KSH', 'kṢ': 'kSH',
    'jñ': 'gy', 'Jñ': 'Gy', 'JÑ': 'GY',
    'śr': 'shr', 'Śr': 'Shr', 'ŚR': 'SHR',

    // --- Decomposed (combining-diacritic) fallbacks ---
    'r\u0323': 'ri', 'R\u0323': 'Ri', // ṛ as r + combining dot below
    'l\u0323': 'li', 'L\u0323': 'Li', // ḷ as l + combining dot below
    'm\u0307': 'm', 'M\u0307': 'M', // ṁ as m + combining dot above
    'm\u0323': 'm', 'M\u0323': 'M', // ṃ as m + combining dot below
    'n\u0307': 'ng', 'N\u0307': 'Ng', // ṅ as n + combining dot above
    'n\u0323': 'n', 'N\u0323': 'N', // ṇ as n + combining dot below
    's\u0301': 'sh', 'S\u0301': 'Sh', // ś as s + combining acute
    's\u0323': 'sh', 'S\u0323': 'Sh', // ṣ as s + combining dot below
    't\u0323': 't', 'T\u0323': 'T', // ṭ as t + combining dot below
    'd\u0323': 'd', 'D\u0323': 'D', // ḍ as d + combining dot below
    'h\u0323': 'h', 'H\u0323': 'H', // ḥ as h + combining dot below
    'a\u0304': 'a', 'A\u0304': 'A', // ā as a + combining macron
    'i\u0304': 'i', 'I\u0304': 'I', // ī as i + combining macron
    'u\u0304': 'u', 'U\u0304': 'U', // ū as u + combining macron
    'm\u0310': 'm', 'M\u0310': 'M', // candrabindu, m + combining tilde

    // --- Precomposed long vowels ---
    'ā': 'a', 'Ā': 'A',
    'ī': 'i', 'Ī': 'I',
    'ū': 'u', 'Ū': 'U',

    // --- Vocalic r / l ---
    'ṝ': 'ri', 'Ṝ': 'Ri',
    'ṛ': 'ri', 'Ṛ': 'Ri',
    'ḹ': 'li', 'Ḹ': 'Li',
    'ḷ': 'li', 'Ḷ': 'Li',

    // --- Nasals ---
    'ṅ': 'ng', 'Ṅ': 'Ng',
    'ñ': 'ny', 'Ñ': 'Ny',
    'ṇ': 'n', 'Ṇ': 'N',

    // --- Anusvara / candrabindu / visarga ---
    'ṃ': 'm', 'Ṃ': 'M',
    'ṁ': 'm', 'Ṁ': 'M',
    'ḥ': 'h', 'Ḥ': 'H',

    // --- Retroflexes ---
    'ṭ': 't', 'Ṭ': 'T',
    'ḍ': 'd', 'Ḍ': 'D',

    // --- Sibilants ---
    'ś': 'sh', 'Ś': 'Sh',
    'ṣ': 'sh', 'Ṣ': 'Sh',

    // --- Avagraha (elision mark) — usually just dropped ---
    'ʼ': '', '’': '', '\u02BC': '',
  };

  // Pre-sorted keys: longest first, so multi-char sequences (kṣ, jñ, śr, etc.)
  // are matched before their single-char components.
  static final List<String> _sortedKeys = _replacements.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length));

  /// Converts an IAST string into a readable, plain-English approximation.
  ///
  /// If [dropTrailingShortA] is true, a final *short* `a`/`A` (the
  /// inherent Sanskrit "schwa") is removed — the way it's naturally
  /// dropped in spoken/Hindi-style transliteration:
  ///   vrata -> vrat
  ///   Rāma  -> Ram   (the ā is long, becomes "a", then that final
  ///                    short-a-position "a" is dropped)
  ///   Kṛṣṇa -> Krishn
  ///
  /// A trailing long `ā`/`Ā` is NOT dropped — only a plain short `a`/`A`
  /// at the very end of the *original* IAST string triggers this.
  String toPlainEnglishFromIast({bool dropTrailingShortA = false}) {
    var text = this;

    if (dropTrailingShortA && text.isNotEmpty) {
      final last = text[text.length - 1];
      if (last == 'a' || last == 'A') {
        text = text.substring(0, text.length - 1);
      }
    }

    for (final key in _sortedKeys) {
      if (key.isEmpty) continue;
      if (text.contains(key)) {
        text = text.replaceAll(key, _replacements[key]!);
      }
    }

    return text;
  }
}

void main() {
  final words = <String>[
    'Kṛṣṇa',
    'Śiva',
    'Rāma',
    'vrata',
    'jñāna',
    'kṣetra',
    'Gaṅgā',
    'Śrīmad Bhāgavatam',
    'saṃskāra',
    'Pāṇḍava',
    'Lakṣmaṇa',
    'Hṛṣīkeśa',
  ];

  print('--- Default (keep all vowels) ---');
  for (final w in words) {
    print('$w -> ${w.toPlainEnglishFromIast()}');
  }

  print('\n--- With trailing short-a dropped ---');
  for (final w in words) {
    print('$w -> ${w.toPlainEnglishFromIast(dropTrailingShortA: true)}');
  }
}
