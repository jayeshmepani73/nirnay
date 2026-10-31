import 'package:flutter/material.dart';

import '../kundli_controller.dart';
import '../widgets/cards.dart';
import '../widgets/json_view.dart';
import 'area_screen.dart';

const doshaFile = 'Doshas/Dosha_Analysis';

/// Mangal, Pitra and Kaalsarp dosha: a status tile per dosha, then a card
/// with its description, details, effects and remedies.
List<Widget> doshaVisuals(BuildContext context, Object? data) {
  if (data is! Map) return const [];
  final scheme = Theme.of(context).colorScheme;
  final entries = [
    for (final e in data.entries)
      if (e.value is Map) (e.key.toString(), e.value as Map),
  ];
  return [
    StatGrid(tiles: [
      for (final (k, v) in entries)
        StatTile(
          label: prettyKey(k),
          value: v['Has_Dosha'] == true ? 'Present' : 'Absent',
          caption: v['Status']?.toString() ?? v['Type']?.toString(),
          color: v['Has_Dosha'] == true ? scheme.error : Colors.green.shade700,
          icon: v['Has_Dosha'] == true
              ? Icons.warning_amber_rounded
              : Icons.check_circle_outline,
        ),
    ]),
    for (final (k, v) in entries)
      InfoCard(
        title: prettyKey(k),
        subtitle: v['Description']?.toString(),
        icon: Icons.shield_moon_outlined,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KeyValueTable(rows: [
              for (final e in v.entries)
                if (e.value is! Map &&
                    e.value is! List &&
                    e.key != 'Description')
                  (prettyKey(e.key), formatValue(e.value, key: '${e.key}')),
            ]),
            for (final e in v.entries)
              if (e.value is List)
                BulletList(items: [
                  for (final i in e.value as List) i.toString(),
                ]),
            for (final e in v.entries)
              if (e.value is Map)
                SectionAccordion(
                  title: prettyKey(e.key),
                  icon: Icons.spa_outlined,
                  children: [
                    KeyValueTable(rows: [
                      for (final r in (e.value as Map).entries)
                        (prettyKey(r.key), formatValue(r.value)),
                    ]),
                  ],
                ),
          ],
        ),
      ),
  ];
}

/// The Doshas area.
class DoshaScreen extends StatelessWidget {
  const DoshaScreen({required this.controller, super.key});

  final KundliController controller;

  @override
  Widget build(BuildContext context) => AreaScreen(
        controller: controller,
        title: 'Doshas',
        folders: const ['Doshas'],
        builders: const {doshaFile: doshaVisuals},
      );
}
