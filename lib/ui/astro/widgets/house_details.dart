import 'package:flutter/material.dart';

import 'json_view.dart';
import 'kundli_chart.dart';

/// Classical (Parashari) lord of each sign, Aries first.
const signLords = [
  'Mars',
  'Venus',
  'Mercury',
  'Moon',
  'Sun',
  'Mercury',
  'Venus',
  'Mars',
  'Jupiter',
  'Saturn',
  'Saturn',
  'Jupiter',
];

const _signs = [
  'Aries',
  'Taurus',
  'Gemini',
  'Cancer',
  'Leo',
  'Virgo',
  'Libra',
  'Scorpio',
  'Sagittarius',
  'Capricorn',
  'Aquarius',
  'Pisces',
];

/// Houses (counted from the planet, 1 = its own) a planet fully aspects
/// under Parashari graha drishti.
List<int> drishti(String planet) => switch (planet) {
      'Mars' => const [4, 7, 8],
      'Jupiter' => const [5, 7, 9],
      'Saturn' => const [3, 7, 10],
      'Sun' || 'Moon' || 'Mercury' || 'Venus' => const [7],
      _ => const [],
    };

/// Planets in [chart] that aspect [house] (1..12), with the aspect count.
List<(String, int, int)> aspectsOn(Map<String, Object?> chart, int house) {
  final out = <(String, int, int)>[];
  for (final h in (chart['houses']! as List).cast<Map<String, Object?>>()) {
    final from = (h['house']! as num).toInt();
    for (final p
        in (h['planetary_positions']! as List).cast<Map<String, Object?>>()) {
      final name = '${p['planet']}';
      for (final n in drishti(name)) {
        if ((from + n - 2) % 12 + 1 == house) out.add((name, from, n));
      }
    }
  }
  return out;
}

String _ord(int n) => switch (n) {
      3 => '3rd',
      _ => '${n}th',
    };

/// Bottom sheet for one house of a chart: sign and its lord, occupants with
/// degree, nakshatra, pada, star lord and dignity, and the planets aspecting
/// it — what the web UI shows on hover.
Future<void> showHouseDetails(
    BuildContext context, Map<String, Object?> chart, int house) {
  final h = (chart['houses']! as List)
      .cast<Map<String, Object?>>()
      .firstWhere((x) => (x['house']! as num).toInt() == house);
  final sign = '${h['rashi']}';
  final si = _signs.indexOf(sign);
  final lord = si < 0 ? '—' : signLords[si];
  final planets =
      (h['planetary_positions']! as List).cast<Map<String, Object?>>();
  final aspects = aspectsOn(chart, house);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      final theme = Theme.of(context);
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        maxChildSize: 0.9,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text('House $house · $sign', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text('${chart['chart'] ?? ''} · sign lord $lord',
                style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            Text('Planets', style: theme.textTheme.titleSmall),
            if (planets.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('No planets in this house.'),
              ),
            for (final p in planets)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text([
                  '${p['planet']}',
                  if (p['is_retrograde'] == true) retroGlyph,
                  if (p['is_combust'] == true) 'combust',
                ].join(' ')),
                subtitle: Text([
                  formatValue(p['degree'], key: 'degree'),
                  if (p['nakshatra'] != null)
                    '${p['nakshatra']} pada ${p['pada'] ?? ''}',
                  if (p['nakshalord'] != null) 'star lord ${p['nakshalord']}',
                  if (p['dignity'] != null) '${p['dignity']}',
                ].join(' · ')),
              ),
            const SizedBox(height: 12),
            Text('Aspected by (Parashari graha drishti)',
                style: theme.textTheme.titleSmall),
            if (aspects.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('No full planetary aspects.'),
              ),
            for (final (name, from, n) in aspects)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(name),
                subtitle: Text('${_ord(n)} aspect from house $from'),
              ),
          ],
        ),
      );
    },
  );
}
