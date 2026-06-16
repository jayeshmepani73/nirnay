// ignore_for_file: avoid_print

import '../misc/iast_to_plain_english.dart';

void main() {
  const samples = <String>[
    'Kṛṣṇa',
    'jñāna',
    'yajña',
    'kṣetra',
    'saṃskāra',
    'oṃ',
    'baḷa',
    'mā̐',
    'ā̐nanda',
    'ḵṣetra',
    'żikr',
    'Hare Kṛṣṇa, Rāma-Rāma!',
  ];

  for (final sample in samples) {
    print('$sample -> ${sample.toPlainEnglishFromIast()}');
  }
}
