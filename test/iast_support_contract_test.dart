import 'package:flutter_test/flutter_test.dart';

import '../misc/iast_to_plain_english.dart';

void main() {
  group('IAST support contract', () {
    test('guarantees the declared strict IAST inventory', () {
      const keepA = IastPlainEnglishOptions(finalA: FinalAPolicy.keep);

      const cases = <String, String>{
        'a': 'a',
        'ā': 'a',
        'i': 'i',
        'ī': 'i',
        'u': 'u',
        'ū': 'u',
        'e': 'e',
        'ai': 'ai',
        'o': 'o',
        'au': 'au',
        'ṛ': 'ri',
        'ṝ': 'ri',
        'ḷ': 'li',
        'ḹ': 'li',
        'ṅ': 'n',
        'ñ': 'n',
        'ṇ': 'n',
        'ṭ': 't',
        'ḍ': 'd',
        'ś': 'sh',
        'ṣ': 'sh',
        'ḥ': 'h',
        'ṃ': 'm',
        'ṁ': 'm',
        'Kṛṣṇa': 'Krishna',
        'yajña': 'yagya',
        'mitra': 'mitra',
        'vrata': 'vrata',
        'cā̐da': 'chanda',
        'xaṇḍa': 'khand',
        'qaum': 'qaum',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(options: keepA),
          entry.value,
          reason: 'Strict contract failed for ${entry.key}',
        );
      }
    });

    test('guarantees decomposed Unicode support in the declared contract', () {
      const keepA = IastPlainEnglishOptions(finalA: FinalAPolicy.keep);

      const cases = <String, String>{
        'ṛ': 'ri',
        'r̥': 'ri',
        'ṝ': 'ri',
        'ṝ': 'ri',
        'ḷ': 'li',
        'l̥': 'li',
        'ḹ': 'li',
        'ḹ': 'li',
        'ś': 'sh',
        'ṣ': 'sh',
        'a̐': 'a',
        'ā̐': 'a',
        'a̐̄': 'a',
        'm̐': 'm',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(options: keepA),
          entry.value,
          reason: 'Decomposed contract failed for ${entry.key}',
        );
      }
    });

    test('guarantees the declared extendedIndic inventory', () {
      const extended = IastPlainEnglishOptions(
        finalA: FinalAPolicy.keep,
        profile: RomanizationProfile.extendedIndic,
      );

      const cases = <String, String>{
        'ĕ': 'e',
        'ă': 'a',
        'ê': 'e',
        'ĕ': 'e',
        'ŏ': 'o',
        'ŏ': 'o',
        'æ': 'ae',
        'oe': 'oe',
        'ōe': 'oe',
        'ooe': 'ooe',
        'aw': 'aw',
        'ue': 'ue',
        'ūe': 'ue',
        'uue': 'uue',
        'ṉ': 'n',
        'ṟ': 'r',
        'ḻ': 'l',
        'ġ': 'g',
        'ǧ': 'g',
        'ž': 'zh',
        'ẏ': 'y',
        'ɗ': 'd',
        'ɓ': 'b',
        'ʔ': '',
        'k͟ha': 'kha',
        'xa': 'kha',
        'ḫa': 'ha',
        'g̱a': 'ga',
        'zha': 'zha',
        'yya': 'yya',
        'ddda': 'ddda',
        'bba': 'bba',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(options: extended),
          entry.value,
          reason: 'Extended contract failed for ${entry.key}',
        );
      }
    });

    test('defaults to removing glottal-stop markers in the declared contract',
        () {
      const extended = IastPlainEnglishOptions(
        finalA: FinalAPolicy.keep,
        profile: RomanizationProfile.extendedIndic,
      );

      expect('ʔ'.toPlainEnglishFromIast(options: extended), '');
      expect('ʔāgama'.toPlainEnglishFromIast(options: extended), 'agama');
    });

    test('guarantees the declared ambiguity policy', () {
      const keepA = IastPlainEnglishOptions(finalA: FinalAPolicy.keep);
      const extended = IastPlainEnglishOptions(
        finalA: FinalAPolicy.keep,
        profile: RomanizationProfile.extendedIndic,
      );

      expect('ṛa'.toPlainEnglishFromIast(options: keepA), 'ria');
      expect('ṛha'.toPlainEnglishFromIast(options: keepA), 'riha');
      expect('ṛa'.toPlainEnglishFromIast(options: extended), 'ra');
      expect('ṛha'.toPlainEnglishFromIast(options: extended), 'rha');
    });

    test('guarantees the documented noisy Latin fallback inventory', () {
      const keepA = IastPlainEnglishOptions(finalA: FinalAPolicy.keep);

      const cases = <String, String>{
        'ç': 'c',
        'Ç': 'C',
        'œ': 'oe',
        'Œ': 'Oe',
        'ø': 'o',
        'Ø': 'O',
        'ł': 'l',
        'Ł': 'L',
        'ß': 'ss',
        'þ': 'th',
        'Þ': 'Th',
        'ð': 'd',
        'Ð': 'D',
        'ź': 'z',
        'Ź': 'Z',
        'ż': 'z',
        'Ż': 'Z',
        'ŋ': 'n',
        'Ŋ': 'N',
        'ƞ': 'n',
        'Ƞ': 'N',
        'ħ': 'h',
        'Ħ': 'H',
        'ḫ': 'h',
        'Ḫ': 'H',
        'ẖ': 'h',
        'ṯ': 't',
        'Ṯ': 'T',
        'ḏ': 'd',
        'Ḏ': 'D',
        'ḳ': 'k',
        'Ḳ': 'K',
        'ḵ': 'k',
        'Ḵ': 'K',
        'ẓ': 'z',
        'Ẓ': 'Z',
        'ṡ': 's',
        'Ṡ': 'S',
        'ṙ': 'r',
        'Ṙ': 'R',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toPlainEnglishFromIast(options: keepA),
          entry.value,
          reason: 'Fallback contract failed for ${entry.key}',
        );
      }
    });
  });
}
