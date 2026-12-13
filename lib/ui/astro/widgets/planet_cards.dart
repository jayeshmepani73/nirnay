import 'package:flutter/material.dart';

import 'json_view.dart' show formatValue;
import 'record_cards.dart';

/// One body of a chart (planet, lagna or upagraha) as a compact card:
/// badge, name, sign and exact degree, house pill, dignity and state chips,
/// then nakshatra · pada and star lord side by side.
class PlanetPositionCard extends StatelessWidget {
  const PlanetPositionCard({required this.position, super.key});

  /// One `planetary_positions` entry with `_sign` and `_house` added.
  final Map<String, Object?> position;

  static String _str(Object? v) {
    final s = v == null ? '' : '$v'.trim();
    return s == 'null' ? '' : s;
  }

  @override
  Widget build(BuildContext context) {
    final p = position;
    final name = _str(p['planet']);
    final sign = _str(p['_sign']);
    final house = _str(p['_house']);
    final degree =
        p['degree'] == null ? '' : formatValue(p['degree'], key: 'degree');
    final nak = _str(p['nakshatra']);
    final pada = _str(p['pada']);
    final lord = _str(p['nakshalord']);
    final dignity = _str(p['dignity']);
    final dl = dignity.toLowerCase();
    final chips = <Widget>[
      if (dignity.isNotEmpty)
        TonePill(
          label: dignity,
          tone: switch (dl) {
            'exalted' || 'own' || 'moolatrikona' => StatusTone.good,
            'debilitated' || 'enemy' || 'great enemy' => StatusTone.caution,
            _ => StatusTone.neutral,
          },
          icon: Icons.workspace_premium_outlined,
        ),
      if (p['is_exalted'] == true && dl != 'exalted')
        const TonePill(
            label: 'Exalted',
            tone: StatusTone.good,
            icon: Icons.arrow_upward_rounded),
      if (p['is_debilitated'] == true && dl != 'debilitated')
        const TonePill(
            label: 'Debilitated',
            tone: StatusTone.caution,
            icon: Icons.arrow_downward_rounded),
      if (p['is_retrograde'] == true)
        const TonePill(
            label: 'Retrograde',
            tone: StatusTone.neutral,
            icon: Icons.replay_rounded),
      if (p['is_combust'] == true)
        const TonePill(
            label: 'Combust',
            tone: StatusTone.caution,
            icon: Icons.local_fire_department_outlined),
      if (p['is_vargottama'] == true)
        const TonePill(
            label: 'Vargottama',
            tone: StatusTone.good,
            icon: Icons.all_inclusive_rounded),
    ];
    final items = <(String, String)>[
      if (nak.isNotEmpty || pada.isNotEmpty)
        (
          'Nakshatra',
          [if (nak.isNotEmpty) nak, if (pada.isNotEmpty) 'Pada $pada']
              .join(' · ')
        ),
      if (lord.isNotEmpty) ('Star lord', lord),
    ];
    return RecordCardShell(
      accent: bodyTints[name],
      header: RecordHeader(
        title: name,
        subtitle: [if (sign.isNotEmpty) sign, if (degree.isNotEmpty) degree]
            .join(' · '),
        trailing: house.isEmpty ? null : HousePill(house: house),
      ),
      children: [
        if (chips.isNotEmpty) Wrap(spacing: 6, runSpacing: 6, children: chips),
        if (items.isNotEmpty) MetaGrid(items: items),
      ],
    );
  }
}

/// Every body of a chart as [PlanetPositionCard]s, one to three across.
class PlanetPositionCards extends StatelessWidget {
  const PlanetPositionCards({required this.positions, super.key});

  final List<Map<String, Object?>> positions;

  @override
  Widget build(BuildContext context) => RecordCardGrid(
        minCardWidth: 300,
        children: [
          for (final p in positions) PlanetPositionCard(position: p),
        ],
      );
}
