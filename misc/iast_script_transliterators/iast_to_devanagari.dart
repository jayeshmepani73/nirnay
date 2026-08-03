// ignore_for_file: avoid_print, curly_braces_in_flow_control_structures, require_trailing_commas

// iast_to_devanagari.dart
import 'example.dart' as ex;

//
// A comprehensive, single-file script transliterator that converts IAST
// (International Alphabet of Sanskrit Transliteration) and broader ISO 15919
// Latin text into Devanagari script.
//
// This module is designed for maximum robustness, matching the edge-case
// handling and architectural depth of the "IAST to Plain English" converter.
//
// Key Features:
//   - Exhaustive Script Support: Handles the entire Devanagari Unicode block,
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
//     - Digit conversion (preserve ASCII or convert to Devanagari).
//     - Punctuation/Danda handling.
//     - Specialized "OM" symbol conversion.

/// Romanization profile.
enum RomanizationProfile {
  strictIast,
  extendedIndic,
}

/// Controls how unknown Latin characters are handled.
enum IastToDevanagariUnknownLatinPolicy {
  passThrough,
  bracket,
  throwError,
}

/// Controls how digits are handled.
enum IastToDevanagariDigitPolicy {
  preserveAscii,
  convertToScript,
}

/// Controls how punctuation is handled.
enum IastToDevanagariPunctuationPolicy {
  preserve,
  indicDanda,
}

/// Controls how the OM symbol is handled.
enum IastToDevanagariOmPolicy {
  transliterateLetters,
  useOmSign,
}

/// Controls how to resolve the ambiguity of ḷ.
enum IastToDevanagariAmbiguousLPolicy {
  context,
  preferVocalic,
  preferConsonant,
}

/// Comprehensive options for [IastToDevanagariString.toDevanagariFromIast].
class IastToDevanagariOptions {
  const IastToDevanagariOptions({
    this.profile = RomanizationProfile.strictIast,
    this.unknownLatinPolicy = IastToDevanagariUnknownLatinPolicy.passThrough,
    this.digitPolicy = IastToDevanagariDigitPolicy.preserveAscii,
    this.punctuationPolicy = IastToDevanagariPunctuationPolicy.preserve,
    this.omPolicy = IastToDevanagariOmPolicy.transliterateLetters,
    this.ambiguousLPolicy = IastToDevanagariAmbiguousLPolicy.context,
    this.acceptAsciiLongVowels = false,
    this.acceptPlainSh = true,
    this.acceptPlainXAsKha = true,
    this.acceptWAsVa = true,
    this.preserveVedicAccentMarks = true,
    this.collapseWhitespace = false,
  });

  final RomanizationProfile profile;
  final IastToDevanagariUnknownLatinPolicy unknownLatinPolicy;
  final IastToDevanagariDigitPolicy digitPolicy;
  final IastToDevanagariPunctuationPolicy punctuationPolicy;
  final IastToDevanagariOmPolicy omPolicy;
  final IastToDevanagariAmbiguousLPolicy ambiguousLPolicy;
  final bool acceptAsciiLongVowels;
  final bool acceptPlainSh;
  final bool acceptPlainXAsKha;
  final bool acceptWAsVa;
  final bool preserveVedicAccentMarks;
  final bool collapseWhitespace;
}

extension IastToDevanagariString on String {
  /// Converts IAST/ISO Latin text to Devanagari script.
  String toDevanagariFromIast({
    IastToDevanagariOptions options = const IastToDevanagariOptions(),
  }) {
    return _IastToDevanagariConverter.convert(this, options);
  }
}

class _IastToDevanagariConverter {
  _IastToDevanagariConverter._();

  static const String virama = '्';
  static const String omSign = 'ॐ';
  static const String danda = '।';
  static const String doubleDanda = '॥';

  // --- MAPPINGS ---

