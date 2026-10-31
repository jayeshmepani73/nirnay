import 'package:flutter/material.dart';

import '../kundli_controller.dart';
import '../widgets/cards.dart';
import '../widgets/json_view.dart';
import '../widgets/plots.dart';

/// Yogas the engine found, per divisional chart, with search.
class YogasScreen extends StatefulWidget {
  const YogasScreen({required this.controller, super.key});

  final KundliController controller;

  @override
  State<YogasScreen> createState() => _YogasScreenState();
}

class _YogasScreenState extends State<YogasScreen> {
  String _varga = 'D1';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final vargas = c.files('Divisional_Charts');
    final byVarga = <String, List<Map<String, Object?>>>{
      for (final v in vargas)
        v: (((c.read('Divisional_Charts/$v') as Map?)?['yogas'] as List?) ??
                const [])
            .cast<Map<String, Object?>>(),
    };
    final list = (byVarga[_varga] ?? const [])
        .where((y) =>
            _query.isEmpty ||
            '${y['name']} ${y['description'] ?? ''}'
                .toLowerCase()
                .contains(_query))
        .toList();
    final total = byVarga.values.fold<int>(0, (a, l) => a + l.length);
    return Scaffold(
      appBar: AppBar(title: const Text('Yogas')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
        children: [
          StatGrid(tiles: [
            StatTile(
                label: 'In $_varga',
                value: '${byVarga[_varga]?.length ?? 0}',
                icon: Icons.auto_awesome),
            StatTile(
                label: 'All charts',
                value: '$total',
                icon: Icons.layers_outlined),
          ]),
          InfoCard(
            title: 'Yogas per chart',
            icon: Icons.bar_chart,
            child: HBarChartView(data: [
              for (final e in byVarga.entries)
                Datum(e.key, e.value.length.toDouble()),
            ]),
          ),
          ChipWrap(
              labels: vargas,
              selected: _varga,
              onSelected: (v) => setState(() => _varga = v)),
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search yogas',
                  border: OutlineInputBorder()),
              onChanged: (v) => setState(() => _query = v.toLowerCase()),
            ),
          ),
          if (list.isEmpty) const EmptyState(message: 'No matching yogas.'),
          for (final y in list)
            SectionAccordion(
              title: '${y['name']}',
              icon: Icons.auto_awesome,
              children: [
                if (y['description'] != null)
                  Text(displayText('${y['description']}')),
                const SizedBox(height: 8),
                KeyValueTable(rows: [
                  for (final e in y.entries)
                    if (e.key != 'name' &&
                        e.key != 'description' &&
                        e.value != null)
                      (prettyKey(e.key), formatValue(e.value)),
                ]),
              ],
            ),
        ],
      ),
    );
  }
}
