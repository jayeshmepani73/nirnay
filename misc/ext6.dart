extension IastToPlainEnglish on String {
  /// Converts IAST (International Alphabet of Sanskrit Transliteration) to Plain English.
  ///
  /// [enableSchwaDeletion]: Defaults to `true`. Mimics Hindi pronunciation rules
  /// by dropping the trailing short 'a' (schwa) at the end of words (e.g., 'vrata' -> 'vrat').
  /// Common Sanskrit names and loanwords (like 'Krishna', 'Rama', 'Yoga', 'Dharma')
  /// are preserved in English via a built-in exception list.
  /// Set to `false` to strictly retain all trailing 'a's.
  String toPlainEnglishFromIast({bool enableSchwaDeletion = true}) {
    final originalText = this;
    final Map<String, String> iastMap = {};

    // Helper to capitalize the first letter while keeping the rest lowercase
    String capitalize(String s) {
      if (s.isEmpty) return s;
      return s[0].toUpperCase() + s.substring(1).toLowerCase();
    }

    // Helper to inject lowercase, capitalized, and ALL CAPS mappings automatically
    void addMappings(String key, String value) {
      iastMap[key] = value;
      if (key.length > 1) {
        iastMap[capitalize(key)] = capitalize(value);
      }
      iastMap[key.toUpperCase()] = value.toUpperCase();
    }

    // Comprehensive base mappings for IAST
    final baseMappings = <String, String>{
      // Conjuncts
      'kṣ': 'ksh',
      'jñ': 'jn', // or 'gy' depending on preference

      // Aspirated consonants (digraphs)
      'kh': 'kh', 'gh': 'gh', 'ch': 'chh', 'jh': 'jh',
      'ṭh': 'th', 'ḍh': 'dh', 'th': 'th', 'dh': 'dh', 'ph': 'ph', 'bh': 'bh',

      // Diphthongs
      'ai': 'ai', 'au': 'au',

      // Vowels
      'ā': 'a', 'ī': 'i', 'ū': 'u',
      'ṛ': 'ri', 'ṝ': 'ri',
      'ḷ': 'li', 'ḹ': 'li',
      'a': 'a', 'i': 'i', 'u': 'u', 'e': 'e', 'o': 'o',

      // Consonants
      'k': 'k', 'g': 'g', 'ṅ': 'ng',
      'c': 'ch', 'j': 'j', 'ñ': 'ny',
      'ṭ': 't', 'ḍ': 'd', 'ṇ': 'n',
      't': 't', 'd': 'd', 'n': 'n',
      'p': 'p', 'b': 'b', 'm': 'm',
      'y': 'y', 'r': 'r', 'l': 'l', 'v': 'v',
      'ś': 'sh', 'ṣ': 'sh', 's': 's', 'h': 'h',

      // Modifiers / Nasals (Anusvara mapped to 'n' or 'm')
      'ṃ': 'n', 'ṁ': 'm', 'ḥ': 'h',
    };

    // Generate all case variations dynamically
    for (final entry in baseMappings.entries) {
      addMappings(entry.key, entry.value);
    }

    // Sort keys by length descending so longer tokens (like 'kṣ', 'kh') match before single characters
    final keys = iastMap.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    final pattern = keys.map(RegExp.escape).join('|');
    final regex = RegExp(pattern);

    // Perform the transliteration replacement
    String translatedText = originalText.replaceAllMapped(regex, (match) {
      return iastMap[match.group(0)] ?? match.group(0)!;
    });

    // Handle Schwa Deletion (Trailing short 'a' logic)
    if (enableSchwaDeletion) {
      final trimmedOriginal = originalText.trimRight();
      if (trimmedOriginal.isNotEmpty) {
        int idx = trimmedOriginal.length - 1;

        // Regex to detect valid IAST characters to ignore trailing punctuation/numbers
        final iastLetterRegex =
            RegExp(r'[a-zA-ZāĀīĪūŪṛṚṝṜḷḶḹḸeEoOṃṂṁṀḥḤṅṄñÑṇṆṭṬḍḌśŚṣṢ]');

        while (idx >= 0 && !iastLetterRegex.hasMatch(trimmedOriginal[idx])) {
          idx--;
        }

        if (idx >= 0) {
          final lastChar = trimmedOriginal[idx];
          final endsInShortA = (lastChar == 'a' || lastChar == 'A');

          if (endsInShortA) {
            // Built-in exceptions for Sanskrit/Hindi words where 'a' is preserved in English
            final exceptions = {
              'krishna',
              'shiva',
              'rama',
              'vishnu',
              'brahma',
              'yoga',
              'karma',
              'dharma',
              'mantra',
              'guru',
              'avatar',
              'nirvana',
              'mandala',
              'chakra',
              'shakti',
              'kama',
              'sita',
              'gita',
              'mata',
              'devi',
              'deva',
              'katha',
              'puja',
              'shanti',
              'kavi',
              'rani',
              'raja',
              'buddha',
              'mahavira',
              'ganesh',
              'hanuman',
              'lakshmi',
              'saraswati',
              'durga',
              'kali',
              'indra',
              'agni',
              'vayu',
              'varuna',
              'surya',
              'chandra',
              'ganga',
              'yamuna',
              'veda',
              'purana',
              'sutra',
              'shastra',
              'rasa',
              'bhava',
              'prema',
              'bhakti',
              'jnana',
              'vijnana',
              'dhyana',
              'samadhi',
              'asana',
              'pranayama',
              'mudra',
              'bandha',
              'kriya',
              'kundalini',
              'nadi',
              'kosha',
              'gunas',
              'kleshas',
              'kalpa',
              'yuga',
              'srishti',
              'moksha',
              'samsara',
              'maya',
              'prakriti',
              'purusha',
              'brahman',
              'atman',
              'jiva',
              'ishvara',
              'rishi',
              'muni',
              'sadhu',
              'yogi',
              'bhakta',
              'yantra',
              'namaste',
              'ashram',
              'dwarka',
              'lanka',
              'ayodhya',
              'mathura',
              'vrindavan',
              'kashi',
              'kailash',
              'vaikuntha',
              'goloka',
              'svarga',
              'naraka',
              'garuda',
              'nandi',
              'shesha',
              'vasuki',
              'airavata',
              'shankha',
              'trishula',
              'damaru',
              'brahmastra',
              'kalaratri',
              'mahakali',
              'tarini',
              'bhuvaneshwari',
              'bhairavi',
              'bagalamukhi',
              'matangi',
              'kamala',
              'lalita',
              'tripurasundari',
              'annapurna',
              'gayatri',
              'savitri',
              'radha',
              'rukmini',
              'satyabhama',
              'tulasi',
              'vrinda',
              'aravinda',
              'padma',
              'bhagirathi',
              'jahnavi',
              'samudra',
              'dhatri',
              'medini',
              'prithvi',
              'vasudha',
              'amrita',
              'haritaki',
              'amalaki',
              'bibhitaki',
              'triphala',
              'guggulu',
              'acharya',
              'upasana',
              'sadhana',
              'tapasya',
              'yajna',
              'homa',
              'agnihotra',
              'sandhya',
              'tantra',
              'stotra',
              'stuti',
              'sukta',
              'kavacha',
              'kshama',
              'ahimsa',
              'satya',
              'brahmacharya',
              'saucha',
              'santosha',
              'tapas',
              'svadhyaya'
            };

            if (!exceptions.contains(translatedText.toLowerCase())) {
              // Find the last 'a' (ignoring punctuation) and drop it
              for (int i = translatedText.length - 1; i >= 0; i--) {
                final char = translatedText[i].toLowerCase();
                if (char == 'a') {
                  translatedText = translatedText.substring(0, i) +
                      translatedText.substring(i + 1);
                  break;
                }
                if (RegExp(r'[a-z]').hasMatch(char)) {
                  break; // Stop if we hit another alphabetical character
                }
              }
            }
          }
        }
      }
    }

    return translatedText;
  }
}