  static const Map<String, String> independentVowels = {
    'a': 'अ',
    'ā': 'आ',
    'i': 'इ',
    'ī': 'ई',
    'u': 'उ',
    'ū': 'ऊ',
    'ṛ': 'ऋ',
    'ṝ': 'ॠ',
    'ḷ': 'ऌ',
    'ḹ': 'ॡ',
    'e': 'ए',
    'ē': 'ए',
    'ai': 'ऐ',
    'o': 'ओ',
    'ō': 'ओ',
    'au': 'औ',
    'ă': 'ऄ',
    'ĕ': 'ऎ',
    'ê': 'ऍ',
    'ĕ': 'ऎ',
    'æ': 'ॲ',
    'ŏ': 'ऒ',
    'ô': 'ऑ',
    'ŏ': 'ऒ',
    'oe': 'ॳ',
    'ōe': 'ॴ',
    'ooe': 'ॴ',
    'aw': 'ॵ',
    'ue': 'ॶ',
    'ūe': 'ॷ',
    'uue': 'ॷ'
  };
  static const Map<String, String> vowelSigns = {
    'a': '',
    'ā': 'ा',
    'i': 'ि',
    'ī': 'ी',
    'u': 'ु',
    'ū': 'ू',
    'ṛ': 'ृ',
    'ṝ': 'ॄ',
    'ḷ': 'ॢ',
    'ḹ': 'ॣ',
    'e': 'े',
    'ē': 'े',
    'ai': 'ै',
    'o': 'ो',
    'ō': 'ो',
    'au': 'ौ',
    'ă': '',
    'ĕ': 'ॆ',
    'ê': 'ॅ',
    'ĕ': 'ॆ',
    'æ': 'ॅ',
    'ŏ': 'ॊ',
    'ô': 'ॉ',
    'ŏ': 'ॊ',
    'oe': 'ऺ',
    'ōe': 'ऻ',
    'ooe': 'ऻ',
    'aw': 'ॏ',
    'ue': 'ॖ',
    'ūe': 'ॗ',
    'uue': 'ॗ'
  };
  static const Map<String, String> consonants = {
    'k': 'क',
    'kh': 'ख',
    'g': 'ग',
    'gh': 'घ',
    'ṅ': 'ङ',
    'c': 'च',
    'ch': 'छ',
    'j': 'ज',
    'jh': 'झ',
    'ñ': 'ञ',
    'ṭ': 'ट',
    'ṭh': 'ठ',
    'ḍ': 'ड',
    'ḍh': 'ढ',
    'ṇ': 'ण',
    't': 'त',
    'th': 'थ',
    'd': 'द',
    'dh': 'ध',
    'n': 'न',
    'ŋ': 'न',
    'ƞ': 'न',
    'p': 'प',
    'ph': 'फ',
    'b': 'ब',
    'bh': 'भ',
    'm': 'म',
    'y': 'य',
    'r': 'र',
    'l': 'ल',
    'v': 'व',
    'w': 'व',
    'ś': 'श',
    'sh': 'श',
    'ṣ': 'ष',
    's': 'स',
    'h': 'ह',
    'ḫ': 'ह',
    'ḷ': 'ळ',
    'ḻ': 'ऴ',
    'ṟ': 'ऱ',
    'ṉ': 'ऩ',
    'q': 'क़',
    'ḵh': 'ख़',
    'x': 'ख़',
    'ġ': 'ग़',
    'z': 'ज़',
    'ṛ': 'ड़',
    'ṛh': 'ढ़',
    'f': 'फ़',
    'ẏ': 'य़',
    'ž': 'ॹ',
    'zh': 'ॹ',
    'ǧ': 'ॻ',
    // Full-letter aliases without an embedded inherent "a" (that "a" is a
    // syllable vowel, not part of the consonant token — see audit: chatgpt).
    'gg': 'ॻ',
    'jj': 'ॼ',
    'ddd': 'ॾ',
    'ɗ': 'ॾ',
    'bb': 'ॿ',
    'ɓ': 'ॿ',
    'ḍḍ': 'ॸ',
    'yy': 'ॺ',
    'ʔ': 'ॽ',
    'ṯ': 'त़',
    'ḏ': 'द़',
    'ẖ': 'ह़',
    's̱': 'स़',
    'ẕ': 'ज़',
    'g̱': 'ग़',
    'ḵ': 'ख़'
  };
  static const Map<String, String> signs = {
    'm̐': 'ँ',
    '̃': 'ँ',
    '\u0310': 'ँ',
    'ṃ': 'ं',
    'ṁ': 'ं',
    'ḥ': 'ः',
    "'": 'ऽ',
    '\u2018': 'ऽ',
    '\u2019': 'ऽ',
    '\u02BC': 'ऽ',
    // Vedic / accent marks (Latin combining → Devanagari Vedic).
    // U+0951 udātta, U+0952 anudātta are the standard pair.
    // U+1CDA double svarita is used for circumflex / double-vertical
    // (previous U+0953/U+0954 mappings were incorrect — audit: chatgpt).
    '\u0301': '॑', // acute → udātta
    '\u0300': '॒', // grave → anudātta
    '\u030D': '॑', // vertical line above → udātta alias
    '\u030E': '᳚', // double vertical above → double svarita
    '\u0302': '᳚', // circumflex → double svarita (common Latin svarita)
    '\u0320': '॒', // minus below → anudātta alias only (not macron-below;
    // U+0331 / U+0329 are ISO letter-builders for ṉ/ḻ etc., not accents)
    '\u0900': 'ऀ',
    '\u0970': '॰',
    '\u0971': 'ॱ'
  };
  static const Map<String, String> digits = {
    '0': '०',
    '1': '१',
    '2': '२',
    '3': '३',
    '4': '४',
    '5': '५',
    '6': '६',
    '7': '७',
    '8': '८',
    '9': '९'
  };

