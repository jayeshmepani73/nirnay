import 'package:flutter/material.dart';

import '../kundli_controller.dart';
import '../widgets/cards.dart';
import '../widgets/kundli_chart.dart';
import '../widgets/plots.dart';
import 'area_screen.dart';

const _grahas = [
  'Sun',
  'Moon',
  'Mars',
  'Mercury',
  'Jupiter',
  'Venus',
  'Saturn'
];

double _n(Object? v) => (v as num?)?.toDouble() ?? 0;

Map<String, Object?> _m(Object? v) =>
    (v as Map?)?.cast<String, Object?>() ?? const {};

/// Shadbala, bhava bala, ashtakavarga, vimshopaka, ishta/kashta, avasthas.
class StrengthScreen extends StatelessWidget {
  const StrengthScreen({required this.controller, super.key});

  final KundliController controller;

  @override
  Widget build(BuildContext context) {
    const sb = 'Shadbala_Avasthas/Shadbala_Report';
    const av = 'Ashtakavarga/Ashtakavarga';
    const ik = 'Shadbala_Avasthas/Ishta_Kashta_Phala';
    return AreaScreen(
      controller: controller,
      title: 'Strength',
      sections: [
        sb,
        av,
        'Shadbala_Avasthas/Vimshopaka_Bala',
        ik,
        'Shadbala_Avasthas/Planetary_Avasthas_Enhanced',
        if (controller.files('Shadbala_Avasthas').contains('Avasthas_Classic'))
          'Shadbala_Avasthas/Avasthas_Classic',
      ],
      builders: const {
        sb: shadbalaVisuals,
        av: ashtakavargaVisuals,
        ik: ishtaKashtaVisuals,
      },
    );
  }
}

List<Widget> shadbalaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final totals = _m(d['Totals']);
  final analysis = _m(_m(d['Analysis'])['by_planet']);
  final b = _m(d['Breakdown']);
  double comp(String k, String p) {
    final v = b[k];
    final m = _m(v);
    return m.containsKey('total') ? _n(_m(m['total'])[p]) : _n(m[p]);
  }

  const comps = [
    'Sthana_Bala',
    'Dig_Bala',
    'Kala_Bala',
    'Cheshta_Bala',
    'Naisargika_Bala',
    'Drik_Bala'
  ];
  final strongest = totals.entries.isEmpty
      ? null
      : totals.entries.reduce((a, b) => _n(a.value) >= _n(b.value) ? a : b);
  final weakest = totals.entries.isEmpty
      ? null
      : totals.entries.reduce((a, b) => _n(a.value) <= _n(b.value) ? a : b);
  final bhava = _m(_m(d['Bhava_Bala'])['houses']);
  return [
    StatGrid(tiles: [
      if (strongest != null)
        StatTile(
            label: 'Strongest',
            value: strongest.key,
            caption: '${(_n(strongest.value) / 60).toStringAsFixed(2)} rupas',
            icon: Icons.trending_up),
      if (weakest != null)
        StatTile(
            label: 'Weakest',
            value: weakest.key,
            caption: '${(_n(weakest.value) / 60).toStringAsFixed(2)} rupas',
            icon: Icons.trending_down),
      StatTile(
        label: 'Above minimum',
        value:
            '${analysis.values.where((v) => _n(_m(v)['ratio_to_minimum']) >= 1).length}/${analysis.length}',
        icon: Icons.verified_outlined,
      ),
    ]),
    InfoCard(
      title: 'Shadbala (rupas) vs required minimum',
      icon: Icons.bar_chart,
      child: Column(children: [
        BarChartView(data: [
          for (final p in _grahas)
            if (totals.containsKey(p))
              Datum(bodyShort[p] ?? p, _n(totals[p]) / 60),
        ]),
        const SizedBox(height: 8),
        BarChartView(
          height: 140,
          reference: 1,
          referenceLabel: 'minimum',
          data: [
            for (final p in _grahas)
              if (analysis.containsKey(p))
                Datum(
                    bodyShort[p] ?? p, _n(_m(analysis[p])['ratio_to_minimum'])),
          ],
        ),
      ]),
    ),
    InfoCard(
      title: 'Six-fold components (% of strongest planet per bala)',
      icon: Icons.radar,
      child: Center(
        child: RadarChartView(
          axes: [for (final c in comps) c.replaceAll('_Bala', '')],
          maxValue: 100,
          series: {
            for (final p in _grahas)
              if (totals.containsKey(p))
                p: [
                  for (final c in comps)
                    _pct(comp(c, p), [for (final q in _grahas) comp(c, q)])
                ],
          },
        ),
      ),
    ),
    if (bhava.isNotEmpty)
      InfoCard(
        title: 'Bhava bala (rupas)',
        icon: Icons.home_outlined,
        child: BarChartView(data: [
          for (final e in bhava.entries)
            Datum('H${e.key}', _n(_m(e.value)['bhava_bala_rupas'])),
        ]),
      ),
  ];
}

List<Widget> ashtakavargaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final sav = _m(d['Sarvashtakavarga']);
  final bav = _m(d['Bhinnashtakavarga']);
  final scheme = Theme.of(context).colorScheme;
  final total = sav.values.fold<double>(0, (a, v) => a + _n(v));
  return [
    StatGrid(tiles: [
      StatTile(
          label: 'SAV total',
          value: total.toStringAsFixed(0),
          icon: Icons.functions),
      StatTile(
          label: 'Signs ≥ 28',
          value: '${sav.values.where((v) => _n(v) >= 28).length}/12',
          icon: Icons.thumb_up_alt_outlined),
    ]),
    InfoCard(
      title: 'Sarvashtakavarga by sign',
      icon: Icons.bar_chart,
      child: BarChartView(
        reference: 28,
        referenceLabel: '28',
        data: [for (var i = 0; i < 12; i++) Datum(signShort[i], _n(sav['$i']))],
      ),
    ),
    InfoCard(
      title: 'Bhinnashtakavarga bindus',
      icon: Icons.grid_on,
      child: DataTableCard(
        columns: const ['Planet', ...signShort],
        rows: [
          for (final e in bav.entries)
            [e.key, for (var i = 0; i < 12; i++) '${_m(e.value)['$i'] ?? ''}'],
        ],
        cellColor: (r, c, v) {
          final n = int.tryParse(v);
          if (c == 0 || n == null) {
            return null;
          }
          return Color.lerp(scheme.errorContainer, scheme.primaryContainer,
              (n / 8).clamp(0, 1));
        },
      ),
    ),
  ];
}

List<Widget> ishtaKashtaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    InfoCard(
      title: 'Ishta vs Kashta phala',
      icon: Icons.compare_arrows,
      child: LineChartView(
        xLabels: [for (final p in d.keys) bodyShort[p] ?? p],
        series: {
          'Ishta': [for (final v in d.values) _n(_m(v)['Ishta_Phala'])],
          'Kashta': [for (final v in d.values) _n(_m(v)['Kashta_Phala'])],
        },
      ),
    ),
  ];
}

double _pct(double v, List<double> all) {
  final m = all.fold<double>(0, (a, b) => b > a ? b : a);
  return m <= 0 ? 0 : v / m * 100;
}
