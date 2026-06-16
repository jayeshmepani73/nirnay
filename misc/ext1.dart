// iast_plain_english.dart
//
// Pure Dart IAST/Sanskrit romanization → plain readable English.
//
// Examples:
//   Kṛṣṇa      → Krishna
//   vrata      → vrat
//   Śrī        → Shri
//   Rāma       → Ram        // with smart final-a dropping
//   candra     → chandr     // final-a dropped
//   pañcāṅga   → panchang
//   saṃskāra   → samskar
//   yajña      → yagya
//   jñāna      → gyan
//
// Note:
// "Plain English" is not one universal standard. For example,
// Rāma may be written as "Rama" in Sanskrit-style English,
// but "Ram" in Hindi/Gujarati-style common spelling.
// Use finalA: FinalAPolicy.keep if you want to preserve final "a".

enum FinalAPolicy {
  /// Never remove final "a".
  /// Rāma → Rama, vrata → vrata
  keep,

  /// Always remove final word-ending "a" after a consonant.
  /// Rāma → Ram, vrata → vrat, Kṛṣṇa → Krishn
  drop,

  /// Practical Indian-English style:
  /// vrata → vrat, Rāma → Ram, Śiva → Shiv,
  /// but keeps some natural spellings like Krishna.
  smart,
}

enum JnaPolicy {
  /// jñāna → gyan, yajña → yagya
  gya,

  /// jñāna → jnan, yajña → yajny
  jnya,

  /// jñāna → jnan, yajña → yajn
  jna,
}

class IastPlainEnglishOptions {
  const IastPlainEnglishOptions({
    this.finalA = FinalAPolicy.smart,
    this.jna = JnaPolicy.gya,
    this.convertCToCh = true,
    this.assimilateAnusvara = true,
    this.removeAvagraha = true,
    this.collapseWhitespace = false,
    this.keepFinalAForWords = const {
      // Common English spellings where removing final "a" looks bad.
      // You can pass your own set if your app wants stricter schwa deletion.
      'krishna',
      'radha',
      'durga',
      'ganga',
      'yamuna',
      'sita',
      'lakshmi',
      'saraswati',
      'parvati',
    },
  });

  final FinalAPolicy finalA;
  final JnaPolicy jna;

  /// IAST "c" sounds like English "ch".
  /// candra → chandra
  final bool convertCToCh;

  /// saṃskāra → samskara, saṃkalpa → sankalpa
  final bool assimilateAnusvara;

  /// Removes avagraha/apostrophe marks used in Sanskrit text.
  /// so'ham → soham
  final bool removeAvagraha;

  /// Converts repeated spaces/newlines into a single space.
  final bool collapseWhitespace;

  /// Used only for FinalAPolicy.smart.
  final Set<String> keepFinalAForWords;
}

extension IastToPlainEnglish on String {
  String toPlainEnglishFromIast({
    IastPlainEnglishOptions options = const IastPlainEnglishOptions(),
  }) {
    return IastPlainEnglish.convert(this, options: options);
  }
}

class IastPlainEnglish {
  IastPlainEnglish._();

  static const String _anusvara = '\uE000';
  static const String _candrabindu = '\uE001';

  static String convert(
    String input, {
    IastPlainEnglishOptions options = const IastPlainEnglishOptions(),
  }) {
    if (input.isEmpty) return input;

    var text = input;

    text = _applyPreRules(text, options);
    text = _foldIastLettersAndMarks(text);
    text = _applyPostRules(text, options);
    text = _resolveNasalTokens(text, options);

    if (options.finalA != FinalAPolicy.keep) {
      text = _applyFinalARule(text, options);
    }

    if (options.collapseWhitespace) {
      text = text.replaceAll(RegExp(r'\s+', unicode: true), ' ').trim();
    }

    return text;
  }

