// ignore_for_file: avoid_print, curly_braces_in_flow_control_structures, require_trailing_commas

// iast_to_gujarati.dart
import 'example.dart' as ex;

//
// A comprehensive, single-file script transliterator that converts IAST
// (International Alphabet of Sanskrit Transliteration) and broader ISO 15919
// Latin text into Gujarati script.
//
// This module is designed for maximum robustness, matching the edge-case
// handling and architectural depth of the "IAST to Plain English" converter.
//
// Key Features:
//   - Exhaustive Script Support: Handles the entire Gujarati Unicode block,
//     including all Sanskrit core letters, modern regional extensions (nuktas),
//     and specialized transcription marks.
//   - Robust Diacritic Handling: Uses a stable "Base + Marks" iterator that
//     correctly processes precomposed characters (ā, ṛ, ṣ, ...) AND
//     arbitrarily ordered decomposed sequences (a + macron, r + ring below).
//   - Contextual Intelligence:
//     - Automatically resolves the ambiguity between vocalic vowels (ṛ/ḷ) and
//       flapped consonants (ṛ/ḷ) based on following phonemes.
//     - Correctly generates virama/halant for consonant clusters.
//     - Distinguishes between independent vowels and dependent vowel signs (matras).
//   - Configurable Policies:
//     - Unknown Latin handling (pass-through, bracket, or throw).
//     - Digit conversion (preserve ASCII or convert to Gujarati).
//     - Punctuation/Danda handling.
//     - Specialized "OM" symbol conversion.

/// Romanization profile.
enum RomanizationProfile {
  strictIast,
  extendedIndic,
}

/// Controls how unknown Latin characters are handled.
enum IastToGujaratiUnknownLatinPolicy {
  passThrough,
  bracket,
  throwError,
}

/// Controls how digits are handled.
enum IastToGujaratiDigitPolicy {
  preserveAscii,
  convertToScript,
}

/// Controls how punctuation is handled.
enum IastToGujaratiPunctuationPolicy {
  preserve,
  indicDanda,
}

/// Controls how the OM symbol is handled.
enum IastToGujaratiOmPolicy {
  transliterateLetters,
  useOmSign,
}

/// Controls how to resolve the ambiguity of ḷ.
enum IastToGujaratiAmbiguousLPolicy {
  context,
  preferVocalic,
  preferConsonant,
}

/// Comprehensive options for [IastToGujaratiString.toGujaratiFromIast].
class IastToGujaratiOptions {
  const IastToGujaratiOptions({
    this.profile = RomanizationProfile.strictIast,
    this.unknownLatinPolicy = IastToGujaratiUnknownLatinPolicy.passThrough,
    this.digitPolicy = IastToGujaratiDigitPolicy.preserveAscii,
    this.punctuationPolicy = IastToGujaratiPunctuationPolicy.preserve,
    this.omPolicy = IastToGujaratiOmPolicy.transliterateLetters,
    this.ambiguousLPolicy = IastToGujaratiAmbiguousLPolicy.context,
    this.acceptAsciiLongVowels = false,
    this.acceptPlainSh = true,
    this.acceptPlainXAsKha = true,
    this.acceptWAsVa = true,
    this.preserveVedicAccentMarks = true,
    this.collapseWhitespace = false,
  });

  final RomanizationProfile profile;
  final IastToGujaratiUnknownLatinPolicy unknownLatinPolicy;
  final IastToGujaratiDigitPolicy digitPolicy;
  final IastToGujaratiPunctuationPolicy punctuationPolicy;
  final IastToGujaratiOmPolicy omPolicy;
  final IastToGujaratiAmbiguousLPolicy ambiguousLPolicy;
  final bool acceptAsciiLongVowels;
  final bool acceptPlainSh;
  final bool acceptPlainXAsKha;
  final bool acceptWAsVa;
  final bool preserveVedicAccentMarks;
  final bool collapseWhitespace;
}

