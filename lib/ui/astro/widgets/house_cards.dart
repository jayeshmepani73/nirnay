import 'package:flutter/material.dart';

import 'humanize.dart';
import 'json_view.dart' show formatValue;
import 'kundli_chart.dart' show signNames;
import 'record_cards.dart';

/// `Taurus 11° 52' 14.02"` for an absolute `[deg, min, sec]` longitude;
/// the degree and minute are whole numbers, so splitting off the sign is
/// exact. Seconds keep two decimals.
String signDmsText(Object? lon) {
  if (lon is List &&
      lon.length == 3 &&
      lon.every((e) => e is num) &&
      (lon[0] as num) == (lon[0] as num).truncate() &&
      (lon[1] as num) == (lon[1] as num).truncate()) {
    final deg = (lon[0] as num).toInt() % 360;
    final sign = signNames[deg ~/ 30];
    return "$sign ${deg % 30}° ${(lon[1] as num).toInt()}' "
        '${(lon[2] as num).toStringAsFixed(2)}"';
  }
  if (lon is num) return signDegreeText(lon);
  return lon == null ? '—' : formatValue(lon, key: 'longitude');
}

/// `Aquarius 7° 57' 57.93"` for an absolute longitude in decimal degrees.
String signDegreeText(num lon) {
  final l = lon % 360;
  final sign = l ~/ 30;
  final inSign = l - sign * 30;
  final d = inSign.floor();
  final mFull = (inSign - d) * 60;
  final m = mFull.floor();
  final sec = (mFull - m) * 60;
  return "${signNames[sign]} $d° $m' ${sec.toStringAsFixed(2)}\"";
}

/// One body inside a house: badge, name, position, nakshatra line and an
/// optional strength bar.
class OccupantRow extends StatelessWidget {
  const OccupantRow({required this.body, super.key});

  final Map<String, Object?> body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = '${body['planet'] ?? body['name'] ?? ''}';
    final nak = body['nakshatra'];
    final pada = body['pada'];
    final lord = body['nakshalord'];
    final details = [
      if (nak != null) '$nak',
      if (pada != null) 'Pada $pada',
      if (lord != null) 'Lord $lord',
    ].join(' · ');
    final bala = body['bhava_bala'];
    final desc = body['strength_desc'];
    final tint = recordTint(context, name);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RecordBadge(name: name, size: 28),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: displayText(name),
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  if (body['longitude'] != null)
                    TextSpan(
                      text: '  ${signDmsText(body['longitude'])}',
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ]),
                softWrap: true,
                style: theme.textTheme.bodyMedium,
              ),
              if (details.isNotEmpty)
                Text(details,
                    softWrap: true,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              if (bala is num) ...[
                const SizedBox(height: 4),
                Tooltip(
                  message: 'Bhava bala $bala',
                  child: Row(children: [
                    Expanded(
                      flex: 3,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (bala / 100).clamp(0, 1).toDouble(),
                          minHeight: 6,
                          color: tint,
                          backgroundColor: tint.withValues(alpha: 0.15),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      flex: 2,
                      child: Text(
                        'Bhava bala ${desc ?? formatValue(bala)}',
                        softWrap: true,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ]),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A Bhava Chalit house: number badge, cusp sign and degree, midpoint, and
/// every occupant with its position and bhava bala.
class BhavaHouseCard extends StatelessWidget {
  const BhavaHouseCard({required this.house, super.key});

  final Map<String, Object?> house;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final n = house['house'];
    final occupants = [
      for (final p in (house['planetary_positions'] as List?) ?? const [])
        if (p is Map) p.map((k, v) => MapEntry('$k', v)),
    ];
    const known = {
      'house',
      'cusp_longitude',
      'cusp_sign',
      'planetary_positions',
      'midpoint_longitude',
    };
    final extra = [
      for (final e in house.entries)
        if (!known.contains(e.key))
          (humanize(e.key), formatValue(e.value, key: e.key)),
    ];
    return RecordCardShell(
      header: RecordHeader(
        title: 'House $n',
        subtitle:
            house['cusp_sign'] == null ? null : '${house['cusp_sign']} cusp',
        trailing: TonePill(
          label: occupants.isEmpty
              ? 'Empty'
              : '${occupants.length} '
                  '${occupants.length == 1 ? 'body' : 'bodies'}',
          tone: occupants.isEmpty ? StatusTone.muted : StatusTone.neutral,
        ),
      ),
      children: [
        MetaGrid(items: [
          if (house.containsKey('cusp_longitude'))
            ('Cusp', signDmsText(house['cusp_longitude'])),
          if (house.containsKey('midpoint_longitude'))
            ('Midpoint', signDmsText(house['midpoint_longitude'])),
          ...extra,
        ]),
        if (occupants.isNotEmpty) ...[
          Divider(
              height: 1,
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4)),
          for (final o in occupants) OccupantRow(body: o),
        ],
      ],
    );
  }
}

/// The twelve houses of a chart as small tiles (three across on phones):
/// house number and sign, then the occupants as tinted chips.
class HouseOccupancyGrid extends StatelessWidget {
  const HouseOccupancyGrid({required this.houses, super.key});

  /// Each `{house, rashi, planetary_positions}` from a chart export.
  final List<Map<String, Object?>> houses;

  @override
  Widget build(BuildContext context) => RecordCardGrid(
        minCardWidth: 104,
        spacing: 6,
        equalHeight: true,
        children: [for (final h in houses) _HouseTile(house: h)],
      );
}

class _HouseTile extends StatelessWidget {
  const _HouseTile({required this.house});

  final Map<String, Object?> house;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bodies = [
      for (final p in (house['planetary_positions'] as List?) ?? const [])
        if (p is Map) '${p['planet']}',
    ];
    final first = house['house'] == 1;
    final c = theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
      decoration: BoxDecoration(
        color: first
            ? c.withValues(alpha: 0.10)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: first
                ? c.withValues(alpha: 0.5)
                : theme.colorScheme.outlineVariant.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('House ${house['house']}',
              style: theme.textTheme.labelSmall?.copyWith(
                  color: c, fontWeight: FontWeight.w800, letterSpacing: 0.4)),
          Text(displayText('${house['rashi'] ?? ''}'),
              softWrap: true,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          if (bodies.isEmpty)
            Text('Empty',
                style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant
                        .withValues(alpha: 0.7)))
          else
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final b in bodies) _BodyChip(name: b),
              ],
            ),
        ],
      ),
    );
  }
}

class _BodyChip extends StatelessWidget {
  const _BodyChip({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final c = recordTint(context, name);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: c.withValues(alpha: 0.45)),
      ),
      child: Text(displayText(name),
          softWrap: true,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: c, fontWeight: FontWeight.w700, height: 1.2)),
    );
  }
}