  static String _applyPreRules(String text, IastPlainEnglishOptions options) {
    // Common conjunct: jñ.
    // This is handled before ñ is simplified.
    switch (options.jna) {
      case JnaPolicy.gya:
        text = _replaceMany(text, const {
          'jñ': 'gy',
          'Jñ': 'Gy',
          'JÑ': 'GY',
          'jÑ': 'gy',
          'j̃': 'gy',
          'J̃': 'Gy',
        });
        break;

      case JnaPolicy.jnya:
        text = _replaceMany(text, const {
          'jñ': 'jny',
          'Jñ': 'Jny',
          'JÑ': 'JNY',
          'jÑ': 'jny',
        });
        break;

      case JnaPolicy.jna:
        text = _replaceMany(text, const {
          'jñ': 'jn',
          'Jñ': 'Jn',
          'JÑ': 'JN',
          'jÑ': 'jn',
        });
        break;
    }

    if (options.removeAvagraha) {
      text = text
          .replaceAll('ऽ', '')
          .replaceAll('’', '')
          .replaceAll('‘', '')
          .replaceAll('ʼ', '')
          .replaceAll('ʹ', '');

      // Remove normal apostrophe only when between letters.
      text = text.replaceAllMapped(
        RegExp(r"([A-Za-z])'([A-Za-z])", unicode: true),
        (m) => '${m.group(1)}${m.group(2)}',
      );
    }

    return text;
  }

  static String _applyPostRules(String text, IastPlainEnglishOptions options) {
    if (options.convertCToCh) {
      // IAST c = English ch.
      // Avoid changing existing ch.
      text = text.replaceAllMapped(
        RegExp(r'[cC](?![hH])', unicode: true),
        (m) => m.group(0) == 'C' ? 'Ch' : 'ch',
      );
    }

    // Clean some common over-literal outputs.
    text = _replaceMany(text, const {
      'Shri': 'Shri',
      'shri': 'shri',

      // ksh should stay ksh, not kssh.
      'kssh': 'ksh',
      'Kssh': 'Ksh',
      'KSSH': 'KSH',

      // Common simplification after jñ pre-rule.
      'gyan': 'gyan',
      'Gyan': 'Gyan',
    });

    return text;
  }

  static String _foldIastLettersAndMarks(String input) {
    final runes = input.runes.toList();
    final buffer = StringBuffer();

    for (var i = 0; i < runes.length; i++) {
      final base = String.fromCharCode(runes[i]);

      final marks = <int>[];
      var j = i + 1;

      while (j < runes.length && _isCombiningMark(runes[j])) {
        marks.add(runes[j]);
        j++;
      }

      if (marks.isNotEmpty) {
        buffer.write(_mapBaseWithCombiningMarks(base, marks));
        i = j - 1;
      } else {
        buffer.write(_mapPrecomposedIastChar(base));
      }
    }

    return buffer.toString();
  }

  static bool _isCombiningMark(int rune) {
    return rune >= 0x0300 && rune <= 0x036F;
  }

  static String _mapBaseWithCombiningMarks(String base, List<int> marks) {
    final lower = base.toLowerCase();

    final hasMacron = marks.contains(0x0304);
    final hasDotBelow = marks.contains(0x0323);
    final hasDotAbove = marks.contains(0x0307);
    final hasTilde = marks.contains(0x0303);
    final hasRingBelow = marks.contains(0x0325);
    final hasCandrabindu = marks.contains(0x0310);

    if (hasCandrabindu) return _candrabindu;

    if (hasDotBelow || hasRingBelow) {
      switch (lower) {
        case 'r':
          return _matchSimpleCase(base, 'ri');
        case 'l':
          return _matchSimpleCase(base, 'li');
        case 's':
          return _matchSimpleCase(base, 'sh');
        case 't':
          return _matchSimpleCase(base, 't');
        case 'd':
          return _matchSimpleCase(base, 'd');
        case 'n':
          return _matchSimpleCase(base, 'n');
        case 'm':
          return _anusvara;
        case 'h':
          return _matchSimpleCase(base, 'h');
      }
    }

    if (hasDotAbove) {
      switch (lower) {
        case 'm':
          return _anusvara;
        case 'n':
          // ṅ is usually best simplified as n:
          // aṅga → anga, saṅkalpa → sankalpa
          return _matchSimpleCase(base, 'n');
      }
    }

    if (hasTilde) {
      switch (lower) {
        case 'n':
          // pañca → pancha, añjali → anjali
          return _matchSimpleCase(base, 'n');
        case 'a':
        case 'i':
        case 'u':
        case 'e':
        case 'o':
          return _matchSimpleCase(base, lower) + 'n';
      }
    }

    if (hasMacron) {
      // For plain English, long vowels are flattened:
      // ā → a, ī → i, ū → u.
      switch (lower) {
        case 'a':
        case 'i':
        case 'u':
        case 'e':
        case 'o':
          return _matchSimpleCase(base, lower);
      }
    }

    return base;
  }

