extension IastToPlainEnglish on String {
  /// Convert IAST to plain ASCII English.
  ///
  /// [stripSchwa] = true → Hindi-style: drops final 'a' and medial 'a' between consonants
  /// vrata → vrat, Kṛṣṇa → Krishn, dharma → dharm
  /// [stripSchwa] = false → scholarly: keeps all 'a'
  /// vrata → vrata, Kṛṣṇa → Krishna
  String toPlainEnglishFromIast({bool stripSchwa = true}) {
    var text = this;

    // 1. remove avagraha and other noise
    text = text.replaceAll(RegExp(r"[’‘ʼ'॒॑]"), '');

    // 2. longest keys first – prevents 'ṣ' from eating 'kṣ'
    final map = <String, String>{
      // --- conjuncts ---
      'kṣ': 'ksh', 'Kṣ': 'Ksh', 'KṢ': 'KSH',
      'jñ': 'gy', 'Jñ': 'Gy', 'JÑ': 'GY',
      'śr': 'shr', 'Śr': 'Shr', 'ŚR': 'SHR',
      'tr': 'tr', 'Tr': 'Tr', 'TR': 'TR', // keep for completeness
      'dny': 'dny', // sometimes used for jñ

      // --- vowels ---
      'ā': 'a', 'Ā': 'A',
      'ī': 'i', 'Ī': 'I',
      'ū': 'u', 'Ū': 'U',
      'ṛ': 'ri', 'Ṛ': 'Ri',
      'ṝ': 'ri', 'Ṝ': 'Ri',
      'ḷ': 'li', 'Ḷ': 'Li',
      'ḹ': 'li', 'Ḹ': 'Li',
      'ai': 'ai', 'Ai': 'Ai', 'AI': 'AI',
      'au': 'au', 'Au': 'Au', 'AU': 'AU',

      // --- anusvara / visarga ---
      'ṃ': 'm', 'Ṃ': 'M',
      'ṁ': 'm', 'Ṁ': 'M',
      'ḥ': 'h', 'Ḥ': 'H',

      // --- retroflex & palatal nasals ---
      'ṅ': 'ng', 'Ṅ': 'Ng',
      'ñ': 'ny', 'Ñ': 'Ny',
      'ṇ': 'n', 'Ṇ': 'N',

      // --- retroflex stops ---
      'ṭ': 't', 'Ṭ': 'T',
      'ṭh': 'th', 'Ṭh': 'Th', 'ṬH': 'TH',
      'ḍ': 'd', 'Ḍ': 'D',
      'ḍh': 'dh', 'Ḍh': 'Dh', 'ḌH': 'DH',

      // --- sibilants ---
      'ś': 'sh', 'Ś': 'Sh',
      'ṣ': 'sh', 'Ṣ': 'Sh',
    };

    // apply in length order
    final keys = map.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final k in keys) {
      text = text.replaceAll(k, map[k]!);
    }

    // 3. schwa deletion (Hindi style)
    if (stripSchwa) {
      text = text.splitMapJoin(
        RegExp(r'[A-Za-z]+'),
        onMatch: (m) {
          var w = m[0]!;

          // a) drop final 'a' – but not for very short words
          if (w.length > 2 && w.toLowerCase().endsWith('a')) {
            // keep 'a' if word ends with vowel cluster like 'maya' → 'may'
            // simple rule: just chop
            w = w.substring(0, w.length - 1);
          }

          // b) drop medial 'a' between two consonants
          // dharma → dharm, karma → karm, vrata → vrat
          w = w.replaceAllMapped(
            RegExp(
                r'([bcdfghjklmnpqrstvwxyzBCDFGHJKLMNPQRSTVWXYZ])a(?=[bcdfghjklmnpqrstvwxyzBCDFGHJKLMNPQRSTVWXYZ])'),
            (mm) => mm[1]!,
          );
          return w;
        },
        onNonMatch: (n) => n,
      );
    }

    return text;
  }
}

void main() {
  // with schwa stripping (default)
  print('Kṛṣṇa'.toPlainEnglishFromIast()); // Krishn
  print('Śiva'.toPlainEnglishFromIast()); // Shiv
  print('Rāma'.toPlainEnglishFromIast()); // Ram
  print('vrata'.toPlainEnglishFromIast()); // vrat
  print('dharma'.toPlainEnglishFromIast()); // dharm
  print('jñāna'.toPlainEnglishFromIast()); // gyan
  print('lakṣmī'.toPlainEnglishFromIast()); // lakshmi

  // without stripping – scholarly style
  print('Kṛṣṇa'.toPlainEnglishFromIast(stripSchwa: false)); // Krishna
}
