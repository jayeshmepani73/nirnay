import 'package:flutter_test/flutter_test.dart';

import '../misc/iast_script_transliterators/iast_to_devanagari.dart';
import '../misc/iast_script_transliterators/iast_to_gujarati.dart';

void main() {
  group('IastToDevanagari', () {
    test('transliterates common Sanskrit forms', () {
      const cases = <String, String>{
        'Kṛṣṇa': 'कृष्ण',
        'Śiva': 'शिव',
        'Rāma': 'राम',
        'jñāna': 'ज्ञान',
        'saṃskṛtam': 'संस्कृतम्',
        'aiśvarya': 'ऐश्वर्य',
        'gurūḥ': 'गुरूः',
        'Rāma-Rāma!': 'राम-राम!',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toDevanagariFromIast(),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('supports decomposed combining-mark IAST input', () {
      const cases = <String, String>{
        'Kṛṣṇa': 'कृष्ण',
        's\u0301iva': 'शिव',
        'Ra\u0304ma': 'राम',
        'ma\u0304m\u0310': 'माँ',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toDevanagariFromIast(),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('maps extended Latin consonants instead of leaking them', () {
      const cases = <String, String>{
        'ḫāna': 'हान',
        'ƞaṭa': 'नट',
        'ŋaṇa': 'नण',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toDevanagariFromIast(),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });
  });

  group('IastToGujarati', () {
    test('transliterates common Sanskrit forms', () {
      const cases = <String, String>{
        'Kṛṣṇa': 'કૃષ્ણ',
        'Śiva': 'શિવ',
        'Rāma': 'રામ',
        'jñāna': 'જ્ઞાન',
        'saṃskṛtam': 'સંસ્કૃતમ્',
        'aiśvarya': 'ઐશ્વર્ય',
        'gurūḥ': 'ગુરૂઃ',
        'Rāma-Rāma!': 'રામ-રામ!',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toGujaratiFromIast(),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('supports decomposed combining-mark IAST input', () {
      const cases = <String, String>{
        'Kṛṣṇa': 'કૃષ્ણ',
        's\u0301iva': 'શિવ',
        'Ra\u0304ma': 'રામ',
        'ma\u0304m\u0310': 'માં',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toGujaratiFromIast(),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });

    test('maps extended Latin consonants instead of leaking them', () {
      const cases = <String, String>{
        'ḫāna': 'હાન',
        'ƞaṭa': 'નટ',
        'ŋaṇa': 'નણ',
      };

      for (final entry in cases.entries) {
        expect(
          entry.key.toGujaratiFromIast(),
          entry.value,
          reason: 'Expected ${entry.key} -> ${entry.value}',
        );
      }
    });
  });
}