extension IastToGujaratiString on String {
  /// Converts IAST/ISO Latin text to Gujarati script.
  String toGujaratiFromIast({
    IastToGujaratiOptions options = const IastToGujaratiOptions(),
  }) =>
      _IastToGujaratiConverter.convert(this, options);
}

class _IastToGujaratiConverter {
  _IastToGujaratiConverter._();

  static const String virama = '્';
  static const String omSign = 'ૐ';
  static const String danda = '।';
  static const String doubleDanda = '॥';

  // --- MAPPINGS ---

  static const Map<String, String> independentVowels = {
    'a': 'અ',
    'ā': 'આ',
    'i': 'ઇ',
    'ī': 'ઈ',
    'u': 'ઉ',
    'ū': 'ઊ',
    'ṛ': 'ઋ',
    'ṝ': 'ૠ',
    'ḷ': 'ઌ',
    'ḹ': 'ૡ',
    'e': 'એ',
    'ē': 'એ',
    'ai': 'ઐ',
    'o': 'ઓ',
    'ō': 'ઓ',
    'au': 'ઔ',
    'ă': 'અ',
    'ĕ': 'ઍ',
    'ê': 'ઍ',
    'æ': 'ઍ',
    'ŏ': 'ઑ',
    'ô': 'ઑ',
    'oe': 'ઓએ',
    'ōe': 'ઓએ',
    'ooe': 'ઓએ',
    'aw': 'ઑ',
    'ue': 'ઉએ',
    'ūe': 'ઊએ',
    'uue': 'ઊએ'
  };
  static const Map<String, String> vowelSigns = {
    'a': '',
    'ā': 'ા',
    'i': 'િ',
    'ī': 'ી',
    'u': 'ુ',
    'ū': 'ૂ',
    'ṛ': 'ૃ',
    'ṝ': 'ૄ',
    'ḷ': 'ૢ',
    'ḹ': 'ૣ',
    'e': 'ે',
    'ē': 'ે',
    'ai': 'ૈ',
    'o': 'ો',
    'ō': 'ો',
    'au': 'ૌ',
    'ă': '',
    'ĕ': 'ૅ',
    'ê': 'ૅ',
    'æ': 'ૅ',
    'ŏ': 'ૉ',
    'ô': 'ૉ',
    'oe': 'ોએ',
    'ōe': 'ોએ',
    'ooe': 'ોએ',
    'aw': 'ૉ',
    'ue': 'ુએ',
    'ūe': 'ૂએ',
    'uue': 'ૂએ'
  };
  static const Map<String, String> consonants = {
    'k': 'ક',
    'kh': 'ખ',
    'g': 'ગ',
    'gh': 'ઘ',
    'ṅ': 'ઙ',
    'c': 'ચ',
    'ch': 'છ',
    'j': 'જ',
    'jh': 'ઝ',
    'ñ': 'ઞ',
    'ṭ': 'ટ',
    'ṭh': 'ઠ',
    'ḍ': 'ડ',
    'ḍh': 'ઢ',
    'ṇ': 'ણ',
    't': 'ત',
    'th': 'થ',
    'd': 'દ',
    'dh': 'ધ',
    'n': 'ન',
    'ŋ': 'ન',
    'ƞ': 'ન',
    'p': 'પ',
    'ph': 'ફ',
    'b': 'બ',
    'bh': 'ભ',
    'm': 'મ',
    'y': 'ય',
    'r': 'ર',
    'l': 'લ',
    'v': 'વ',
    'w': 'વ',
    'ś': 'શ',
    'sh': 'શ',
    'ṣ': 'ષ',
    's': 'સ',
    'h': 'હ',
    'ḫ': 'હ',
    'ḷ': 'ળ',
    'ḻ': 'ૹ',
    'ṟ': 'ર઼',
    'ṉ': 'ન઼',
    'q': 'ક઼',
    'ḵh': 'ખ઼',
    'x': 'ખ઼',
    'ġ': 'ગ઼',
    'z': 'જ઼',
    'ṛ': 'ડ઼',
    'ṛh': 'ઢ઼',
    'f': 'ફ઼',
    'ẏ': 'ય઼',
    'ž': 'ૹ',
    'zh': 'ૹ',
    'ža': 'ૹ',
    'zha': 'ૹ',
    'ǧ': 'ગ઼',
    // Full-letter aliases without embedded inherent "a" (audit: chatgpt).
    'gg': 'ગ઼',
    'jj': 'જ઼',
    'ddd': 'ડ઼',
    'ɗ': 'ડ઼',
    'bb': 'બ઼',
    'ɓ': 'બ઼',
    'ḍḍ': 'ડ઼',
    'yy': 'ય઼',
    'ʔ': 'ઽ',
    'ṯ': 'ત઼',
    'ḏ': 'દ઼',
    'ẖ': 'હ઼',
    's̱': 'સ઼',
    'ẕ': 'જ઼',
    'g̱': 'ગ઼',
    'ḵ': 'ખ઼'
  };
  static const Map<String, String> signs = {
    'm̐': 'ઁ',
    '̃': 'ઁ',
    '\u0310': 'ઁ',
    'ṃ': 'ં',
    'ṁ': 'ં',
    'ḥ': 'ઃ',
    "'": 'ઽ',
    '\u2018': 'ઽ',
    '\u2019': 'ઽ',
    '\u02BC': 'ઽ',
    // Vedic accents: Unicode allows U+0951/U+0952 with non-Devanagari
    // Brahmic scripts (audit: chatgpt/claude — stop Latin pass-through).
    '\u0301': '॑', // acute → udātta
    '\u0300': '॒', // grave → anudātta
    '\u030D': '॑',
    '\u030E': '᳚', // double vertical → double svarita
    '\u0302': '᳚', // circumflex → double svarita
    '\u0320': '॒',
    // U+0AFA–U+0AFF are Khoja Arabic-transliteration signs, not Vedic;
    // keep as identity only for passthrough of already-Gujarati text.
    '\u0AFA': '\u0AFA',
    '\u0AFB': '\u0AFB',
    '\u0AFC': '\u0AFC',
    '\u0AFD': '\u0AFD',
    '\u0AFE': '\u0AFE',
    '\u0AFF': '\u0AFF',
    '\u0B70': '૰',
    '\u0AF1': '૱'
  };
  static const Map<String, String> digits = {
    '0': '૦',
    '1': '૧',
    '2': '૨',
    '3': '૩',
    '4': '૪',
    '5': '૫',
    '6': '૬',
    '7': '૭',
    '8': '૮',
    '9': '૯'
  };

