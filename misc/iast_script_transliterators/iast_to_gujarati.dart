// iast_to_gujarati.dart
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

import 'dart:collection';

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
  }) {
    return _IastToGujaratiConverter.convert(this, options);
  }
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
    'p': 'પ',
    'ph': 'ફ',
    'b': 'બ',
    'bh': 'ભ',
    'm': 'મ',
    'y': 'ય',
    'r': 'ર',
    'l': 'લ',
    'v': 'વ',
    'ś': 'શ',
    'ṣ': 'ષ',
    's': 'સ',
    'h': 'હ',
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
    'gga': 'ગ઼',
    'jja': 'જ઼',
    'za': 'જ઼',
    'ddda': 'ડ઼',
    'ɗa': 'ડ઼',
    'bba': 'બ઼',
    'ɓa': 'બ઼',
    'ḍḍ': 'ડ઼',
    'yya': 'ય઼',
    'ʔ': 'ઽ'
  };
  static const Map<String, String> signs = {
    'm̐': 'ઁ',
    '̃': 'ઁ',
    '\u0310': 'ઁ',
    'ṃ': 'ં',
    'ṁ': 'ં',
    'ḥ': 'ઃ',
    '\'': 'ઽ',
    '\u0301': '\u0301',
    '\u0300': '\u0300',
    '\u030D': '\u030D',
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

  static List<String> _sortKeys(Iterable<String> keys) {
    return keys.toList()..sort((a, b) => b.length.compareTo(a.length));
  }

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
        if (i < runes.length && runes[i] == 0x2E) {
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
      (rune >= 0x0300 && rune <= 0x036F);

  static String _convertLatinWord(String word, IastToGujaratiOptions options) {
    var text = _normalizeAndLowercase(word, options);

    final out = StringBuffer();
    var i = 0;
    var pendingConsonant = false;

    while (i < text.length) {
      final ch = text.substring(i, i + 1);

      if (pendingConsonant) {
        final vowel = _matchContextualVowel(text, i, options, true);
        if (vowel != null) {
          if (vowel != 'a') out.write(vowelSigns[vowel]);
          i += vowel.length;
          pendingConsonant = false;
          continue;
        }

        final sign = _matchKey(text, i, _signKeys);
        if (sign != null) {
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

        // End of cluster
        out.write(virama);
        pendingConsonant = false;
        continue;
      }

      final sign = _matchKey(text, i, _signKeys);
      if (sign != null) {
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
      if (options.ambiguousLPolicy ==
          IastToGujaratiAmbiguousLPolicy.preferVocalic) return lMatch;
      if (options.ambiguousLPolicy ==
          IastToGujaratiAmbiguousLPolicy.preferConsonant) return null;
      if (!_startsWithVowel(text, i + lMatch.length)) return lMatch;
      return null;
    }

    final rMatch = _matchRVariant(text, i);
    if (rMatch != null) {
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
      if (!_startsWithVowel(text, i + match.length)) return null;
    }

    if (match == 'ḷ') {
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
    var foldedBase = _foldPrecomposed(base);
    final lower = foldedBase.toLowerCase();

    if (marks.isEmpty) return foldedBase;

    final markSet = marks.toSet();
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
      if (m == 0x0331 && (out == 'ṉ' || out == 'ḵ' || out == 'ṟ')) continue;
      if (m == 0x035F && out == 'ḵ') continue;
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
      sign == '́' || sign == '̀' || sign == '̍';

  static String _handleUnknownLatin(String ch, IastToGujaratiOptions options) {
    return switch (options.unknownLatinPolicy) {
      IastToGujaratiUnknownLatinPolicy.passThrough => ch,
      IastToGujaratiUnknownLatinPolicy.bracket => '[$ch]',
      IastToGujaratiUnknownLatinPolicy.throwError =>
        throw FormatException('Unknown Latin token: $ch'),
    };
  }

  // --- OM PROTECTION ---

  static const String _protectedOm = '';

  static String _protectOmWords(String input) {
    final patterns = ['oṃ', 'oṁ', 'oṁ', 'aum'];
    var text = input.toLowerCase();
    var result = input; // Keep original casing outside OM
    for (final pattern in patterns) {
      var i = 0;
      final out = StringBuffer();
      while (i < text.length) {
        if (text.startsWith(pattern, i) &&
            _isWordBoundary(text, i - 1) &&
            _isWordBoundary(text, i + pattern.length)) {
          out.write(_protectedOm);
          i += pattern.length;
        } else {
          out.write(result[i]);
          i += 1;
        }
      }
      text = text.replaceAll(pattern, _protectedOm); // Update lowercase tracker
      result = out.toString();
    }
    return result;
  }

  static bool _isWordBoundary(String text, int i) {
    if (i < 0 || i >= text.length) return true;
    final rune = text.runes.elementAt(i);
    return !_isLatinRune(rune) && !RegExp(r'[0-9]').hasMatch(text[i]);
  }
}

// ===========================================================================
// Comprehensive Smoke Test (100+ cases matching Plain-English depth)
// ===========================================================================
void main() {
  const samples = <String>[
    // ---------- BASIC EXAMPLES ----------
    'Kṛṣṇa',
    'Śiva',
    'Rāma',
    'vrata',
    'jñāna',
    'yajña',
    'kṣetra',
    'Gaṅgā',
    'Śrīmad Bhāgavatam',
    'saṃskāra',
    'saṃkalpa',
    'Saṃskṛta',
    'Siṃha',
    'Pāṇḍava',
    'Lakṣmaṇa',
    'Hṛṣīkeśa',
    'pañcāṅga',
    'candra',
    'Kathā',
    'Pūjā',
    'Māyā',
    'Aśvattha',
    'Sūrya',
    'Dharma',
    'oṃ',
    'ṛṣi',
    "so'ham",
    'Hare Kṛṣṇa, Rāma-Rāma!',
    'Kr̥ṣṇa',

    // ---------- LOWERCASE / ADDITIONAL VARIANT FORMS ----------
    'rāma',
    'kṛṣṇa',
    'śiva',
    'lakṣmaṇa',
    'saṃskṛta',
    'Aum',
    'baḷa',
    'dharma-kṣetra',
    'qaumī ġazal faḍa',
    'awśika',
    'uueśa',
    'oṃ namaḥ śivāya',

    // ---------- VISARGA & ANUSVĀRA EDGE CASES ----------
    'duḥkha',
    'antaḥkaraṇa',
    'niḥśvāsa',
    'duḥśāsana',
    'saṃsāra',
    'saṃyoga',
    'saṃvāda',
    'siṃha',
    'saṃhitā',
    'aṃśa',
    'saṃśaya',
    'saṅkalpa',
    'sañcaya',
    'khaṇḍa',
    'daṇḍa',

    // ---------- COMPLEX CONJUNCTS ----------
    'sattva',
    'tattva',
    'mahattva',
    'buddhi',
    'śuddhi',
    'mantra',
    'yantra',
    'kārtikeya',
    'mūrti',
    'kīrtana',
    'prakṛti',
    'vikrama',
    'cakra',
    'vajra',
    'agra',
    'nigraha',
    'pratiṣṭhā',
    'adhiṣṭhāna',
    'niṣṭhā',
    'utkṣepa',
    'saṅkṣepa',
    'sākṣī',
    'dīkṣā',
    'mokṣa',
    'vṛkṣa',
    'pakṣa',
    'sūkṣma',
    'tīkṣṇa',
    'dhyāna',
    'adhyāya',
    'madhya',
    'vidyā',
    'uddyoga',
    'paryaṅka',
    'ārya',
    'kārya',
    'vīrya',
    'sva',
    'svara',
    'svapna',
    'śvāsa',
    'īśvara',
    'aiśvarya',
    'dhvaja',
    'pakva',
    'vākya',
    'satya',
    'nitya',
    'mṛtyu',
    'bhrātṛ',
    'pitṛ',
    'mātṛ',
    'dātṛ',
    'bhrātr̥',
    'mitra',
    'citra',
    'putra',
    'rāṣṭra',
    'śāstra',
    'astra',
    'yajñopavīta',
    'vijñāna',
    'ājñā',
    'prājña',
    'yajñeśvara',
    'jñātṛ',

    // ---------- ASPIRATED CONSONANT CLUSTERS ----------
    'agni',
    'vighna',
    'cihna',
    'brāhmaṇa',
    'brahman',
    'vahni',
    'jihvā',
    'gṛhṇa',
    'uṣṇa',
    'viṣṇu',
    'vaiṣṇava',
    'kārtsnya',
    'autsukya',
    'mātsarya',

    // ---------- SPECIAL VOWEL COMBINATIONS ----------
    'gau',
    'nau',
    'vai',
    'kau',
    'aupaniṣada',
    'aihikā',
    'audārya',
    'ṛṇam',
    'ṝṇa',
    'ḷkāra',
    'ḹkāra',
    'ṛtam',
    'ṛddhi',
    'ṛṣabha',
    'kḷpta',
    'dṛṣṭi',
    'sṛṣṭi',
    'vṛddha',

    // ---------- CHANDRABINDU ----------
    'cā̐da',
    'mā̐',

    // ---------- AVAGRAHA ----------
    "te'pi",
    "sa'pi",
    "sā'dhvī",
    "tathā'pi",
    "cā'haṁ",

    // ---------- COMPOUNDS & PHRASES ----------
    'ŚrīmadBhagavadGītā',
    'saccidānanda',
    'sadānanda',
    'paramānanda',
    'brahmānanda',
    'RādhāKṛṣṇa',
    'ŚivaLiṅga',
    'nārāyaṇa',
    'nārāyaṇīya',
    'mahābhārata',
    'rāmāyaṇa',
    'vālmīki',
    'vyāsa',
    'pārvatī',
    'gaṇapati',
    'gaṇeśa',
    'durgā',
    'kālī',
    'sarasvatī',
    'lakṣmī',
    'pārvatīpati',
    'umāmaheśvara',
    'nandikeśvara',
    'viśvanātha',
    'jagannātha',
    'raghunātha',
    'sītārāma',
    'rādhāramaṇa',
    'govinda',
    'gopāla',
    'mādhava',
    'keśava',
    'vāsudeva',
    'sarvottama',
    'nirguṇa',
    'saguṇa',
    'nirākāra',
    'sākāra',
    'nirvikalpa',
    'savikalpa',
    'aham',
    'aham̐',
    'brahma',
    'brahmā',
    'brahmaṇe',
    'brahmaṇaḥ',
    'ātma',
    'ātmanaḥ',
    'paramātma',
    'paramātmā',
    'jīvātma',
    'jīvātmā',

    // ---------- NUMBERS / SPECIAL ----------
    'Om̐',
    'Oṁ',
    'oṁ',
    'śrīḥ',
    'guruḥ',
    'bhagavān',
    'mahān',
    'rājan',
    'ātman',

    // ---------- VERY LONG WORDS ----------
    'antaryāmitva',
    'vyavahārika',
    'pāramārthika',
    'ādhidaivika',
    'ādhibhautika',
    'ādhyātmika',
    'prātibhāsika',
    'vaiśeṣika',
    'sāṅkhyayoga',
    'aṣṭāṅgayoga',
    'haṭhayoga',
    'rājayoga',
    'karmayoga',
    'bhaktiyoga',
    'jñānayoga',
    'dhyānayoga',
    'prāṇāyāma',
    'pratyāhāra',
    'dhāraṇā',
    'samādhi',
    'samādhī',

    // ---------- DECLINED FORMS ----------
    'putrāya',
    'putrasya',
    'putreṇa',
    'putrebhyaḥ',
    'putrāṇām',
    'putreṣu',
    'nadyām',
    'nadyāḥ',
    'gurave',
    'guroḥ',
    'munayaḥ',
    'munīnām',
    'munibhiḥ',
    'phalam',
    'phalāni',
    'phaleṣu',

    // ---------- DECOMPOSED UNICODE (NFD) ----------
    // Note: these may look identical to NFC forms above but differ in code units
    'Śiva', // decomposed Ś
    'Rāma', // decomposed ā
    'śānti', // fully decomposed
    'kr̥ṣṇa', // lowercase decomposed

    // ---------- MIXED CONTENT ----------
    'Kṛṣṇa said "namaste" to Arjuna',
    '123 Kṛṣṇa 456',
    'Kṛṣṇa\nRāma',
    '  Śiva   ',
    '',
    'a',
    'ā',

    // ---------- ULTIMATE EDGE CASES ----------
    'kṛtsna',
    'tryambaka',
    'sāṁkhya',
    'sāṃkhya',
    'Upaniṣad',
    'upaniṣat',
    'jagat',
    'vāri',
    'madhu',
    'manāṁsi',
    'havīṁṣi',
    'ekādaśa',
    'dvādaśa',
    'trayodaśa',
    'caturdaśa',
    'pañcadaśa',
    'ṣoḍaśa',
    'saptadaśa',
    'aṣṭādaśa',
    'ūnaviṃśati',
    'viṃśati',
    'triṃśat',
    'catvāriṃśat',
    'pañcāśat',
    'ṣaṣṭi',
    'saptati',
    'aśīti',
    'navati',
    'śatam',
    'sahasram',
    'ayutam',
    'niyutam',
    'prayutam',
    'koṭi',

    // ---------- COMMON MANTRA ENDINGS ----------
    'namaḥ',
    'svāhā',
    'vaṣaṭ',
    'svadhā',
    'oṁ namaḥ śivāya',
    'oṁ namo nārāyaṇāya',
    'hariḥ oṁ',
    'śāntiḥ śāntiḥ śāntiḥ',

    // ---------- SANSKRIT / HINDI-BORROWED FORMS ----------
    'śraddhā',
    'kriyā',
    'upādhyāya',
    'anugraha',
    'saṃjñā',
    'vidyālaya',
    'bhāratīya',
    'rājya',
    'kāvya',
    'śikṣā',
    'śikṣaka',
    'saṃskṛti',
    'bhakti',
    'śakti',
    'mahimā',
    'udyoga',
    'tyāga',
    'upayoga',

    // ---------- EXTENDED INDIC / ISO-STYLE VOWEL FORMS ----------
    'ĕka',
    'ăgama',
    'êka',
    'ĕkānta',
    'ŏjas',
    'ŏmka',
    'kævalya',
    'koeśa',
    'kōeśvara',
    'kooeśa',
    'kawśika',
    'kueśa',
    'kūeśa',
    'kuueśa',
    'ê̄śa',
    'ā̂tman',
    'a̍gni',
    'a̎nna',
    'a̱tman',
    'a̲nanta',

    // Decomposed equivalents of some vowel forms
    'ăgama',
    'ĕkānta',
    'ŏmka',

    // ---------- EXTENDED INDIC / ISO-STYLE CONSONANT FORMS ----------
    'ṉāda',
    'ṟāja',
    'ḻīlā',
    'ġaṇa',
    'ǧana',
    'žaṭa',
    'ẏajña',
    'ʔāgama',
    'ɗaṇḍa',
    'ɓakti',
    'k͟haṇḍa',
    'xaṇḍa',
    'ḫāna',
    'ƞaṭa',
    'ŋaṇa',
    'ħaṭha',
    'ẖara',
    'ḏharma',
    'ṯīkā',
    'ḳarma',
    'ẓamāna',
    'ṡakti',
    'ṙṣi',
    'ḍḍa',
    'yyaśa',
    'ggaṇa',
    'jjaṭa',

    // ---------- DECOMPOSED / REORDERED COMBINING-MARK EDGE CASES ----------
    'ṝṣi',
    'ḹka',
    'ṣ́akti',
    'śaṅkara',
    'ñāna',
    'ṁaṅgala',
    'ṃ̄',
    'ā̐nanda',
    'a̐̄nanda',
    'ōṃkāra',
    'ḥṛdaya',
    'ḵṣetra',
    'g̱aṇeśa',
    'żikr',

    // Extra decomposed/reordered variants from other arrays
    'ṝṣi',
    'ṝṣi',
    'ḹka',
    'ḹka',
    'ṣ́akti',
    'śaṅkara',
    'ñāna',
    'ṁaṅgala',
    'ṃ̄',
    'ā̐nanda',
    'ōṃkāra',
    'ḥṛdaya',
    'ḵṣetra',
    'żikr',

    // ---------- AMBIGUOUS / PROFILE-SENSITIVE REGIONAL FORMS ----------
    'ṛaka',
    'ṛhaṇa',
    'ṟāma',
    'ẏogin',
    'žaṇa',
    'xaiva',
    'k͟hāna',
    'ġaurī',
    'ǧñāna',
    'ḻakṣmī',

    // ---------- VEDIC / CHANTING MARK TOLERANCE IN LATIN INPUT ----------
    'agním',
    'agnìm',
    'sómā',
    'prāṇá',
    'ṛ̀ta',
    'ṛ́ṣi',
    'ā́tman',
    'ū̀rjā',
    'ḷ́kāra',
    'm̐tra',

    // ---------- NOISY LATIN / LOANWORD DIACRITIC INPUT ----------
    'façade-mantra',
    'piñata-yajña',
    'São-saṃskāra',
    'naïve-vedānta',
    'œuvre-yoga',
    'smørrebrød-śāstra',
    'Łódź-kṣetra',
    'straße-dharma',
    'Þora-tantra',
    'ðarma-śāstra',

    // ---------- MIXED PUNCTUATION / WORD-BOUNDARY STRESS TESTS ----------
    'śrī-kṛṣṇa',
    'śrī/kṛṣṇa',
    'śrī.kṛṣṇa',
    'śrī,kṛṣṇa',
    'śrī:kṛṣṇa',
    'śrī;kṛṣṇa',
    '(kṛṣṇa)',
    '[śiva]',
    '{rāma}',
    '"gītā"',
    "'jñāna'",
    '...saṃsāra...',
    'kṛṣṇa—rāma',
    'śiva–śakti',
    'oṁ/śāntiḥ/śāntiḥ',
    "te'pi, sa'pi, tathā'pi",

    // ---------- CASE / TITLECASE / ALLCAPS STRESS TESTS ----------
    'KṚṢṆA',
    'ŚRĪMADBHAGAVADGĪTĀ',
    'JÑĀNAYOGA',
    'KĔŚAVA',
    'KǦAṆA',
    'KƊA',
    'KƁA',
    'OṂ NAMAḤ ŚIVĀYA',

    // ---------- DENSE COMPOUNDS / LONGER SCHOLARLY FORMS ----------
    'sarvajñātmabhāva',
    'paramārthasatya',
    'śabdānuśāsana',
    'adhyavasāya',
    'anirvacanīyatā',
    'prajñāpāramitā',
    'mahāvākyārtha',
    'sarvasaṃskārānityatā',
    'duḥkhānupaśyanā',
    'caitanyamātra',
    'svātantryaśakti',
    'śāstrārthavicāra',
    'brahmavidyārṇava',
  ];
  print('--- Gujarati Transliteration Test ---');
  for (final s in samples) {
    print('$s -> ${s.toGujaratiFromIast()}');
  }
}
