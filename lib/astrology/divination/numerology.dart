// Port of astrology/divination/numerology.py: Katapayadi numbers.
import '../core/py_compat.dart' show pyLower;

const Map<String, int> _vyanjanaMap = {
  'k': 1,
  'ṭ': 1,
  't': 1,
  'p': 1,
  'y': 1,
  'kh': 2,
  'ṭh': 2,
  'th': 2,
  'ph': 2,
  'r': 2,
  'g': 3,
  'ḍ': 3,
  'd': 3,
  'b': 3,
  'l': 3,
  'gh': 4,
  'ḍh': 4,
  'dh': 4,
  'bh': 4,
  'v': 4,
  'ṅ': 5,
  'ṇ': 5,
  'n': 5,
  'm': 5,
  'ś': 5,
  'sh': 5,
  'c': 6,
  'ṣ': 6,
  'ss': 6,
  'ch': 7,
  's': 7,
  'j': 8,
  'h': 8,
  'jh': 9,
  'ñ': 0,
  'ny': 0,
  'ksh': 0,
};

final RegExp _vowels = RegExp('[aeiouyāīūṛ]+', unicode: true);
final RegExp _consonant = RegExp(
  '(ksh|kh|gh|ng|ch|jh|ny|th|dh|ph|bh|sh|ss|th|dh|kh|gh|'
  '[kṭtpTḍDbyrlvshjdmngcn])',
  unicode: true,
);

/// Python `re.split` without groups: the pieces between matches.
List<String> _reSplit(RegExp re, String text) {
  final parts = <String>[];
  var last = 0;
  for (final m in re.allMatches(text)) {
    parts.add(text.substring(last, m.start));
    last = m.end;
  }
  parts.add(text.substring(last));
  return parts;
}

/// Katapayadi values of the consonant cluster before each vowel (the last
/// consonant of a cluster counts).
List<int> katapayadiEncode(String text) {
  final lowered = pyLower(text);

  final parts = _reSplit(_vowels, lowered);

  final syllables = <int>[];
  for (final cluster in parts.sublist(0, parts.length - 1)) {
    if (cluster.isEmpty) {
      continue;
    }
    final matches = [
      for (final m in _consonant.allMatches(cluster)) m.group(1)!,
    ];
    if (matches.isNotEmpty) {
      final last = matches.last;
      var key = last;
      if (key == 't' || key == 'ṭ' || key == 'T') {
        key = 't';
      }
      if (key == 'd' || key == 'ḍ' || key == 'D') {
        key = 'd';
      }
      if (key == 'n' || key == 'ṇ' || key == 'N') {
        key = 'n';
      }

      var val = _vyanjanaMap[key] ?? 0;
      if (last == 'ṭ' || last == 'T') {
        val = 1;
      }
      if (last == 'ḍ' || last == 'D') {
        val = 3;
      }
      if (last == 't') {
        val = 6;
      }
      if (last == 'd') {
        val = 8;
      }

      syllables.add(val);
    }
  }

  return syllables;
}

/// The Katapayadi number of [text]: the syllable digits read right to
/// left. `final_number` is an int, or a BigInt beyond 64 bits.
Map<String, Object> getKatapayadiNumber(String text) {
  final digits = katapayadiEncode(text);
  if (digits.isEmpty) {
    return {'input': text, 'syllable_values': <int>[], 'final_number': 0};
  }

  final reversed = digits.reversed.toList();
  final numStr = reversed.join();
  final big = BigInt.parse(numStr);
  return {
    'input': text,
    'syllable_values': digits,
    'reversed_digits': reversed,
    'final_number': big.isValidInt ? big.toInt() : big,
    'rule': 'Ankaanam Vaamato Gatih',
  };
}