  // --- TOKENIZATION KEYS ---

  static final List<String> _vowelKeys = _sortKeys(vowelSigns.keys);
  static final List<String> _independentVowelKeys =
      _sortKeys(independentVowels.keys);
  static final List<String> _consonantKeys = _sortKeys(consonants.keys);
  static final List<String> _signKeys = _sortKeys(signs.keys);

  static List<String> _sortKeys(Iterable<String> keys) =>
      keys.toList()..sort((a, b) => b.length.compareTo(a.length));

  // --- CORE CONVERSION ---

  static String convert(String input, IastToGujaratiOptions options) {
    if (input.isEmpty) return input;

    var text = input;
    if (options.omPolicy == IastToGujaratiOmPolicy.useOmSign) {
      text = _protectOmWords(text);
    }

    final buf = StringBuffer();
    final runes = text.runes.toList();
    var i = 0;

    while (i < runes.length) {
      final rune = runes[i];

      // Handle protected OM
      if (rune == 0xE100) {
        buf.write(omSign);
        i += 1;
        continue;
      }

      if (_isLatinRune(rune)) {
        final start = i;
        i += 1;
        while (i < runes.length && _isLatinRune(runes[i])) {
          i += 1;
        }
        final token = String.fromCharCodes(runes.sublist(start, i));
        buf.write(_convertLatinWord(token, options));
        continue;
      }

      final ch = String.fromCharCode(rune);
      if (options.digitPolicy == IastToGujaratiDigitPolicy.convertToScript &&
          digits.containsKey(ch)) {
        buf.write(digits[ch]);
      } else if (options.punctuationPolicy ==
              IastToGujaratiPunctuationPolicy.indicDanda &&
          ch == '.') {
        if (i + 1 < runes.length && runes[i + 1] == 0x2E) {
          // next is also '.'
          buf.write(doubleDanda);
          i += 1;
        } else {
          buf.write(danda);
        }
      } else {
        buf.write(ch);
      }
      i += 1;
    }

    var result = buf.toString();
    if (options.collapseWhitespace) {
      result = result.replaceAll(RegExp(r'\s+'), ' ').trim();
    }
    return result;
  }

