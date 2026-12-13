import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/activity_labels.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/plain_source.dart';

/// Keys whose string values the screens can show.
const _shown = {
  'citation',
  'interp',
  'text',
  'note',
  'notes',
  'work',
  'work_label',
  'quote',
  'label',
  'title',
  'interpretation_verbatim',
  'quote_verbatim',
  'note_verbatim',
  'reason',
  'meaning',
  'description',
  'summary',
};

/// What the evidence sheet of a rule reads from the older rule files.
const _evidenceKeys = {
  'citation',
  'quote_verbatim',
  'interpretation_verbatim',
  'note_verbatim',
};

void _walk(Object? o, String key, List<String> out,
    {Set<String> keys = _shown}) {
  if (o is Map) {
    for (final e in o.entries) {
      _walk(e.value, '${e.key}', out, keys: keys);
    }
  } else if (o is List) {
    for (final v in o) {
      _walk(v, key, out, keys: keys);
    }
  } else if (o is String && keys.contains(key)) {
    out.add(o);
  }
}

void main() {
  test('working notes become plain source wording', () {
    expect(plainSource('DhS (NSP, DLI OCR), OCR line 7406'), 'DhS (NSP)');
    expect(plainSource('Shighrabodha 2.3 (djvu OCR line 1279)'),
        'Shighrabodha 2.3');
    expect(
        plainSource(
            'Kalaprakasika ch. III, printed p32 / PDF p62 (text line 2392)'),
        'Kalaprakasika ch. III, printed p32');
    expect(
        plainSource('TB 1.5.2.7-9 general rule (fallback default, ${'J'}-39)'),
        'TB 1.5.2.7-9 general rule');
    expect(plainSource('MC 2.40 (dhruva) [P${'8'}-C01]'), 'MC 2.40 (dhruva)');
    expect(plainSource('MP v.22 (W)'), 'MP v.22');
    expect(plainSource('VMS (OCR garbled) (W)'), 'VMS');
    expect(plainSource('Baudhayana Grhyasutra (local copy line 6309)'),
        'Baudhayana Grhyasutra');
    expect(
        plainSource('do NOT treat as a blanket cancellation without '
            'Rule ${'Architect'} review.'),
        'do NOT treat as a blanket cancellation without a further check.');
    expect(plainSource('Pumsavana in the third month in this witness.'),
        'Pumsavana in the third month in this text.');
    expect(plainSource(null), '');
  });

  test('no shown field of the bundled rules keeps internal wording', () {
    final bad = <String>[];
    for (final f in [
      File('assets/muhurta_unified/muhurta_activity_rules.json'),
      File('assets/muhurta_unified/panditji_field_buckets.json'),
      ...Directory('assets/muhurta_activity_rules')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json')),
    ]) {
      final strings = <String>[];
      _walk(jsonDecode(f.readAsStringSync()), '', strings,
          keys: f.path.contains('muhurta_unified') ? _shown : _evidenceKeys);
      for (final s in strings.toSet()) {
        final p = plainSource(s);
        if (hasInternalWording(p)) {
          bad.add('${f.path}: $p');
        }
      }
    }
    expect(bad.take(80).toList(), isEmpty, reason: '${bad.length} left');
  });

  test('fixed labels carry no internal wording', () {
    for (final v in [
      ...sourceStatusLabels.values,
      ...quoteKindLabels.values,
    ]) {
      expect(hasInternalWording(v), isFalse, reason: v);
    }
  });
}