  static String _mapPrecomposedIastChar(String ch) {
    switch (ch) {
      // Long vowels
      case 'ā':
      case 'ă':
      case 'ǎ':
      case 'á':
      case 'à':
      case 'â':
      case 'ä':
        return 'a';
      case 'Ā':
      case 'Ă':
      case 'Ǎ':
      case 'Á':
      case 'À':
      case 'Â':
      case 'Ä':
        return 'A';

      case 'ī':
      case 'ĭ':
      case 'í':
      case 'ì':
      case 'î':
      case 'ï':
        return 'i';
      case 'Ī':
      case 'Ĭ':
      case 'Í':
      case 'Ì':
      case 'Î':
      case 'Ï':
        return 'I';

      case 'ū':
      case 'ŭ':
      case 'ú':
      case 'ù':
      case 'û':
      case 'ü':
        return 'u';
      case 'Ū':
      case 'Ŭ':
      case 'Ú':
      case 'Ù':
      case 'Û':
      case 'Ü':
        return 'U';

      // Vocalic vowels
      case 'ṛ':
      case 'ṝ':
      case 'r̥':
      case 'r̥̄':
        return 'ri';
      case 'Ṛ':
      case 'Ṝ':
      case 'R̥':
      case 'R̥̄':
        return 'Ri';

      case 'ḷ':
      case 'ḹ':
      case 'l̥':
      case 'l̥̄':
      case 'l̤':
      case 'l̤̄':
        return 'li';
      case 'Ḷ':
      case 'Ḹ':
      case 'L̥':
      case 'L̥̄':
      case 'L̤':
      case 'L̤̄':
        return 'Li';

      // Guttural / palatal nasals
      case 'ṅ':
      case 'Ṅ':
        return ch == 'Ṅ' ? 'N' : 'n';

      case 'ñ':
      case 'Ñ':
        return ch == 'Ñ' ? 'N' : 'n';

      // Retroflex consonants
      case 'ṭ':
        return 't';
      case 'Ṭ':
        return 'T';
      case 'ḍ':
        return 'd';
      case 'Ḍ':
        return 'D';
      case 'ṇ':
        return 'n';
      case 'Ṇ':
        return 'N';

      // Sibilants
      case 'ś':
        return 'sh';
      case 'Ś':
        return 'Sh';
      case 'ṣ':
        return 'sh';
      case 'Ṣ':
        return 'Sh';

      // Anusvara / chandrabindu / visarga
      case 'ṃ':
      case 'ṁ':
      case 'Ṃ':
      case 'Ṁ':
        return _anusvara;

      case 'm̐':
      case 'M̐':
        return _candrabindu;

      case 'ḥ':
        return 'h';
      case 'Ḥ':
        return 'H';

      // Vedic/extended signs
      case 'ẖ':
      case 'ḫ':
        return 'h';
      case 'Ẕ':
      case 'Ḫ':
        return 'H';

      case 'ḻ':
        return 'l';
      case 'Ḻ':
        return 'L';

      // Common accented e/o sometimes seen in mixed data
      case 'ē':
      case 'ĕ':
      case 'é':
      case 'è':
      case 'ê':
      case 'ë':
        return 'e';
      case 'Ē':
      case 'Ĕ':
      case 'É':
      case 'È':
      case 'Ê':
      case 'Ë':
        return 'E';

      case 'ō':
      case 'ŏ':
      case 'ó':
      case 'ò':
      case 'ô':
      case 'ö':
        return 'o';
      case 'Ō':
      case 'Ŏ':
      case 'Ó':
      case 'Ò':
      case 'Ô':
      case 'Ö':
        return 'O';

      default:
        return ch;
    }
  }