  static bool _isLatinRune(int rune) =>
      (rune >= 0x41 && rune <= 0x5A) ||
      (rune >= 0x61 && rune <= 0x7A) ||
      (rune >= 0x00C0 && rune <= 0x00FF) ||
      (rune >= 0x0100 && rune <= 0x024F) ||
      (rune >= 0x0250 && rune <= 0x02FF) ||
      (rune >= 0x1E00 && rune <= 0x1EFF) ||
      (rune >= 0x0300 && rune <= 0x036F) ||
      // Keep avagraha markers inside the Latin word token (so'ham → સોઽહમ્).
      rune == 0x27 ||
      rune == 0x2018 ||
      rune == 0x2019 ||
      rune == 0x02BC;

  static String _convertLatinWord(String word, IastToGujaratiOptions options) {
    final text = _normalizeAndLowercase(word, options);

    final out = StringBuffer();
    var i = 0;
    var pendingConsonant = false;
    final deferredAccents = <String>[];

    while (i < text.length) {
      final ch = text.substring(i, i + 1);

      if (pendingConsonant) {
        final vowel = _matchContextualVowel(text, i, options, true);
        if (vowel != null) {
          if (vowel != 'a') out.write(vowelSigns[vowel]);
          if (deferredAccents.isNotEmpty) {
            out.write(deferredAccents.join());
            deferredAccents.clear();
          }
          i += vowel.length;
          pendingConsonant = false;
          continue;
        }

        final sign = _matchKey(text, i, _signKeys);
        if (sign != null) {
          if (sign == "'" ||
              sign == '\u2018' ||
              sign == '\u2019' ||
              sign == '\u02BC') {
            if (!_isAvagrahaContext(text, i)) {
              out.write(sign);
              i += sign.length;
              pendingConsonant = false;
              continue;
            }
          }
          if (_isVedicAccent(sign)) {
            var nextIdx = i + sign.length;
            while (nextIdx < text.length) {
              final nextSign = _matchKey(text, nextIdx, _signKeys);
              if (nextSign != null && _isVedicAccent(nextSign)) {
                nextIdx += nextSign.length;
              } else {
                break;
              }
            }
            final nextVowel =
                _matchContextualVowel(text, nextIdx, options, true);
            if (nextVowel != null) {
              deferredAccents.add(_getScriptSign(sign, options));
              i += sign.length;
              continue;
            }
          }
          out.write(_getScriptSign(sign, options));
          i += sign.length;
          pendingConsonant = false;
          continue;
        }

        final nextConsonant = _matchContextualConsonant(text, i, options, true);
        if (nextConsonant != null) {
          out.write(virama);
          pendingConsonant = false;
          continue;
        }

        // Unknown combining mark after a consonant: keep inherent 'a',
        // do not insert virama, drop the stray mark (audit: qwen).
        final pendingCp = ch.runes.first;
        if (pendingCp >= 0x0300 && pendingCp <= 0x036F) {
          pendingConsonant = false;
          i += 1;
          continue;
        }

        // End of cluster
        out.write(virama);
        pendingConsonant = false;
        continue;
      }

      final sign = _matchKey(text, i, _signKeys);
      if (sign != null) {
        if (sign == "'" ||
            sign == '\u2018' ||
            sign == '\u2019' ||
            sign == '\u02BC') {
          if (!_isAvagrahaContext(text, i)) {
            out.write(sign);
            i += sign.length;
            continue;
          }
        }
        out.write(_getScriptSign(sign, options));
        i += sign.length;
        continue;
      }

      final consonant = _matchContextualConsonant(text, i, options, false);
      if (consonant != null) {
        out.write(consonants[consonant]);
        i += consonant.length;
        pendingConsonant = true;
        continue;
      }

      final vowel = _matchContextualVowel(text, i, options, false);
      if (vowel != null) {
        out.write(independentVowels[vowel]);
        i += vowel.length;
        continue;
      }

      // Drop stray NFD combining marks (audit: qwen — script leakage).
      final cp = ch.runes.first;
      if (cp >= 0x0300 && cp <= 0x036F) {
        i += 1;
        continue;
      }

      out.write(_handleUnknownLatin(ch, options));
      i += 1;
    }

    if (pendingConsonant) out.write(virama);
    return out.toString();
  }

