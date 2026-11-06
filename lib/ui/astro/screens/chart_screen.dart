import 'package:flutter/material.dart';

import '../kundli_controller.dart';
import '../widgets/cards.dart';
import '../widgets/json_view.dart';
import '../widgets/house_details.dart';
import '../widgets/kundli_chart.dart';
import '../widgets/varga_stepper.dart';

/// Rasi and divisional charts: North/South toggle, varga chips, planet and
/// house tables and the chart's yogas.
class ChartScreen extends StatefulWidget {
  const ChartScreen(
      {required this.controller,
      super.key,
      this.initialStyle = ChartStyle.north});

  final KundliController controller;
  final ChartStyle initialStyle;

  @override
  State<ChartScreen> createState() => _ChartScreenState();
}

class _ChartScreenState extends State<ChartScreen> {
  late ChartStyle _style = widget.initialStyle;
  String _varga = 'D1';
  ChartOrigin _origin = ChartOrigin.lagna;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: widget.controller, builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final c = widget.controller;
    final vargas = c.files('Divisional_Charts');
    final chart = c.chart(_varga);
    final base = c.read('Divisional_Charts/$_varga');
    return Scaffold(
      appBar: AppBar(title: Text('Chart · $_varga')),
      body: base == null
          ? const EmptyState(message: 'Generate the kundli first.')
          : ListView(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SegmentedButton<ChartStyle>(
                      segments: const [
                        ButtonSegment(
                            value: ChartStyle.north,
                            label: Text('North Indian')),
                        ButtonSegment(
                            value: ChartStyle.south,
                            label: Text('South Indian')),
                      ],
                      selected: {_style},
                      onSelectionChanged: (s) =>
                          setState(() => _style = s.first),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                VargaStepper(
                  vargas: vargas,
                  selected: _varga,
                  onSelected: (v) => setState(() => _varga = v),
                ),
                BirthTimeTuner(controller: c),
                if (chart == null)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else ...[
                  InfoCard(
                    title: '${chart['chart']} chart',
                    subtitle:
                        '${chart['system'] ?? ''} · ${chart['ayanamsa'] ?? ''}'
                        ' · tap a house for details',
                    icon: Icons.grid_view_rounded,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ChartOriginToggle(
                              value: _origin,
                              moonOk: moonSignOf(chart) != null,
                              onChanged: (o) => setState(() => _origin = o),
                            ),
                            const SizedBox(height: 8),
                            KundliChart(
                              data: reorientChart(
                                  KundliChartData.fromExport(chart), _origin,
                                  moonSign: moonSignOf(chart)),
                              style: _style,
                              onHouseTap: (h) =>
                                  showHouseDetails(context, chart, h),
                            ),
                            const SizedBox(height: 12),
                            const KundliChartLegend(),
                          ],
                        ),
                      ),
                    ),
                  ),
                  InfoCard(
                    title: 'Positions (DMS)',
                    icon: Icons.straighten,
                    child: ChartDmsList(chart: chart),
                  ),
                  _stats(context, chart),
                  InfoCard(
                    title: 'Planets',
                    icon: Icons.public,
                    child: _planetTable(chart),
                  ),
                  InfoCard(
                    title: 'Houses',
                    icon: Icons.home_work_outlined,
                    child: _houseTable(chart),
                  ),
                  _yogas(chart),
                ],
              ],
            ),
    );
  }

  List<Map<String, Object?>> _positions(Map<String, Object?> chart) => [
        for (final h in (chart['houses']! as List).cast<Map<String, Object?>>())
          for (final p in (h['planetary_positions']! as List)
              .cast<Map<String, Object?>>())
            {...p, '_house': h['house'], '_sign': h['rashi']},
      ];

  Widget _stats(BuildContext context, Map<String, Object?> chart) {
    final pos = _positions(chart);
    Map<String, Object?>? find(String n) =>
        pos.where((p) => p['planet'] == n).firstOrNull;
    final asc = find('Asc');
    final moon = find('Moon');
    final sun = find('Sun');
    final retro = pos
        .where((p) => p['is_retrograde'] == true)
        .map((p) => p['planet'])
        .toList();
    final yogas = (chart['yogas'] as List?)?.length ?? 0;
    return StatGrid(tiles: [
      StatTile(
          label: 'Ascendant',
          value: '${asc?['_sign'] ?? '—'}',
          caption: '${asc?['nakshatra'] ?? ''}',
          icon: Icons.north_east),
      StatTile(
          label: 'Moon sign',
          value: '${moon?['_sign'] ?? '—'}',
          caption: '${moon?['nakshatra'] ?? ''} ${moon?['pada'] ?? ''}',
          icon: Icons.nightlight_round),
      StatTile(
          label: 'Sun sign',
          value: '${sun?['_sign'] ?? '—'}',
          caption: '${sun?['nakshatra'] ?? ''}',
          icon: Icons.wb_sunny_outlined),
      StatTile(
          label: 'Retrograde',
          value: '${retro.length}',
          caption: retro.join(', '),
          icon: Icons.replay),
      StatTile(label: 'Yogas', value: '$yogas', icon: Icons.auto_awesome),
    ]);
  }

  Widget _planetTable(Map<String, Object?> chart) {
    final pos = _positions(chart);
    final theme = Theme.of(context).colorScheme;
    return DataTableCard(
      columns: const [
        'Body',
        'Sign',
        'House',
        'Degree',
        'Nakshatra',
        'Pada',
        'Star lord',
        'Dignity',
        'Flags'
      ],
      rows: [
        for (final p in pos)
          [
            '${p['planet']}',
            '${p['_sign']}',
            '${p['_house']}',
            formatValue(p['degree'], key: 'degree'),
            '${p['nakshatra'] ?? ''}',
            '${p['pada'] ?? ''}',
            '${p['nakshalord'] ?? ''}',
            '${p['dignity'] ?? ''}',
            [
              if (p['is_retrograde'] == true) 'R',
              if (p['is_combust'] == true) 'C',
              if (p['is_vargottama'] == true) 'V',
              if (p['is_exalted'] == true) 'Ex',
              if (p['is_debilitated'] == true) 'Db',
            ].join(' '),
          ],
      ],
      cellColor: (r, c, v) => c == 7
          ? switch (v) {
              'Exalted' || 'Own' || 'Moolatrikona' => theme.primaryContainer,
              'Debilitated' || 'Enemy' || 'Great Enemy' => theme.errorContainer,
              _ => null,
            }
          : null,
    );
  }

  Widget _houseTable(Map<String, Object?> chart) => DataTableCard(
        columns: const ['House', 'Sign', 'Occupants'],
        rows: [
          for (final h
              in (chart['houses']! as List).cast<Map<String, Object?>>())
            [
              '${h['house']}',
              '${h['rashi']}',
              (h['planetary_positions']! as List)
                  .map((p) => (p as Map)['planet'])
                  .join(', '),
            ],
        ],
      );

  Widget _yogas(Map<String, Object?> chart) {
    final yogas =
        (chart['yogas'] as List?)?.cast<Map<String, Object?>>() ?? const [];
    return InfoCard(
      title: 'Yogas in $_varga (${yogas.length})',
      icon: Icons.auto_awesome,
      child: yogas.isEmpty
          ? const Text('No yogas formed in this chart.')
          : Column(
              children: [
                for (final y in yogas)
                  LeveledExpansion(
                    tilePadding: EdgeInsets.zero,
                    title: Text(displayText('${y['name']}')),
                    subtitle: y['category'] == null
                        ? null
                        : Text(displayText('${y['category']}')),
                    children: [
                      for (final e in y.entries)
                        if (e.key != 'name' && e.value != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: KeyValueTable(rows: [
                              (prettyKey(e.key), formatValue(e.value))
                            ]),
                          ),
                    ],
                  ),
              ],
            ),
    );
  }
}