  // --- TOKENIZATION KEYS ---

  static final List<String> _vowelKeys = _sortKeys(vowelSigns.keys);
  static final List<String> _independentVowelKeys =
      _sortKeys(independentVowels.keys);
  static final List<String> _consonantKeys = _sortKeys(consonants.keys);
  static final List<String> _signKeys = _sortKeys(signs.keys);

  static List<String> _sortKeys(Iterable<String> keys) {
    return keys.toList()..sort((a, b) => b.length.compareTo(a.length));
  }

  // --- CORE CONVERSION ---

  static String convert(String input, IastToDevanagariOptions options) {
    if (input.isEmpty) return input;

    var text = input;
    if (options.omPolicy == IastToDevanagariOmPolicy.useOmSign) {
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
      if (options.digitPolicy == IastToDevanagariDigitPolicy.convertToScript &&
          digits.containsKey(ch)) {
        buf.write(digits[ch]);
      } else if (options.punctuationPolicy ==
              IastToDevanagariPunctuationPolicy.indicDanda &&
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
      // Keep avagraha markers inside the Latin word token so so'ham → सोऽहम्
      // (ASCII ', curly quotes, modifier letter apostrophe).
      rune == 0x27 ||
      rune == 0x2018 ||
      rune == 0x2019 ||
      rune == 0x02BC;

  static String _convertLatinWord(
      String word, IastToDevanagariOptions options) {
    var text = _normalizeAndLowercase(word, options);

    final out = StringBuffer();
    var i = 0;
    var pendingConsonant = false;
    final deferredAccents = <String>[];

    while (i < text.length) {
      final ch = text.substring(i, i + 1);

      if (pendingConsonant) {
        final vowel = _matchContextualVowel(text, i, options, true);
        if (vowel != null) {
          if (vowel != 'a') {
            var sign = vowelSigns[vowel]!;
            if (options.profile == RomanizationProfile.extendedIndic) {
              if (vowel == 'e') sign = 'ॆ';
              if (vowel == 'o') sign = 'ॊ';
            }
            out.write(sign);
          }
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
        var ind = independentVowels[vowel]!;
        if (options.profile == RomanizationProfile.extendedIndic) {
          if (vowel == 'e') ind = 'ऎ';
          if (vowel == 'o') ind = 'ऒ';
        }
        out.write(ind);
        i += vowel.length;
        continue;
      }

      // Drop stray NFD combining marks that were not folded into a letter
      // and not matched as a Vedic/sign token (audit: qwen — script leakage).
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
      IastToDevanagariOptions options, bool pendingConsonant) {
    if (i >= text.length) return null;

    final lMatch = _matchLVariant(text, i);
    if (lMatch != null) {
      if (_startsWithVowel(text, i + lMatch.length)) return null;
      if (options.profile == RomanizationProfile.strictIast) return lMatch;
      if (options.ambiguousLPolicy ==
          IastToDevanagariAmbiguousLPolicy.preferVocalic) return lMatch;
      if (options.ambiguousLPolicy ==
          IastToDevanagariAmbiguousLPolicy.preferConsonant) return null;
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
      IastToDevanagariOptions options, bool pendingConsonant) {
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
          IastToDevanagariAmbiguousLPolicy.preferConsonant) return 'ḷ';
      if (options.ambiguousLPolicy ==
              IastToDevanagariAmbiguousLPolicy.context &&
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

    // Skip backward over combining marks (0x0300 - 0x036F)
    var prev = i - 1;
    while (prev >= 0 &&
        text.codeUnitAt(prev) >= 0x0300 &&
        text.codeUnitAt(prev) <= 0x036F) {
      prev--;
    }

    // Skip forward over combining marks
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

  static bool _isAlphabeticLatinRune(int rune) {
    return (rune >= 0x41 && rune <= 0x5A) ||
        (rune >= 0x61 && rune <= 0x7A) ||
        (rune >= 0x00C0 && rune <= 0x00FF) ||
        (rune >= 0x0100 && rune <= 0x024F) ||
        (rune >= 0x0250 && rune <= 0x02FF) ||
        (rune >= 0x1E00 && rune <= 0x1EFF);
  }

  static String? _matchKey(String text, int i, List<String> keys) {
    for (final key in keys) {
      if (text.startsWith(key, i)) return key;
    }
    return null;
  }

  // --- BASE + MARKS NORMALIZATION ---

  static bool _isCombiningMark(int rune) => rune >= 0x0300 && rune <= 0x036F;

  static String _normalizeAndLowercase(
      String word, IastToDevanagariOptions options) {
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
    var foldedBase = _foldPrecomposed(base);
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

  static String _getScriptSign(String sign, IastToDevanagariOptions options) {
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
  // U+0331 / U+0329 intentionally excluded: ISO letter builders for ṉ/ḻ
  // (audit: qwen).

  static String _handleUnknownLatin(
      String ch, IastToDevanagariOptions options) {
    return switch (options.unknownLatinPolicy) {
      IastToDevanagariUnknownLatinPolicy.passThrough => ch,
      IastToDevanagariUnknownLatinPolicy.bracket => '[$ch]',
      IastToDevanagariUnknownLatinPolicy.throwError =>
        throw FormatException('Unknown Latin token: $ch'),
    };
  }

  // --- OM PROTECTION ---

  static const String _protectedOm = '\uE100';

  /// Single-pass OM protection (audit: meta — multi-pass index corruption).
  static String _protectOmWords(String input) {
    final re = RegExp(
      r'(?<![A-Za-z\u00C0-\u024F\u1E00-\u1EFF\u0300-\u036F])'
      r'(oṃ|oṁ|oṁ|aum)'
      r'(?![A-Za-z\u00C0-\u024F\u1E00-\u1EFF\u0300-\u036F])',
      caseSensitive: false,
    );
    return input.replaceAllMapped(re, (_) => _protectedOm);
  }
}

void main() {
  ex.runDevanagariTests();
}