  static String? _matchContextualVowel(String text, int i,
      IastToGujaratiOptions options, bool pendingConsonant) {
    if (i >= text.length) return null;

    final lMatch = _matchLVariant(text, i);
    if (lMatch != null) {
      if (_startsWithVowel(text, i + lMatch.length)) return null;
      if (options.profile == RomanizationProfile.strictIast) return lMatch;
      if (options.ambiguousLPolicy ==
          IastToGujaratiAmbiguousLPolicy.preferVocalic) return lMatch;
      if (options.ambiguousLPolicy ==
          IastToGujaratiAmbiguousLPolicy.preferConsonant) return null;
      if (!_startsWithVowel(text, i + lMatch.length)) return lMatch;
      return null;
    }

    final rMatch = _matchRVariant(text, i);
    if (rMatch != null) {
      if (options.profile == RomanizationProfile.strictIast) return rMatch;
      if (pendingConsonant) return rMatch;
      if (!_startsWithVowel(text, i + rMatch.length)) return rMatch;
      return null;
    }

    return _matchKey(
        text, i, pendingConsonant ? _vowelKeys : _independentVowelKeys);
  }

  static String? _matchContextualConsonant(String text, int i,
      IastToGujaratiOptions options, bool pendingConsonant) {
    if (i >= text.length) return null;

    final match = _matchKey(text, i, _consonantKeys);
    if (match == null) return null;

    if (match == 'ṛ' || match == 'ṛh') {
      if (options.profile == RomanizationProfile.strictIast) return null;
      if (!_startsWithVowel(text, i + match.length)) return null;
    }

    if (match == 'ḷ') {
      if (_startsWithVowel(text, i + 1)) return 'ḷ';
      if (options.profile == RomanizationProfile.strictIast) return null;
      if (options.ambiguousLPolicy ==
          IastToGujaratiAmbiguousLPolicy.preferConsonant) return 'ḷ';
      if (options.ambiguousLPolicy == IastToGujaratiAmbiguousLPolicy.context &&
          _startsWithVowel(text, i + 1)) return 'ḷ';
      return null;
    }

    if (match == 'x' && !options.acceptPlainXAsKha) return null;
    if (match == 'w' && !options.acceptWAsVa) return null;
    if ((match == 'sh' || match == 'zh') && !options.acceptPlainSh) return null;

    return match;
  }

  static String? _matchLVariant(String text, int i) {
    if (text.startsWith('ḹ', i)) return 'ḹ';
    if (text.startsWith('ḷ', i)) return 'ḷ';
    return null;
  }