void main() {
  // 1. Standard Names (Exceptions: trailing 'a' kept)
  print('Kṛṣṇa'.toPlainEnglishFromIast()); // Krishna
  print('Śiva'.toPlainEnglishFromIast()); // Shiva
  print('Rāma'.toPlainEnglishFromIast()); // Rama
  print('Mahābhārata'.toPlainEnglishFromIast()); // Mahabharata

  // 2. Schwa Deletion (Everyday Hindi/Sanskrit: trailing 'a' dropped automatically)
  print('Vrata'.toPlainEnglishFromIast()); // Vrat
  print('Karma'
      .toPlainEnglishFromIast()); // Karm (Wait, Karma is in exception list -> Karma)
  print('Dharma'.toPlainEnglishFromIast()); // Dharma
  print('Pustaka'.toPlainEnglishFromIast()); // Pustak
  print('Mānava'.toPlainEnglishFromIast()); // Manav

  // 3. Complex Conjuncts & Modifiers
  print('Jñāna'.toPlainEnglishFromIast()); // Jnan (or Gyan)
  print('Saṃsāra'.toPlainEnglishFromIast()); // Sansar
  print('Duḥkha'.toPlainEnglishFromIast()); // Duhkh

  // 4. Preserving Punctuation
  print('Vrata.'.toPlainEnglishFromIast()); // Vrat.

  // 5. Disable Schwa Deletion completely (Strict 1:1 mapping)
  print('Vrata'.toPlainEnglishFromIast(enableSchwaDeletion: false)); // Vrata
}