  static String _resolveNasalTokens(
    String text,
    IastPlainEnglishOptions options,
  ) {
    if (!text.contains(_anusvara) && !text.contains(_candrabindu)) {
      return text;
    }

    final runes = text.runes.toList();
    final buffer = StringBuffer();

    for (var i = 0; i < runes.length; i++) {
      final ch = String.fromCharCode(runes[i]);

      if (ch != _anusvara && ch != _candrabindu) {
        buffer.write(ch);
        continue;
      }

      if (!options.assimilateAnusvara) {
        buffer.write('m');
        continue;
      }

      final next = _nextAsciiLetter(runes, i + 1);

      if (next == null) {
        buffer.write('m');
        continue;
      }

      final n = next.toLowerCase();

      if ('kg'.contains(n)) {
        // saṃkalpa → sankalpa, saṃgha → sangha
        buffer.write('n');
      } else if ('cj'.contains(n)) {
        // saṃcāra → sanchara, saṃjaya → sanjaya
        buffer.write('n');
      } else if ('td'.contains(n)) {
        buffer.write('n');
      } else if ('pbm'.contains(n)) {
        buffer.write('m');
      } else if ('s'.contains(n)) {
        // saṃsāra → samsara, saṃskāra → samskara
        buffer.write('m');
      } else {
        buffer.write('m');
      }
    }

    return buffer.toString();
  }

  static String? _nextAsciiLetter(List<int> runes, int start) {
    for (var i = start; i < runes.length; i++) {
      final ch = String.fromCharCode(runes[i]);
      if (RegExp(r'[A-Za-z]', unicode: true).hasMatch(ch)) {
        return ch;
      }

      // Stop at word boundary.
      if (RegExp(r'\s|[.,;:!?()\[\]{}]', unicode: true).hasMatch(ch)) {
        return null;
      }
    }
    return null;
  }

  static String _applyFinalARule(
    String text,
    IastPlainEnglishOptions options,
  ) {
    return text.replaceAllMapped(
      RegExp(r"[A-Za-z]+(?:[-][A-Za-z]+)*", unicode: true),
      (match) {
        final word = match.group(0)!;
        return _dropFinalAFromWord(word, options);
      },
    );
  }

  static String _dropFinalAFromWord(
    String word,
    IastPlainEnglishOptions options,
  ) {
    if (options.finalA == FinalAPolicy.keep) return word;
    if (word.length <= 2) return word;

    final lower = word.toLowerCase();

    if (!lower.endsWith('a')) return word;

    final beforeA = lower.length >= 2 ? lower[lower.length - 2] : '';
    if (_isVowel(beforeA)) return word;

    if (options.finalA == FinalAPolicy.smart) {
      if (options.keepFinalAForWords.contains(lower)) {
        return word;
      }

      // Preserve Krishna-like endings.
      // Kṛṣṇa → Krishna, not Krishn.
      if (lower.endsWith('shna')) {
        return word;
      }

      // Preserve some soft -ya / -iya endings where dropping looks unnatural.
      // vidya can become vidy in strict mode, but usually "vidya" is preferred.
      if (lower.endsWith('ya') || lower.endsWith('iya')) {
        return word;
      }
    }

    return word.substring(0, word.length - 1);
  }

  static bool _isVowel(String ch) {
    return const {'a', 'e', 'i', 'o', 'u'}.contains(ch.toLowerCase());
  }

  static String _matchSimpleCase(String source, String replacementLower) {
    if (source.isEmpty) return replacementLower;

    final isUpper =
        source == source.toUpperCase() && source != source.toLowerCase();

    if (isUpper) {
      return replacementLower[0].toUpperCase() + replacementLower.substring(1);
    }

    return replacementLower;
  }

  static String _replaceMany(String text, Map<String, String> replacements) {
    var out = text;
    for (final entry in replacements.entries) {
      out = out.replaceAll(entry.key, entry.value);
    }
    return out;
  }
}

void main() {
  final samples = <String>[
    'Kṛṣṇa',
    'Kr̥ṣṇa', // decomposed-style input
    'vrata',
    'Śrī',
    'śrīmad-bhāgavatam',
    'Rāma',
    'Śiva',
    'candra',
    'pañcāṅga',
    'saṃskāra',
    'saṃkalpa',
    'gaṅgā',
    'yajña',
    'jñāna',
    'ṛṣi',
    'oṃ',
    "so'ham",
  ];

  for (final s in samples) {
    print('$s => ${s.toPlainEnglishFromIast()}');
  }

  print('');
  print('Keep final a mode:');
  print(
    'Rāma => ${'Rāma'.toPlainEnglishFromIast(
      options: const IastPlainEnglishOptions(finalA: FinalAPolicy.keep),
    )}',
  );
  print(
    'vrata => ${'vrata'.toPlainEnglishFromIast(
      options: const IastPlainEnglishOptions(finalA: FinalAPolicy.keep),
    )}',
  );
}