  static String? _matchRVariant(String text, int i) {
    if (text.startsWith('ṝ', i)) return 'ṝ';
    if (text.startsWith('ṛ', i)) return 'ṛ';
    return null;
  }

  static bool _startsWithVowel(String text, int i) {
    if (i >= text.length) return false;
    return _matchKey(text, i, _vowelKeys) != null ||
        _matchKey(text, i, _independentVowelKeys) != null;
  }

  static bool _isAvagrahaContext(String text, int i) {
    if (i == 0 || i == text.length - 1) return false;

    // Skip backward over combining marks (U+0300–U+036F) to find the real base
    var prev = i - 1;
    while (prev >= 0 &&
        text.codeUnitAt(prev) >= 0x0300 &&
        text.codeUnitAt(prev) <= 0x036F) {
      prev--;
    }

    // Skip forward over combining marks after the apostrophe
    var next = i + 1;
    while (next < text.length &&
        text.codeUnitAt(next) >= 0x0300 &&
        text.codeUnitAt(next) <= 0x036F) {
      next++;
    }

    if (prev < 0 || next >= text.length) return false;
    return _isAlphabeticLatinRune(text.codeUnitAt(prev)) &&
        _isAlphabeticLatinRune(text.codeUnitAt(next));
  }

  static bool _isAlphabeticLatinRune(int rune) =>
      (rune >= 0x41 && rune <= 0x5A) ||
      (rune >= 0x61 && rune <= 0x7A) ||
      (rune >= 0x00C0 && rune <= 0x00FF) ||
      (rune >= 0x0100 && rune <= 0x024F) ||
      (rune >= 0x0250 && rune <= 0x02FF) ||
      (rune >= 0x1E00 && rune <= 0x1EFF);

  static String? _matchKey(String text, int i, List<String> keys) {
    for (final key in keys) {
      if (text.startsWith(key, i)) return key;
    }
    return null;
  }

  // --- BASE + MARKS NORMALIZATION ---

  static bool _isCombiningMark(int rune) => rune >= 0x0300 && rune <= 0x036F;

  static String _normalizeAndLowercase(
      String word, IastToGujaratiOptions options) {
    final runes = word.runes.toList();
    final buf = StringBuffer();
    var i = 0;
    while (i < runes.length) {
      final base = String.fromCharCode(runes[i]);
      i += 1;
      final marks = <int>[];

      while (i < runes.length && _isCombiningMark(runes[i])) {
        marks.add(runes[i]);
        i += 1;
      }

      buf.write(_foldMarkedBase(base, marks));
    }

    var s = buf.toString().toLowerCase();

    if (options.acceptAsciiLongVowels) {
      s = s
          .replaceAll('aa', 'ā')
          .replaceAll('ii', 'ī')
          .replaceAll('uu', 'ū')
          .replaceAll('rr', 'ṝ')
          .replaceAll('ll', 'ḹ');
    }

    return s;
  }

  static String _foldMarkedBase(String base, List<int> marks) {
    final foldedBase = _foldPrecomposed(base);
    final lower = foldedBase.toLowerCase();

    if (marks.isEmpty) return foldedBase;

    final markSet = marks;
    final hasDotBelow = markSet.contains(0x0323);
    final hasRingBelow = markSet.contains(0x0325);
    final hasDotAbove = markSet.contains(0x0307);
    final hasAcute = markSet.contains(0x0301);
    final hasNasal = markSet.contains(0x0303) || markSet.contains(0x0310);
    final hasMacron = markSet.contains(0x0304);
    final hasLineBelow = markSet.contains(0x0331) || markSet.contains(0x035F);

    String? out;

    if (lower == 'r' && (hasDotBelow || hasRingBelow)) {
      out = hasMacron ? 'ṝ' : 'ṛ';
    } else if (lower == 'l' && (hasDotBelow || hasRingBelow)) {
      out = hasMacron ? 'ḹ' : 'ḷ';
    } else if (lower == 's' && hasDotBelow) {
      out = 'ṣ';
    } else if (lower == 's' && hasAcute) {
      out = 'ś';
    } else if (lower == 't' && hasDotBelow) {
      out = 'ṭ';
    } else if (lower == 'd' && hasDotBelow) {
      out = 'ḍ';
    } else if (lower == 'n' && hasDotBelow) {
      out = 'ṇ';
    } else if (lower == 'n' && hasDotAbove) {
      out = 'ṅ';
    } else if (lower == 'n' && hasNasal) {
      out = 'ñ';
    } else if (lower == 'n' && hasLineBelow) {
      out = 'ṉ';
    } else if (lower == 't' && hasLineBelow) {
      out = 'ṯ';
    } else if (lower == 'd' && hasLineBelow) {
      out = 'ḏ';
    } else if (lower == 'h' && hasLineBelow) {
      out = 'ẖ';
    } else if (lower == 's' && hasLineBelow) {
      out = 's̱';
    } else if (lower == 'z' && hasLineBelow) {
      out = 'ẕ';
    } else if (lower == 'g' && hasLineBelow) {
      out = 'g̱';
    } else if (lower == 'm' && (hasDotBelow || hasDotAbove)) {
      out = 'ṃ';
    } else if (lower == 'h' && hasDotBelow) {
      out = 'ḥ';
    } else if (lower == 'y' && hasDotAbove) {
      out = 'ẏ';
    } else if (lower == 'g' && hasDotAbove) {
      out = 'ġ';
    } else if (lower == 'k' && hasLineBelow) {
      out = 'ḵ';
    } else if (lower == 'l' && markSet.contains(0x0324)) {
      out = 'ḻ';
    } else if (lower == 'r' && hasLineBelow) {
      out = 'ṟ';
    } else if (hasMacron) {
      if (lower == 'a')
        out = 'ā';
      else if (lower == 'i')
        out = 'ī';
      else if (lower == 'u')
        out = 'ū';
      else if (lower == 'e')
        out = 'ē';
      else if (lower == 'o') out = 'ō';
    } else if (markSet.contains(0x0306)) {
      if (lower == 'a')
        out = 'ă';
      else if (lower == 'e')
        out = 'ĕ';
      else if (lower == 'o') out = 'ŏ';
    } else if (markSet.contains(0x0302)) {
      if (lower == 'e')
        out = 'ê';
      else if (lower == 'o') out = 'ô';
    }

    final outMarks = StringBuffer();
    for (final m in marks) {
      if (m == 0x0323 &&
          (out == 'ṛ' ||
              out == 'ṝ' ||
              out == 'ḷ' ||
              out == 'ḹ' ||
              out == 'ṣ' ||
              out == 'ṭ' ||
              out == 'ḍ' ||
              out == 'ṇ' ||
              out == 'ṃ' ||
              out == 'ḥ')) continue;
      if (m == 0x0325 && (out == 'ṛ' || out == 'ṝ' || out == 'ḷ' || out == 'ḹ'))
        continue;
      if (m == 0x0304 &&
          (out == 'ṝ' ||
              out == 'ḹ' ||
              out == 'ā' ||
              out == 'ī' ||
              out == 'ū' ||
              out == 'ē' ||
              out == 'ō')) continue;
      if (m == 0x0307 && (out == 'ṅ' || out == 'ṃ' || out == 'ẏ' || out == 'ġ'))
        continue;
      if (m == 0x0303 && out == 'ñ') continue;
      if (m == 0x0331 &&
          (out == 'ṉ' ||
              out == 'ḵ' ||
              out == 'ṟ' ||
              out == 'ṯ' ||
              out == 'ḏ' ||
              out == 'ẖ' ||
              out == 's̱' ||
              out == 'ẕ' ||
              out == 'g̱')) continue;
      if (m == 0x035F && (out == 'ḵ' || out == 'g̱')) continue;
      if (m == 0x0324 && out == 'ḻ') continue;
      if (m == 0x0306 && (out == 'ă' || out == 'ĕ' || out == 'ŏ')) continue;
      if (m == 0x0302 && (out == 'ê' || out == 'ô')) continue;
      if (m == 0x0301 && out == 'ś') continue;

      outMarks.writeCharCode(m);
    }

    return (out ?? foldedBase) + outMarks.toString();
  }

  static String _foldPrecomposed(String ch) {
    switch (ch) {
      case 'á':
        return 'a\u0301';
      case 'à':
        return 'a\u0300';
      case 'â':
        return 'a';
      case 'ã':
        return 'a';
      case 'ä':
        return 'a';
      case 'å':
        return 'a';
      case 'é':
        return 'e\u0301';
      case 'è':
        return 'e\u0300';
      case 'ë':
        return 'e';
      case 'í':
        return 'i\u0301';
      case 'ì':
        return 'i\u0300';
      case 'î':
        return 'i';
      case 'ï':
        return 'i';
      case 'ó':
        return 'o\u0301';
      case 'ò':
        return 'o\u0300';
      case 'õ':
        return 'o';
      case 'ö':
        return 'o';
      case 'ø':
        return 'o';
      case 'ú':
        return 'u\u0301';
      case 'ù':
        return 'u\u0300';
      case 'û':
        return 'u';
      case 'ü':
        return 'u';
      case 'ç':
        return 's';
      case 'Ç':
        return 'S';
      case 'ł':
        return 'l';
      case 'Ł':
        return 'L';
      case 'ß':
        return 'ss';
      case 'þ':
        return 'th';
      case 'Þ':
        return 'Th';
      case 'ð':
        return 'd';
      case 'Ð':
        return 'D';
      case 'Æ':
        return 'ae';
      case 'æ':
        return 'ae';
      case 'Œ':
        return 'oe';
      case 'œ':
        return 'oe';
      case 'ź':
        return 'z';
      case 'Ź':
        return 'Z';
      default:
        return ch;
    }
  }

  static String _getScriptSign(String sign, IastToGujaratiOptions options) {
    if (!options.preserveVedicAccentMarks && _isVedicAccent(sign)) return '';
    return signs[sign] ?? sign;
  }

  static bool _isVedicAccent(String sign) =>
      sign == '\u0301' ||
      sign == '\u0300' ||
      sign == '\u030D' ||
      sign == '\u030E' ||
      sign == '\u0302' ||
      sign == '\u0320';
  // U+0331 / U+0329 excluded: ISO letter builders for ṉ/ḻ (audit: qwen).

  static String _handleUnknownLatin(String ch, IastToGujaratiOptions options) =>
      switch (options.unknownLatinPolicy) {
        IastToGujaratiUnknownLatinPolicy.passThrough => ch,
        IastToGujaratiUnknownLatinPolicy.bracket => '[$ch]',
        IastToGujaratiUnknownLatinPolicy.throwError =>
          throw FormatException('Unknown Latin token: $ch'),
      };

  // --- OM PROTECTION ---

  static const String _protectedOm = '\uE100';

  /// Single-pass OM protection (audit: meta — multi-pass index corruption).
  static String _protectOmWords(String input) {
    final re = RegExp(
      r'(?<![A-Za-z\u00C0-\u024F\u1E00-\u1EFF\u0300-\u036F])'
      '(oṃ|oṁ|oṁ|aum)'
      r'(?![A-Za-z\u00C0-\u024F\u1E00-\u1EFF\u0300-\u036F])',
      caseSensitive: false,
    );
    return input.replaceAllMapped(re, (_) => _protectedOm);
  }
}

void main() {
  ex.runGujaratiTests();
}
