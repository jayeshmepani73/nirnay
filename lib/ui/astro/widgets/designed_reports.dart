import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../auto_view.dart';

import 'cards.dart';
import 'house_cards.dart';
import 'humanize.dart';
import 'kundli_chart.dart';
import 'report_scope.dart';
import 'varga_stepper.dart';
import 'match_visuals.dart';
import 'plots.dart';
import 'record_cards.dart';
import 'timeline.dart';

// Purpose-built layouts for the reports that used to fall back to the
// generic view. Every value carries a label and, where it has one, a unit.

Map<String, Object?> _m(Object? v) =>
    v is Map ? v.map((k, x) => MapEntry('$k', x)) : const {};

List<Object?> _l(Object? v) => v is List ? v : const [];

/// Plain text for a value.
String _s(Object? v) => switch (v) {
      null => '—',
      true => 'Yes',
      false => 'No',
      final double d => d.toStringAsFixed(2),
      final List<Object?> l => l.isEmpty ? 'None' : l.map(_s).join(', '),
      final Map<dynamic, dynamic> m => _mapText(m),
      _ => displayText('$v'),
    };

/// Nested map values as readable phrases (`Active: No`, not `{Active: false}`).
String _mapText(Map<dynamic, dynamic> m) {
  final entries = [
    for (final e in m.entries)
      if (_scalarish(e.value) || e.value is Map || e.value is List)
        (humanize('${e.key}'), _s(e.value)),
  ];
  if (entries.isEmpty) return '—';
  if (entries.length == 1) {
    final (k, v) = entries.first;
    // Bool flags often carry the meaning in the key alone.
    if (v == 'Yes' || v == 'No') return '$k · $v';
    return '$k $v';
  }
  return [for (final (k, v) in entries) '$k: $v'].join(' · ');
}

String _num(Object? v, String unit, {int digits = 1}) =>
    v is num ? '${v.toStringAsFixed(v is int ? 0 : digits)} $unit' : _s(v);

/// `Leo 12° 34′` for an absolute sidereal longitude.
String lonText(num lon) {
  final l = lon % 360;
  final sign = l ~/ 30;
  final inSign = l - sign * 30;
  final d = inSign.floor();
  final m = ((inSign - d) * 60).floor();
  return '${signNames[sign]} $d° ${m.toString().padLeft(2, '0')}′';
}

/// Sign and degree for a longitude, else plain text.
String _lon(Object? v, [Object? fallback]) =>
    v is num ? lonText(v) : _s(fallback ?? v);

String _yes(Object? flag, Object? aspect) => flag != true
    ? 'No'
    : aspect == null
        ? 'Yes'
        : 'Yes (${_s(aspect)})';

String _or(String s, String empty) => s.isEmpty ? empty : s;

String _good(Object? v) => v == true ? 'Good' : 'Weak';

String _unitCol(String c) => c == 'Class' ? c : '$c (units)';

String _argalaLine(String house, Map<String, Object?> v) =>
    '${_ordinal(house)}: ${_s(v['planets'])} (strength ${_s(v['strength'])})';

String _linkLine(Map<String, Object?> l) =>
    '${_s(l['natal_planet'])} in ${_s(l['sign'])} (${_s(l['type'])})';

String _ordinal(Object? n) {
  final i = n is num ? n.toInt() : int.tryParse('$n');
  if (i == null) {
    return _s(n);
  }
  final suffix = (i % 100 >= 11 && i % 100 <= 13)
      ? 'th'
      : switch (i % 10) { 1 => 'st', 2 => 'nd', 3 => 'rd', _ => 'th' };
  return '$i$suffix';
}

String _house(Object? n) => n == null ? '—' : '${_ordinal(n)} house';

/// A card with a short explanation line above its content.
Widget _card(String title, IconData icon, List<Widget> body,
        {String? subtitle}) =>
    InfoCard(
      title: title,
      subtitle: subtitle,
      icon: icon,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, w) in body.indexed) ...[
            if (i > 0) const SizedBox(height: 10),
            w,
          ],
        ],
      ),
    );

/// A small heading inside a card.
class _Sub extends StatelessWidget {
  const _Sub(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );
}

Widget _empty(String what) => EmptyState(message: what);

/// Named records (a planet, a house, a dhatu …) with their fields, as
/// [RecordCard]s: name in the header, yes/no fields as pills, the rest in a
/// two- or three-column grid. Replaces a heading over a one-column table.
Widget _entityCards(List<(String, List<(String, String)>)> records) =>
    RecordCardGrid(children: [
      for (final (name, fields) in records)
        RecordCard(
          columns: ['Name', for (final (k, _) in fields) k],
          row: [name, for (final (_, v) in fields) v],
          identityColumn: 0,
        ),
    ]);

// ---------------------------------------------------------------- Jaimini

const _charaMeaning = {
  'Atmakaraka': 'Soul, the self',
  'Amatyakaraka': 'Career, advisers',
  'Bhratrikaraka': 'Siblings, courage',
  'Matrikaraka': 'Mother, home',
  'Putrakaraka': 'Children, intellect',
  'Gnatikaraka': 'Rivals, illness',
  'Darakaraka': 'Spouse, partners',
};

List<Widget> charaKarakaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    _card(
        'Chara karakas',
        Icons.diversity_3_outlined,
        [
          StatGrid(tiles: [
            for (final e in d.entries)
              StatTile(
                  label: humanize(e.key),
                  value: _s(e.value),
                  caption: _charaMeaning[e.key]),
          ]),
        ],
        subtitle: 'Planets ranked by degree; each signifies one area of life'),
  ];
}

List<Widget> sthiraKarakaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    _card('Sthira (fixed) karakas', Icons.family_restroom_outlined, [
      DataTableCard(columns: const [
        'Relation',
        'Karaka planet'
      ], rows: [
        for (final e in d.entries) [humanize(e.key), _s(e.value)],
      ]),
    ]),
  ];
}

List<Widget> jaiminiAdvancedVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final trinity = ['Brahma', 'Rudra', 'Maheshwara'];
  final lon = _m(d['Longevity_3Pairs']);
  final kk = _m(d['Karakamsha_Info']);
  final yogada = _l(d['Yogada']).map(_m).toList();
  return [
    _card('Trinity of longevity', Icons.change_history_outlined, [
      StatGrid(tiles: [
        for (final t in trinity)
          if (d[t] != null) StatTile(label: t, value: _s(_m(d[t])['planet'])),
      ]),
      for (final t in trinity)
        if (_m(d[t])['reasoning'] != null)
          Text('$t: ${_s(_m(d[t])['reasoning'])}',
              style: Theme.of(context).textTheme.bodySmall),
    ]),
    if (lon.isNotEmpty)
      ScoreHero(
        title: 'Longevity by three pairs',
        score: _s(lon['final_longevity']),
        outOf: '',
        verdict: _s(lon['final_longevity']),
        pass: lon['final_longevity'] == 'Long',
        lines: [
          for (final e in _m(lon['indications']).entries)
            '${_pairName(e.key)}: ${_s(e.value)}',
        ],
      ),
    if (kk.isNotEmpty)
      _card('Karakamsha', Icons.my_location_outlined, [
        StatGrid(tiles: [
          StatTile(label: 'Atmakaraka', value: _s(kk['Atmakaraka'])),
          StatTile(label: 'Karakamsha sign', value: _s(kk['Karakamsha_Sign'])),
          StatTile(
              label: 'Swamsha sign',
              value: _s(kk['Swamsha_Sign']),
              caption: kk['Swamsha_Sign_ID'] is num
                  ? 'Sign number ${kk['Swamsha_Sign_ID']} of 12'
                  : null),
        ]),
      ]),
    if (yogada.isNotEmpty)
      _card('Yogada planets', Icons.auto_awesome_outlined, [
        DataTableCard(columns: [
          'Planet',
          for (final k in yogada.first.keys)
            if (k != 'planet') humanize(k),
        ], rows: [
          for (final y in yogada)
            [
              _s(y['planet']),
              for (final k in yogada.first.keys)
                if (k != 'planet') _s(y[k]),
            ],
        ]),
      ]),
  ];
}

String _pairName(String k) => switch (k) {
      'LL_8L' => 'Lagna lord and 8th lord',
      'Moon_Saturn' => 'Moon and Saturn',
      'Lagna_HL' => 'Lagna and Hora lagna',
      _ => humanize(k),
    };

/// AL, Amsha lagna, Karakamsha, Upapada and Trinity transit reports.
List<Widget> jaiminiTransitVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final transits = d['Transits'];
  final anchors = {
    for (final e in d.entries)
      if (e.key != 'Transits') e.key: e.value,
  };
  final rows = <List<String>>[];
  final effects = <String>[];
  var houseKey = '';
  if (transits is Map) {
    for (final e in _m(transits).entries) {
      final t = e.value;
      if (t is List) {
        rows.add([e.key, '—', _s(t)]);
        continue;
      }
      final r = _m(t);
      houseKey = r.keys.firstWhere((k) => k.startsWith('House_From'),
          orElse: () => houseKey);
      final flag = r.entries
          .where((x) => x.value is bool)
          .map((x) => '${humanize(x.key)}: ${_s(x.value)}')
          .join(' · ');
      rows.add([e.key, _house(r[houseKey]), _or(flag, '—')]);
      effects.addAll(_l(r['Effects']).map(_s));
    }
  }
  final ref = houseKey.isEmpty
      ? 'House'
      : 'House from ${houseKey.replaceFirst('House_From_', '')}';
  return [
    _card('Reference points', Icons.place_outlined, [
      StatGrid(tiles: [
        for (final e in anchors.entries)
          StatTile(label: humanize(e.key), value: _s(e.value)),
      ]),
    ]),
    _card('Transits over these points', Icons.public_outlined, [
      if (rows.isEmpty)
        _empty('No slow planet activates these points right now.')
      else
        DataTableCard(columns: ['Planet', ref, 'Status'], rows: rows),
      if (effects.isNotEmpty) BulletList(items: effects),
    ]),
  ];
}

List<Widget> argalaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  String side(Object? v) {
    final parts = [
      for (final e in _m(v).entries) _argalaLine(e.key, _m(e.value)),
    ];
    return parts.isEmpty ? 'None' : parts.join('\n');
  }

  return [
    _card('Argala (planetary intervention) by sign', Icons.swap_horiz, [
      Text(
          'Argala comes from planets in the 2nd, 4th, 11th and 5th from a '
          'sign; virodhargala from the 12th, 10th, 3rd and 9th obstructs it.',
          style: Theme.of(context).textTheme.bodySmall),
      DataTableCard(columns: const [
        'Sign',
        'Argala (house from sign: planets)',
        'Obstructed by',
        'Net argala'
      ], rows: [
        for (final e in d.entries)
          [
            e.key,
            side(_m(e.value)['Argala']),
            side(_m(e.value)['Virodhargala']),
            _s(_m(e.value)['Net_Argala']),
          ],
      ]),
    ]),
  ];
}

List<Widget> shoolaDashaVisuals(BuildContext context, Object? data) {
  final rows = _l(data).map(_m).toList();
  return [
    _card(
        'Shoola dasha',
        Icons.timeline,
        [
          TimelineStrip(periods: [
            for (final r in rows)
              Period(
                  label: _s(r['sign']),
                  start: (r['start_age'] as num?)?.toDouble() ?? 0,
                  end: (r['end_age'] as num?)?.toDouble() ?? 0,
                  startText: _num(r['start_age'], 'yrs'),
                  endText: _num(r['end_age'], 'yrs')),
          ]),
          DataTableCard(columns: const [
            'Sign',
            'From age (years)',
            'To age (years)',
            'Length (years)'
          ], rows: [
            for (final r in rows)
              [
                _s(r['sign']),
                _num(r['start_age'], 'yrs'),
                _num(r['end_age'], 'yrs'),
                _num(r['duration'], 'yrs'),
              ],
          ]),
        ],
        subtitle: 'Sign periods, by age'),
  ];
}

List<Widget> vargaDeityVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final cols = <String>[];
  for (final r in d.values) {
    for (final k in _m(r).keys) {
      if (!cols.contains(k)) {
        cols.add(k);
      }
    }
  }
  return [
    _card('Deities of each divisional chart', Icons.temple_hindu_outlined, [
      DataTableCard(columns: [
        'Planet',
        for (final c in cols) '$c deity',
      ], rows: [
        for (final e in d.entries)
          [e.key, for (final c in cols) _s(_m(e.value)[c])],
      ]),
    ]),
  ];
}

// --------------------------------------------------------------------- KP

List<Widget> kpHoraryVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final ay = _m(d['ayanamsa']);
  return [
    _card('KP horary chart', Icons.casino_outlined, [
      StatGrid(tiles: [
        StatTile(
            label: 'Horary number',
            value: _s(d['seed']),
            caption: 'Chosen from 1 to 249'),
        if (d['asc'] is num)
          StatTile(label: 'Ascendant', value: lonText(d['asc']! as num)),
        StatTile(
            label: 'Ayanamsa',
            value: ay['degree'] is num
                ? '${(ay['degree']! as num).toStringAsFixed(4)}°'
                : '—',
            caption: _s(ay['name'])),
      ]),
      DataTableCard(columns: const [
        'Planet',
        'Sign and degree'
      ], rows: [
        for (final e in _m(d['planets']).entries)
          [e.key, _lon(e.value, e.value)],
      ]),
    ]),
  ];
}

// -------------------------------------------------------------- Nadi/Bhrigu

List<Widget> bhriguNandiVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    _card('Bhrigu Nandi Nadi transit links', Icons.link, [
      DataTableCard(columns: const [
        'Transit planet',
        'In sign',
        'Speed',
        'Links to natal planets'
      ], rows: [
        for (final e in d.entries)
          [
            e.key,
            _s(_m(e.value)['transit_sign']),
            _s(_m(e.value)['transit_type']),
            [
              for (final l in _l(_m(e.value)['links']).map(_m)) _linkLine(l),
            ].join('\n'),
          ],
      ]),
    ]),
  ];
}

List<Widget> bhriguProgressionVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    for (final e in d.entries)
      _card('Age ${_s(_m(e.value)['Progression_Age'])} years',
          Icons.cake_outlined, [
        DataTableCard(columns: const [
          'Planet',
          'Natal sign',
          'Progressed sign',
          'Effect'
        ], rows: [
          for (final p in _m(_m(e.value)['Progressed_Positions']).entries)
            [
              p.key,
              _s(_m(p.value)['Natal_Sign']),
              _s(_m(p.value)['Progressed_Sign']),
              _l(_m(p.value)['Effects']).map(_s).join('\n'),
            ],
        ]),
      ]),
  ];
}

List<Widget> nadiAmshaProgressionVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    _card('Nadi amsha (1/600 of a sign) positions', Icons.grain, [
      DataTableCard(columns: const [
        'Planet',
        'Sign and degree',
        'Nadi amsha (of 600)'
      ], rows: [
        for (final e in d.entries)
          [
            e.key,
            _lon(_m(e.value)['longitude'], _m(e.value)['sign']),
            '${_s(_m(e.value)['nadiamsa_600_index'])} of 600',
          ],
      ]),
    ]),
  ];
}

List<Widget> nadiAmsaProjectionVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final a = _m(d['Nadi_Amsa_D150_Chart_Projection']);
  final b = _m(d['Ardha_Nadi_Amsa_D300_Chart_Projection']);
  return [
    _card('Nadi amsa of the ascendant', Icons.blur_circular, [
      StatGrid(tiles: [
        StatTile(
            label: 'Nadi (D150)',
            value: _s(a['nadi_name']),
            caption: 'Number ${_s(a['nadi_index'])} of 150'),
        StatTile(
            label: 'D150 sign',
            value: _s(a['d150_varga_sign']),
            caption: _num(a['d150_varga_degree'], '° in sign', digits: 2)),
        StatTile(
            label: 'D300 sign',
            value: _s(b['d300_varga_sign']),
            caption: _num(b['d300_varga_degree'], '° in sign', digits: 2)),
      ]),
    ]),
  ];
}

List<Widget> nadiConnectionVisuals(BuildContext context, Object? data) => [
      for (final e in _m(data).entries)
        _card(
            switch (e.key) {
              'Trine_Connections_1_5_9' => 'Trine links (1st, 5th, 9th)',
              'Opposition_Pairs_1_7' => 'Opposition pairs (1st, 7th)',
              _ => humanize(e.key),
            },
            Icons.hub_outlined,
            [
              if (_l(e.value).isEmpty)
                _empty('None in this chart.')
              else
                ChipWrap(labels: _l(e.value).map(_s).toList()),
            ]),
    ];

/// Directional and navamsa-tulya transit reports.
List<Widget> nadiTransitVisuals(BuildContext context, Object? data) {
  final t = _m(_m(data)['Transits']);
  if (t.isEmpty) {
    return [
      _card('Transits', Icons.public_outlined,
          [_empty('No planet triggers this method right now.')]),
    ];
  }
  final keys = <String>{
    for (final v in t.values)
      for (final k in _m(v).keys)
        if (k != 'Effects') k,
  }.toList();
  return [
    _card('Transits now', Icons.explore_outlined, [
      DataTableCard(columns: [
        'Planet',
        for (final k in keys) humanize(k),
      ], rows: [
        for (final e in t.entries)
          [e.key, for (final k in keys) _s(_m(e.value)[k])],
      ]),
    ]),
    for (final e in t.entries)
      if (_l(_m(e.value)['Effects']).isNotEmpty)
        _card('${e.key}: effects', Icons.notes, [
          BulletList(items: _l(_m(e.value)['Effects']).map(_s).toList()),
        ]),
  ];
}

List<Widget> nadiTimingVisuals(BuildContext context, Object? data) => [
      for (final e in _m(data).entries)
        _card(humanize(e.key), Icons.event_outlined, [
          if (_l(e.value).isEmpty)
            _empty('No dates in range.')
          else
            DataTableCard(columns: const [
              'Date',
              'Aspect',
              'Natal point',
              'Transit position'
            ], rows: [
              for (final r in _l(e.value).map(_m))
                [
                  _s(r['date']),
                  _s(r['aspect']),
                  _lon(r['natal_degree'], '—'),
                  _lon(r['current_degree'], '—'),
                ],
            ]),
        ]),
    ];

List<Widget> microTransitVisuals(BuildContext context, Object? data) {
  final t = _m(_m(data)['Transits']);
  return [
    _card('Nadi amsha micro transits', Icons.grain, [
      if (t.isEmpty)
        _empty('No transit crosses a natal nadi amsha right now.')
      else
        KeyValueTable(rows: [
          for (final e in t.entries) (e.key, _s(e.value)),
        ]),
    ]),
  ];
}

// ------------------------------------------------------------------ Tajika

List<Widget> tajikaYoginiVisuals(BuildContext context, Object? data) {
  final rows = _l(data).map(_m).toList();
  return [
    _card(
        'Annual Yogini dasha',
        Icons.timeline,
        [
          TimelineStrip(periods: [
            for (final r in rows)
              Period(
                  label: _s(r['yogini']),
                  start: (r['start_day'] as num?)?.toDouble() ?? 0,
                  end: (r['end_day'] as num?)?.toDouble() ?? 0,
                  startText:
                      'Day ${_num(r['start_day'], '', digits: 0).trim()}',
                  endText: 'Day ${_num(r['end_day'], '', digits: 0).trim()}'),
          ]),
          DataTableCard(columns: const [
            'Yogini',
            'From (day of year)',
            'To (day of year)',
            'Length (days)'
          ], rows: [
            for (final r in rows)
              [
                _s(r['yogini']),
                _num(r['start_day'], 'd'),
                _num(r['end_day'], 'd'),
                _num(r['duration_days'], 'days'),
              ],
          ]),
        ],
        subtitle: 'Periods counted from the solar return'),
  ];
}

List<Widget> tajikaPatyayiniVisuals(BuildContext context, Object? data) {
  final rows = _l(data).map(_m).toList();
  return [
    _card('Patyayini dasha', Icons.timeline, [
      BarChartView(data: [
        for (final r in rows)
          Datum(_s(r['lord']), (r['duration_days'] as num?)?.toDouble() ?? 0),
      ], referenceLabel: 'Days'),
      DataTableCard(columns: const [
        'Lord',
        'Krishnamsha (degrees)',
        'Length (days)'
      ], rows: [
        for (final r in rows)
          [
            _s(r['lord']),
            _num(r['krishnamsha_deg'], '°', digits: 2),
            _num(r['duration_days'], 'days'),
          ],
      ]),
    ]),
  ];
}

List<Widget> tajikaAspectVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    _card('Tajika aspects between planets', Icons.compare_arrows, [
      DataTableCard(columns: const [
        'Pair',
        'Aspect',
        'Ithasala (applying)',
        'Eshapha (separating)'
      ], rows: [
        for (final e in d.entries)
          [
            e.key.replaceAll('-', ' – '),
            _s(_m(e.value)['aspect_type']),
            _yes(_m(e.value)['ithasala'], _m(e.value)['ithasala_aspect']),
            _yes(_m(e.value)['eshapha'], _m(e.value)['eshapha_aspect']),
          ],
      ]),
    ]),
  ];
}

List<Widget> tajikaElementVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final pv = _m(d['Pancha_Vergiya_Bala']);
  final cols = pv.isEmpty ? <String>[] : _m(pv.values.first).keys.toList();
  final hb = _m(d['Harsha_Bala']);
  return [
    _card(
        'Pancha vargiya bala',
        Icons.bar_chart,
        [
          BarChartView(data: [
            for (final e in pv.entries)
              Datum(e.key, (_m(e.value)['Total'] as num?)?.toDouble() ?? 0),
          ], referenceLabel: 'Total (units)'),
          DataTableCard(columns: [
            'Planet',
            for (final c in cols) _unitCol(c),
          ], rows: [
            for (final e in pv.entries)
              [e.key, for (final c in cols) _s(_m(e.value)[c])],
          ]),
        ],
        subtitle: 'Five-fold strength used in the annual chart'),
    _card('Harsha bala', Icons.sentiment_satisfied_alt_outlined, [
      DataTableCard(columns: const [
        'Planet',
        'Score (of 4)',
        'Sources'
      ], rows: [
        for (final e in hb.entries)
          [
            e.key,
            '${_s(_m(e.value)['score'])} of 4',
            [
              for (final x in _m(_m(e.value)['details']).entries)
                if (x.value == true) humanize(x.key),
            ].join(', '),
          ],
      ]),
    ]),
    if (d['Muntha_Natal_Age_0'] != null)
      StatGrid(tiles: [
        StatTile(
            label: 'Muntha at birth',
            value: _house(d['Muntha_Natal_Age_0']),
            caption: 'Moves one sign each year'),
      ]),
  ];
}

List<Widget> tajikaNatalYogaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    _card('Tajika yogas at birth', Icons.auto_awesome_outlined, [
      StatGrid(tiles: [
        StatTile(label: 'Planet pair', value: _s(d['Pair'])),
      ]),
      ChipWrap(labels: _l(d['Yogas']).map(_s).toList()),
    ]),
  ];
}

List<Widget> tajikaSahamVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    _card('Sahams (sensitive points)', Icons.adjust, [
      DataTableCard(columns: const [
        'Saham',
        'Sign and degree'
      ], rows: [
        for (final e in d.entries)
          [
            humanize(e.key),
            _lon(e.value, e.value),
          ],
      ]),
    ]),
  ];
}

List<Widget> tajikaYogaVisuals(BuildContext context, Object? data) {
  final rows = _l(data).map(_m).toList();
  return [
    _card('Tajika yogas this year', Icons.auto_awesome_outlined, [
      DataTableCard(columns: const [
        'Yoga',
        'Kind',
        'Planets',
        'Meaning'
      ], rows: [
        for (final r in rows)
          [_s(r['type']), _s(r['subtype']), _s(r['planets']), _s(r['desc'])],
      ]),
    ]),
  ];
}

List<Widget> yearLordVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final y = _m(d['Year_Lord_Data']);
  final start = DateTime.tryParse('${d['Varsha_Pravesh']}');
  return [
    _card('Year ${_s(d['Year'])}', Icons.wb_sunny_outlined, [
      StatGrid(tiles: [
        StatTile(label: 'Year lord', value: _s(y['year_lord'])),
        StatTile(
            label: 'Solar return',
            value: start == null
                ? _s(d['Varsha_Pravesh'])
                : '${start.year}-${start.month.toString().padLeft(2, '0')}-'
                    '${start.day.toString().padLeft(2, '0')}',
            caption: start == null
                ? null
                : 'at ${_s(d['Varsha_Pravesh']).substring(11, 16)} local'),
        StatTile(label: 'Muntha', value: _house(d['Muntha'])),
      ]),
      const _Sub('Candidates'),
      KeyValueTable(rows: [
        for (final e in _m(y['candidates']).entries)
          (humanize(e.key), _s(e.value)),
      ]),
      const _Sub('Qualifying candidates'),
      DataTableCard(columns: const [
        'Planet',
        'Role',
        'Strength (units)'
      ], rows: [
        for (final v in _l(y['valid']).map(_m))
          [_s(v['planet']), humanize(v['role']), _s(v['strength'])],
      ]),
    ]),
  ];
}

// --------------------------------------------------------------- Lal Kitab

List<Widget> lalKitabReportVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final houses = _m(d['Chart_Houses']);
  final bodies = <int, List<ChartBody>>{};
  for (final e in houses.entries) {
    final h = e.value is num ? (e.value! as num).toInt() : null;
    if (h != null && h >= 1 && h <= 12) {
      (bodies[h - 1] ??= []).add(ChartBody(e.key));
    }
  }
  final blind = _m(d['Blind_Horoscope']);
  final dharmi = _m(d['Dharmi_Teva']);
  final sleep = _m(d['Sleeping_Condition']);
  return [
    _card('Lal Kitab chart', Icons.menu_book_outlined, [
      KundliChart(data: KundliChartData(ascSign: 0, bodies: bodies)),
      Text(
          'Lal Kitab fixes Aries in the 1st house; houses follow the birth '
          'chart.',
          style: Theme.of(context).textTheme.bodySmall),
      DataTableCard(columns: const [
        'Planet',
        'House'
      ], rows: [
        for (final e in houses.entries) [e.key, _house(e.value)],
      ]),
    ]),
    _card('Chart conditions', Icons.fact_check_outlined, [
      VerdictTable(header: const (
        'Condition',
        'Applies',
        'Detail'
      ), rows: [
        (
          'Blind horoscope',
          _s(blind['is_blind']),
          _l(blind['description']).isEmpty ? '—' : _s(blind['description'])
        ),
        ('Half-blind horoscope', _s(blind['is_half_blind']), '—'),
        (
          'Dharmi teva (pious chart)',
          _s(dharmi['is_dharmi']),
          _l(dharmi['reasons']).isEmpty ? '—' : _s(dharmi['reasons'])
        ),
        (
          'Sleeping condition',
          _s(sleep['Soya_Type']),
          _s(sleep['Description'])
        ),
      ]),
      KeyValueTable(rows: [
        ('Sleeping planets', _s(sleep['Sleeping_Planets'])),
        ('Sleeping houses', _s(sleep['Sleeping_Houses'])),
        ('Artificial planets', _s(d['Artificial_Planets'])),
      ]),
    ]),
  ];
}

List<Widget> lalKitabDashaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    _card(
        '35-year cycle',
        Icons.hourglass_bottom,
        [
          StatGrid(tiles: [
            StatTile(label: 'Running period', value: _s(d['maha_dasha'])),
            StatTile(
                label: 'Cycle',
                value: _s(d['cycle_number']),
                caption: 'of the 35-year rotation'),
            StatTile(label: 'Length', value: _num(d['duration'], 'years')),
            StatTile(
                label: 'Ages',
                value:
                    '${_num(d['start_age'], '')}– ${_num(d['end_age'], 'yrs')}'
                        .replaceAll(' –', '–')),
            StatTile(
                label: 'Remaining',
                value: _num(d['balance_remaining'], 'years')),
          ]),
        ],
        subtitle: _s(d['system'])),
  ];
}

List<Widget> lalKitabDebtVisuals(BuildContext context, Object? data) {
  final rows = _l(data).map(_m).toList();
  return [
    if (rows.isEmpty)
      _card(
          'Ancestral debts (rin)', Icons.balance, [_empty('No debts found.')]),
    for (final r in rows)
      _card(_s(r['debt']), Icons.balance, [
        Text(_s(r['description'])),
        const _Sub('Remedy'),
        Text(_s(r['remedy'])),
      ]),
  ];
}

// ------------------------------------------------------------ Health/Gems

List<Widget> longevityVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final sel = d.containsKey('BPHS_Selection') ? _m(d['BPHS_Selection']) : d;
  final methods = {
    'Pindayu': sel['Pindayu_Years'] ?? _m(d['Pindayu'])['Total_Years'],
    'Amsayu': sel['Amsayu_Years'] ?? _m(d['Amsayu'])['Total_Years'],
    'Nisargayu': sel['Nisargayu_Years'] ?? _m(d['Nisargayu'])['Total_Years'],
  };
  final strengths = _m(sel['Strengths_Virupas']);
  final shad = _m(d['Shadbala_Virupas']);
  return [
    ScoreHero(
      title: 'Longevity (ayurdaya)',
      score: _num(sel['Selected_Years'], ''),
      outOf: 'years',
      verdict: _s(sel['Method_Selected']),
      pass: true,
      lines: [
        'Chosen by: ${_s(sel['Strength_Source'])}',
        if (_l(sel['Tied_Methods']).isNotEmpty)
          'Tied with: ${_s(sel['Tied_Methods'])}',
      ],
    ),
    _card('Three classical methods', Icons.stacked_bar_chart, [
      BarChartView(data: [
        for (final e in methods.entries)
          if (e.value is num) Datum(e.key, (e.value! as num).toDouble()),
      ], referenceLabel: 'Years'),
      KeyValueTable(rows: [
        for (final e in methods.entries)
          (e.key, _num(e.value, 'years', digits: 2)),
      ]),
    ]),
    if (strengths.isNotEmpty)
      _card('Strength deciding the method', Icons.fitness_center, [
        KeyValueTable(rows: [
          for (final e in strengths.entries)
            (e.key, _num(e.value, 'virupas', digits: 1)),
        ]),
      ]),
    for (final m in ['Pindayu', 'Amsayu', 'Nisargayu'])
      if (_m(_m(d[m])['Contributions']).isNotEmpty)
        _card('$m: years from each planet', Icons.person_outline, [
          DataTableCard(columns: const [
            'Planet',
            'Years'
          ], rows: [
            for (final e in _m(_m(d[m])['Contributions']).entries)
              [e.key, _num(e.value, 'yrs', digits: 2)],
          ]),
        ]),
    if (shad.isNotEmpty)
      _card('Shadbala', Icons.bar_chart, [
        BarChartView(data: [
          for (final e in shad.entries)
            Datum(e.key, (e.value as num?)?.toDouble() ?? 0),
        ], referenceLabel: 'Virupas'),
      ]),
  ];
}

const _gemGroups = {
  '1_life_stone': ('Life stone', 'Lagna lord'),
  '2_auspicious_benefic_stones': ('Favourable stones', 'Benefic lords'),
  '3_neutral_conditional_stones': ('Conditional stones', 'Wear with care'),
  '4_destructive_malefic_stones': ('Stones to avoid', 'Malefic lords'),
};

List<Widget> gemologyVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    StatGrid(tiles: [
      StatTile(label: 'Ascendant', value: _s(d['ascendant_sign'])),
      for (final g in _gemGroups.entries)
        StatTile(
            label: g.value.$1,
            value: _m(d[g.key]).keys.isEmpty
                ? 'None'
                : _m(d[g.key]).keys.join(', ')),
    ]),
    for (final g in _gemGroups.entries)
      for (final p in _m(d[g.key]).entries)
        _card('${p.key}: ${_s(_m(p.value)['gemstone'])}',
            Icons.diamond_outlined, [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              VerdictPill(g.value.$1),
              Text(_s(_m(p.value)['overall_suitability']), softWrap: true),
            ],
          ),
          KeyValueTable(rows: [
            ('Nature for this chart', _s(_m(p.value)['functional_nature'])),
            ('Substitutes', _s(_m(p.value)['uparatnas_substitutes'])),
            for (final w in _m(_m(p.value)['wearing_rituals']).entries)
              (humanize(w.key), _s(w.value)),
          ]),
          BulletList(
              items: _l(_m(p.value)['astrological_analysis']).map(_s).toList()),
        ]),
    if (_l(d['antagonistic_warnings']).isNotEmpty)
      _card('Do not combine', Icons.warning_amber_outlined, [
        BulletList(items: _l(d['antagonistic_warnings']).map(_s).toList()),
      ]),
    if (_l(d['classical_rules_applied']).isNotEmpty)
      _card('Rules applied', Icons.rule, [
        BulletList(items: _l(d['classical_rules_applied']).map(_s).toList()),
      ]),
  ];
}

List<Widget> medicalVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final dosha = _m(d['constitutional_dosha']);
  final vit = _m(d['vitality_and_immunity']);
  final crit = _m(d['bphs_critical_health_points']);
  List<Widget> recordCards(Object? v) {
    final rows = _l(v).map(_m).toList();
    if (rows.isEmpty) {
      return [_empty('None found.')];
    }
    return [
      _entityCards([
        for (final r in rows)
          (
            _s(r['planet'] ?? r['dhatu'] ?? r['name'] ?? 'Entry'),
            [
              for (final e in r.entries)
                if (e.key != 'planet') (humanize(e.key), _s(e.value)),
            ]
          ),
      ]),
    ];
  }

  return [
    _card('Constitution (dosha)', Icons.spa_outlined, [
      StatGrid(tiles: [
        StatTile(label: 'Make-up', value: _s(dosha['primary_dosha_makeup'])),
        StatTile(label: 'Lagna lord', value: _s(dosha['lagna_lord'])),
        StatTile(label: 'Moon sign lord', value: _s(dosha['moon_lord'])),
        StatTile(
            label: 'Strongest planet', value: _s(dosha['strongest_planet'])),
      ]),
      if (_m(dosha['dosha_breakdown_by_planet']).isNotEmpty)
        DataTableCard(columns: const [
          'Planet',
          'Dosha'
        ], rows: [
          for (final e in _m(dosha['dosha_breakdown_by_planet']).entries)
            [e.key, _s(e.value)],
        ]),
    ]),
    _card('Vitality and immunity', Icons.favorite_outline, [
      Align(
          alignment: Alignment.centerLeft,
          child: VerdictPill(_s(vit['status']))),
      KeyValueTable(rows: [
        ('Lagna lord afflictions', _s(vit['lagna_lord_afflictions'])),
        ('Moon afflictions', _s(vit['moon_afflictions'])),
      ]),
    ]),
    if (crit.isNotEmpty)
      _card('Critical points (BPHS)', Icons.priority_high, [
        for (final e in crit.entries) ...[
          _Sub(switch (e.key) {
            'khara_drekkana_22nd' => '22nd drekkana (khara)',
            '64th_navamsa_from_moon' => '64th navamsa from the Moon',
            _ => humanize(e.key),
          }),
          KeyValueTable(rows: [
            for (final x in _m(e.value).entries) (humanize(x.key), _s(x.value)),
          ]),
        ],
      ]),
    for (final (k, title, list, icon) in [
      (
        'kala_purusha_anatomy',
        'Body regions',
        'vulnerable_regions',
        Icons.accessibility_new
      ),
      (
        'sapta_dhatu_tissue_analysis',
        'Tissues (dhatu)',
        'weakened_tissues',
        Icons.water_drop_outlined
      ),
      (
        'pathological_susceptibilities',
        'Susceptibilities',
        'active_pathologies',
        Icons.healing_outlined
      ),
    ])
      if (d[k] != null)
        _card(title, icon, [
          if (_m(d[k])['description'] != null)
            Text(_s(_m(d[k])['description']),
                softWrap: true, style: Theme.of(context).textTheme.bodySmall),
          ...recordCards(_m(d[k])[list]),
        ]),
    if (d['dusthana_house_health_analysis'] != null)
      _card('6th, 8th and 12th houses', Icons.home_work_outlined, [
        Text(_s(_m(d['dusthana_house_health_analysis'])['description']),
            softWrap: true, style: Theme.of(context).textTheme.bodySmall),
        _entityCards([
          for (final e
              in _m(_m(d['dusthana_house_health_analysis'])['houses']).entries)
            (
              humanize(e.key),
              [
                for (final x in _m(e.value).entries)
                  (humanize(x.key), _s(x.value)),
              ]
            ),
        ]),
      ]),
    if (d['ayurvedic_advice'] != null)
      _card('Ayurvedic advice', Icons.eco_outlined,
          [Text(_s(d['ayurvedic_advice']), softWrap: true)]),
  ];
}

// ---------------------------------------------------------------- Remedies

List<Widget> remedyVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final rows = _l(d['planetary_remedies']).map(_m).toList();
  final needed = rows.where((r) => r['severity'] != 'NONE').toList();
  return [
    StatGrid(tiles: [
      StatTile(
          label: 'Planets needing remedy',
          value: '${needed.length} of ${rows.length}',
          icon: Icons.healing_outlined),
      for (final r in needed.take(3))
        StatTile(label: _s(r['planet']), value: humanize(r['severity'])),
    ]),
    _card('Planet strength against the threshold', Icons.bar_chart, [
      DataTableCard(columns: const [
        'Planet',
        'Shadbala (virupas)',
        'Needed (virupas)',
        'House',
        'Remedy'
      ], rows: [
        for (final r in rows)
          [
            _s(r['planet']),
            _num(r['shadbala_value'], '', digits: 1).trim(),
            _num(r['shadbala_threshold'], '', digits: 0).trim(),
            _house(r['house_placement']),
            humanize(r['severity']),
          ],
      ]),
    ]),
    for (final r in rows)
      _card('${_s(r['planet'])}: ${_s(r['recommendation'])}',
          Icons.volunteer_activism_outlined, [
        KeyValueTable(rows: [
          for (final e in _m(r['prescribed_dana']).entries)
            (
              humanize(e.key),
              e.key == 'mantra_count'
                  ? '${_s(e.value)} recitations'
                  : _s(e.value)
            ),
        ]),
      ]),
    for (final e in d.entries)
      if (e.key != 'planetary_remedies' && e.value is List)
        _card(humanize(e.key), Icons.notes, [
          BulletList(items: _l(e.value).map(_s).toList()),
        ]),
  ];
}

// ------------------------------------------------------------------ Chakras

/// Three concentric 12-house wheels from Lagna, Moon and Sun.
class SudarshanaWheel extends StatelessWidget {
  const SudarshanaWheel({required this.rings, super.key});

  /// Outer to inner: (name, house → planets).
  final List<(String, Map<int, List<String>>)> rings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        painter: _WheelPainter(
            rings,
            theme.colorScheme,
            theme.textTheme.bodySmall!
                .copyWith(fontFamily: theme.textTheme.bodyMedium?.fontFamily)),
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.rings, this.scheme, this.style);
  final List<(String, Map<int, List<String>>)> rings;
  final ColorScheme scheme;
  final TextStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 4;
    final n = rings.length;
    final inner = r * 0.22;
    final band = (r - inner) / n;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = scheme.outlineVariant;
    final fills = [
      scheme.primaryContainer,
      scheme.secondaryContainer,
      scheme.tertiaryContainer,
    ];
    for (var i = 0; i < n; i++) {
      final outer = r - i * band;
      canvas.drawCircle(
          c, outer, Paint()..color = fills[i % 3].withValues(alpha: 0.45));
      canvas.drawCircle(c, outer, line);
    }
    canvas.drawCircle(c, inner, Paint()..color = scheme.surface);
    canvas.drawCircle(c, inner, line);
    // House 1 at the left (east), counting anticlockwise as in charts.
    double angle(double h) => math.pi + h * math.pi / 6;
    for (var h = 0; h < 12; h++) {
      final a = angle(h - 0.5);
      canvas.drawLine(c + Offset(math.cos(a), -math.sin(a)) * inner,
          c + Offset(math.cos(a), -math.sin(a)) * r, line);
    }
    void text(String s, Offset at, TextStyle st) {
      final tp = TextPainter(
          text: TextSpan(text: s, style: st),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr)
        ..layout(maxWidth: band * 1.3);
      tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
    }

    final small = style.copyWith(fontSize: 9, color: scheme.onSurfaceVariant);
    final body = style.copyWith(
        fontSize: 10, fontWeight: FontWeight.w600, color: scheme.onSurface);
    for (var i = 0; i < n; i++) {
      final mid = r - (i + 0.5) * band;
      for (var h = 0; h < 12; h++) {
        final a = angle(h.toDouble());
        final p = c + Offset(math.cos(a), -math.sin(a)) * mid;
        final planets = rings[i].$2[h + 1] ?? const [];
        if (i == 0) {
          final edge = c + Offset(math.cos(a), -math.sin(a)) * (r - 7);
          text('${h + 1}', edge, small);
        }
        if (planets.isNotEmpty) {
          text(planets.map((x) => bodyShort[x] ?? x).join(' '), p, body);
        }
      }
    }
    text('Lagna\nMoon\nSun', c, small);
  }

  @override
  bool shouldRepaint(_WheelPainter old) => old.rings != rings;
}

List<Widget> sudarshanaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  Map<int, List<String>> ring(Object? v) => {
        for (final e in _m(v).entries)
          if (int.tryParse(e.key) != null)
            int.parse(e.key): _l(e.value).map((x) => '$x').toList(),
      };
  final names = ['Lagna_Wheel', 'Moon_Wheel', 'Sun_Wheel'];
  return [
    _card(
        'Sudarshana chakra',
        Icons.radio_button_checked,
        [
          SudarshanaWheel(rings: [
            for (final k in names)
              if (d[k] != null) (k, ring(d[k])),
          ]),
          Text(
              'Outer ring counts houses from the Lagna, middle from the Moon, '
              'inner from the Sun. House 1 is on the left.',
              style: Theme.of(context).textTheme.bodySmall),
          DataTableCard(columns: const [
            'House',
            'From Lagna',
            'From Moon',
            'From Sun'
          ], rows: [
            for (var h = 1; h <= 12; h++)
              [
                _house(h),
                for (final k in names) _s(ring(d[k])[h] ?? const <String>[]),
              ],
          ]),
        ],
        subtitle: 'The chart read from three anchors at once'),
  ];
}

List<Widget> sarvatobhadraVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    _card('Planets on the nakshatra grid', Icons.grid_on, [
      DataTableCard(columns: const [
        'Nakshatra',
        'Planets'
      ], rows: [
        for (final e in _m(d['nakshatra_placements']).entries)
          [e.key, _s(e.value)],
      ]),
    ]),
    _card('Vedha (obstruction) lines', Icons.call_split, [
      DataTableCard(columns: const [
        'Planet',
        'From nakshatra',
        'Across',
        'Forward',
        'Backward'
      ], rows: [
        for (final e in _m(d['vedhas']).entries)
          [
            e.key,
            _s(_m(e.value)['source_nakshatra']),
            _s(_m(e.value)['across_vedha_target']),
            _s(_m(e.value)['fore_vedha_target']),
            _s(_m(e.value)['hind_vedha_target']),
          ],
      ]),
    ]),
  ];
}

List<Widget> tripatakiVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final pts = _m(d['Points']);
  return [
    _card('TriPataki chakra positions', Icons.flag_outlined, [
      DataTableCard(columns: const [
        'Planet',
        'Point on the chakra (of 28)'
      ], rows: [
        for (final e in pts.entries) [e.key, 'Point ${_s(e.value)}'],
      ]),
    ]),
    _card('Vedha on Lagna and Moon', Icons.call_split, [
      const _Sub('On the Lagna'),
      ChipWrap(labels: _l(d['Vedha_on_Lagna']).map(_s).toList()),
      const _Sub('On the Moon'),
      ChipWrap(labels: _l(d['Vedha_on_Moon']).map(_s).toList()),
    ]),
  ];
}

class MagicSquare extends StatelessWidget {
  const MagicSquare({required this.grid, super.key});
  final List<List<Object?>> grid;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Table(
      border: TableBorder.all(color: theme.colorScheme.outlineVariant),
      defaultColumnWidth: const FixedColumnWidth(34),
      children: [
        for (final row in grid)
          TableRow(children: [
            for (final v in row)
              Padding(
                padding: const EdgeInsets.all(6),
                child: Text(_s(v),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall),
              ),
          ]),
      ],
    );
  }
}

List<Widget> magicSquareVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    _card('Navagraha yantras (3×3 magic squares)', Icons.grid_3x3, [
      Text('Every row, column and diagonal adds up to the planet’s sum.',
          style: Theme.of(context).textTheme.bodySmall),
      Wrap(spacing: 16, runSpacing: 16, children: [
        for (final e in d.entries)
          Column(mainAxisSize: MainAxisSize.min, children: [
            Text(e.key, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            MagicSquare(grid: _l(_m(e.value)['grid']).map(_l).toList()),
            const SizedBox(height: 4),
            Text(
                'Sum ${_s(_m(e.value)['magic_sum'])} · '
                '${_m(e.value)['is_valid_bhadra_ganita'] == true ? 'valid' : 'not valid'}',
                style: Theme.of(context).textTheme.bodySmall),
          ]),
      ]),
    ]),
  ];
}

// ---------------------------------------------------------------- Transits

List<Widget> dualReferenceVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    _card('Transits from the Moon and the Lagna', Icons.compare, [
      DataTableCard(
        columns: const [
          'Planet',
          'House from Moon',
          'From Moon',
          'House from Lagna',
          'From Lagna',
          'Overall'
        ],
        rows: [
          for (final e in d.entries)
            [
              e.key,
              _house(_m(e.value)['house_from_moon']),
              _good(_m(e.value)['is_moon_auspicious']),
              _house(_m(e.value)['house_from_lagna']),
              _good(_m(e.value)['is_lagna_auspicious']),
              _s(_m(e.value)['synthesis']),
            ],
        ],
        cellColor: (r, c, v) => v == 'Good'
            ? Colors.green.withValues(alpha: 0.18)
            : v == 'Weak'
                ? Colors.orange.withValues(alpha: 0.18)
                : null,
      ),
    ]),
  ];
}

List<Widget> vedhaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final blocked = d.values.where((v) => _m(v)['has_vedha'] == true).length;
  return [
    StatGrid(tiles: [
      StatTile(
          label: 'Transits obstructed',
          value: '$blocked of ${d.length}',
          icon: Icons.block),
    ]),
    _card('Vedha on each transit', Icons.call_split, [
      DataTableCard(columns: const [
        'Planet',
        'Obstructed',
        'By planet',
        'From house',
        'Reversed (vipreet)',
        'Result'
      ], rows: [
        for (final e in d.entries)
          [
            e.key,
            _s(_m(e.value)['has_vedha']),
            _s(_m(e.value)['vedha_planets']),
            _or(_l(_m(e.value)['vedha_houses']).map(_house).join(', '), 'None'),
            _s(_m(e.value)['is_vipreet']),
            _s(_m(e.value)['result']),
          ],
      ]),
    ]),
  ];
}

List<Widget> prasnaGocharaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    _card('Transits from the query (prashna) lagna', Icons.help_outline, [
      VerdictTable(header: const (
        'Planet',
        'Position',
        'Effect'
      ), rows: [
        for (final e in d.entries)
          (
            e.key,
            _house(_m(e.value)['house_from_prasna_lagna']),
            _m(e.value)['is_benefic'] == true ? 'Favourable' : 'Adverse'
          ),
      ]),
    ]),
  ];
}

List<Widget> saptashalakaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final obs = _m(d['obstructions']);
  return [
    _card('Saptashalaka chakra', Icons.view_week_outlined, [
      StatGrid(tiles: [
        StatTile(
            label: 'Birth nakshatra',
            value: d['natal_moon_nak'] is num
                ? nakshatraNames[(d['natal_moon_nak']! as num).toInt() % 27]
                : _s(d['natal_moon_nak']),
            caption:
                'Number ${_s(d['natal_moon_nak'])} counted from Ashvini (0)'),
      ]),
      if (obs.isEmpty)
        _empty('No transit crosses the birth star line.')
      else
        KeyValueTable(rows: [
          for (final e in obs.entries) (e.key, _s(e.value)),
        ]),
    ]),
  ];
}

const nakshatraNames = [
  'Ashvini', 'Bharani', 'Krittika', 'Rohini', 'Mrigashira', 'Ardra', //
  'Punarvasu', 'Pushya', 'Ashlesha', 'Magha', 'Purva Phalguni',
  'Uttara Phalguni', 'Hasta', 'Chitra', 'Swati', 'Vishakha', 'Anuradha',
  'Jyeshtha', 'Mula', 'Purva Ashadha', 'Uttara Ashadha', 'Shravana',
  'Dhanishta', 'Shatabhisha', 'Purva Bhadrapada', 'Uttara Bhadrapada',
  'Revati',
];

/// File → builder for the layouts above.

// ---------------------------------------------------------------- Batch 2

List<Widget> deathLongevityVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final p1 = _m(d['Part_1_Ayurdaya_Calculated_Longevity_Ages']);
  final p8 = _m(d['Part_8_Final_Synthesis']);
  return [
    _card('Calculated longevity', Icons.hourglass_bottom, [
      StatGrid(tiles: [
        StatTile(
            label: 'Selected method',
            value: _s(p1['Method_Selected']),
            caption: _num(p1['Selected_Years'], 'years')),
        StatTile(
            label: 'Average lifespan',
            value: _num(p1['Calculated_Average_Lifespan'], 'years')),
        for (final k in [
          'Pindayu_Years',
          'Amsayu_Years',
          'Nisargayu_Years',
        ])
          if (p1[k] != null)
            StatTile(label: humanize(k), value: _num(p1[k], 'years')),
      ]),
      if (_m(p1['Strengths_Virupas']).isNotEmpty)
        DataTableCard(columns: const [
          'Measure',
          'Virupas'
        ], rows: [
          for (final e in _m(p1['Strengths_Virupas']).entries)
            [humanize(e.key), _s(e.value)],
        ]),
    ]),
    for (final (k, title, icon) in [
      (
        'Part_2_The_Timing_Engine_When_Dasha_Transits',
        'Timing (when)',
        Icons.schedule
      ),
      ('Part_3_The_Mode_Engine_How', 'Mode (how)', Icons.healing),
      ('Part_4_The_Location_Engine_Where', 'Location (where)', Icons.place),
      ('Part_5_The_Karmic_Engine_Why', 'Karma (why)', Icons.auto_awesome),
      (
        'Part_6_The_Astringent_Modifiers_Vulnerabilities',
        'Vulnerabilities',
        Icons.warning_amber
      ),
      ('Part_7_Protective_Factors', 'Protective factors', Icons.shield),
    ])
      if (d[k] != null)
        _card(title, icon, [
          for (final e in _m(d[k]).entries) ...[
            _Sub(humanize(e.key)),
            if (e.value is Map)
              KeyValueTable(rows: [
                for (final x in _m(e.value).entries)
                  if (_scalarish(x.value)) (humanize(x.key), _s(x.value)),
              ])
            else if (e.value is List)
              BulletList(items: _l(e.value).map(_s).toList())
            else
              Text(_s(e.value), softWrap: true),
          ],
        ]),
    if (p8.isNotEmpty)
      _card('Final synthesis', Icons.summarize_outlined, [
        for (final e in p8.entries)
          if (e.value is Map) ...[
            _Sub(humanize(e.key)),
            KeyValueTable(rows: [
              for (final x in _m(e.value).entries)
                (humanize(x.key), _s(x.value)),
            ]),
          ] else if (e.value is List) ...[
            _Sub(humanize(e.key)),
            BulletList(items: _l(e.value).map(_s).toList()),
          ] else
            KeyValueTable(rows: [(humanize(e.key), _s(e.value))]),
      ]),
  ];
}

bool _scalarish(Object? v) =>
    v == null ||
    v is num ||
    v is String ||
    v is bool ||
    (v is List && v.length <= 8 && v.every(_scalarish));

List<Widget> nadiReportVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    for (final e in d.entries)
      _card(humanize(e.key), Icons.menu_book_outlined, [
        if (_m(e.value)['system'] != null)
          Text(_s(_m(e.value)['system']),
              style: Theme.of(context).textTheme.titleSmall),
        if (_m(e.value)['note'] != null || _m(e.value)['rule'] != null)
          Text(_s(_m(e.value)['note'] ?? _m(e.value)['rule']), softWrap: true),
        if (_m(e.value)['basis'] != null)
          KeyValueTable(rows: [('Basis', _s(_m(e.value)['basis']))]),
        for (final nested in _m(e.value).entries)
          if (!_scalarish(nested.value) &&
              !{'system', 'note', 'rule', 'basis'}.contains(nested.key)) ...[
            _Sub(humanize(nested.key)),
            if (nested.value is List && _l(nested.value).every((x) => x is Map))
              DataTableCard(columns: [
                for (final c in _m(_l(nested.value).first).keys) humanize(c)
              ], rows: [
                for (final r in _l(nested.value).map(_m))
                  [for (final c in _m(_l(nested.value).first).keys) _s(r[c])],
              ])
            else if (nested.value is Map)
              KeyValueTable(rows: [
                for (final x in _m(nested.value).entries)
                  if (_scalarish(x.value)) (humanize(x.key), _s(x.value)),
              ])
            else
              Text(_s(nested.value), softWrap: true),
          ],
      ]),
  ];
}

List<Widget> shadbalaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final totals = _m(d['Totals']);
  final analysis = _m(d['Analysis']);
  return [
    if (totals.isNotEmpty)
      _card('Total strength (virupa)', Icons.fitness_center, [
        BarChartView(data: [
          for (final e in totals.entries)
            if (e.value is num) Datum(e.key, (e.value! as num).toDouble()),
        ]),
        DataTableCard(columns: const [
          'Planet',
          'Virupas'
        ], rows: [
          for (final e in totals.entries) [e.key, _s(e.value)],
        ]),
      ]),
    if (_m(analysis['by_planet']).isNotEmpty)
      _card('Analysis by planet', Icons.analytics_outlined, [
        _entityCards([
          for (final e in _m(analysis['by_planet']).entries)
            (
              e.key,
              [
                for (final x in _m(e.value).entries)
                  (humanize(x.key), _s(x.value)),
              ]
            ),
        ]),
      ]),
    if (_l(analysis['ranking']).isNotEmpty)
      _card('Ranking', Icons.leaderboard_outlined, [
        BulletList(items: [
          for (final (i, x) in _l(analysis['ranking']).indexed)
            '${i + 1}. ${_s(x)}',
        ]),
      ]),
    if (_m(d['Breakdown']).isNotEmpty)
      _card('Six-fold breakdown', Icons.pie_chart_outline, [
        for (final e in _m(d['Breakdown']).entries) ...[
          _Sub(humanize(e.key)),
          if (e.value is Map && _m(e.value).values.every((v) => v is num))
            BarChartView(data: [
              for (final x in _m(e.value).entries)
                Datum(x.key, (x.value! as num).toDouble()),
            ])
          else
            KeyValueTable(rows: [
              for (final x in _m(e.value).entries)
                (humanize(x.key), _s(x.value)),
            ]),
        ],
      ]),
    if (_m(d['Bhava_Bala']).isNotEmpty)
      _card('House strength (bhava bala)', Icons.home_outlined, [
        for (final e in _m(d['Bhava_Bala']).entries) ...[
          _Sub(humanize(e.key)),
          if (e.value is Map && houseKeyed(_m(e.value).keys))
            DataTableCard(columns: const [
              'House',
              'Value'
            ], rows: [
              for (final x in _m(e.value).entries)
                [keyLabel(x.key, houses: true), _s(x.value)],
            ])
          else if (e.value is Map)
            for (final c in _m(e.value).entries) ...[
              _Sub(humanize(c.key)),
              if (c.value is Map && houseKeyed(_m(c.value).keys))
                DataTableCard(columns: const [
                  'House',
                  'Value'
                ], rows: [
                  for (final x in _m(c.value).entries)
                    [keyLabel(x.key, houses: true), _s(x.value)],
                ])
              else
                KeyValueTable(rows: [
                  for (final x in _m(c.value).entries)
                    (humanize(x.key), _s(x.value)),
                ]),
            ]
          else
            Text(_s(e.value), softWrap: true),
        ],
      ]),
  ];
}

List<Widget> vimshopakaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    for (final e in d.entries) ...[
      _card(humanize(e.key), Icons.stars_outlined, [
        BarChartView(data: [
          for (final p in _m(e.value).entries)
            if (_m(p.value)['total_vimsopaka'] is num)
              Datum(p.key, (_m(p.value)['total_vimsopaka']! as num).toDouble())
            else if (p.value is num)
              Datum(p.key, (p.value! as num).toDouble()),
        ]),
        // Summary: planet → total only (no nested dump that overflows cells).
        DataTableCard(columns: const [
          'Planet',
          'Total Bala'
        ], rows: [
          for (final p in _m(e.value).entries)
            [
              p.key,
              if (_m(p.value)['total_vimsopaka'] != null)
                _s(_m(p.value)['total_vimsopaka'])
              else if (p.value is num)
                _s(p.value)
              else
                '—',
            ],
        ]),
      ]),
      // Per-planet varga breakdown as its own compact table (column layout).
      for (final p in _m(e.value).entries)
        if (_m(_m(p.value)['vargas']).isNotEmpty)
          _card('${p.key} · vargas', Icons.view_column_outlined, [
            DataTableCard(columns: const [
              'Varga',
              'Lord',
              'Dignity',
              'Points',
              'Weight',
              'Contribution'
            ], rows: [
              for (final v in _m(_m(p.value)['vargas']).entries)
                [
                  v.key,
                  _s(_m(v.value)['sign_lord']),
                  _s(_m(v.value)['relationship']),
                  _s(_m(v.value)['dignity_points']),
                  _s(_m(v.value)['weight']),
                  _s(_m(v.value)['weighted_contribution']),
                ],
            ]),
          ]),
    ],
  ];
}

List<Widget> ashtakavargaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final sav = _m(d['Sarvashtakavarga']);
  final pindas = _m(d['Shodhya_Pindas']);
  return [
    if (sav.isNotEmpty)
      _card('Sarvashtakavarga bindus', Icons.grid_on, [
        BarChartView(data: [
          for (final e in sav.entries)
            if (e.value is num)
              Datum(keyLabel(e.key, signs: true).substring(0, 3),
                  (e.value! as num).toDouble()),
        ]),
        DataTableCard(columns: const [
          'Sign',
          'Bindus'
        ], rows: [
          for (final e in sav.entries)
            [keyLabel(e.key, signs: true), _s(e.value)],
        ]),
      ]),
    if (pindas.isNotEmpty)
      _card('Shodhya pindas', Icons.calculate_outlined, [
        BarChartView(data: [
          for (final e in pindas.entries)
            if (e.value is num) Datum(e.key, (e.value! as num).toDouble()),
        ]),
        DataTableCard(columns: const [
          'Planet',
          'Pinda'
        ], rows: [
          for (final e in pindas.entries) [e.key, _s(e.value)],
        ]),
      ]),
    if (_m(d['Bhinnashtakavarga']).isNotEmpty)
      _card('Bhinnashtakavarga by planet', Icons.view_week_outlined, [
        for (final e in _m(d['Bhinnashtakavarga']).entries) ...[
          _Sub(e.key),
          DataTableCard(columns: const [
            'Sign',
            'Bindus'
          ], rows: [
            for (final x in _m(e.value).entries)
              [keyLabel(x.key, signs: true), _s(x.value)],
          ]),
        ],
      ]),
  ];
}

List<Widget> houseLordVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    _card('House lords', Icons.home_work_outlined, [
      DataTableCard(columns: const [
        'House',
        'Sign',
        'Lord',
        'Lord in sign',
        'Lord in house'
      ], rows: [
        for (final e in d.entries)
          [
            humanize(e.key),
            _s(_m(e.value)['sign']),
            _s(_m(e.value)['lord']),
            _s(_m(e.value)['lord_placed_in_sign']),
            _house(_m(e.value)['lord_placed_in_house']),
          ],
      ]),
    ]),
  ];
}

List<Widget> planetaryStateVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    _card('Planetary motion and dignity', Icons.public, [
      DataTableCard(columns: const [
        'Planet',
        'Longitude',
        'Speed / day',
        'Retro',
        'Combust',
        'From Sun'
      ], rows: [
        for (final e in d.entries)
          [
            e.key,
            _lon(_m(e.value)['lon']),
            _num(_m(e.value)['speed_deg_per_day'], '°'),
            _s(_m(e.value)['is_retrograde']),
            _s(_m(e.value)['is_combust']),
            _num(_m(e.value)['separation_from_sun'], '°'),
          ],
      ]),
    ]),
    for (final e in d.entries)
      if (_l(_m(e.value)['notes']).isNotEmpty)
        _card('${e.key} notes', Icons.notes, [
          BulletList(items: _l(_m(e.value)['notes']).map(_s).toList()),
        ]),
  ];
}

List<Widget> sakunaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    StatGrid(tiles: [
      StatTile(label: 'Omen', value: _s(d['omen_observed'])),
      StatTile(label: 'Direction', value: _s(d['direction'])),
      StatTile(label: 'Base reading', value: _s(d['base_interpretation'])),
      StatTile(label: 'Final reading', value: _s(d['final_interpretation'])),
    ]),
    _card('Context', Icons.pets, [
      KeyValueTable(rows: [
        ('Paradigm', _s(d['paradigm'])),
        ('Astrological weather', _s(d['astrological_weather'])),
      ]),
      if (_m(d['details']).isNotEmpty)
        KeyValueTable(rows: [
          for (final e in _m(d['details']).entries)
            (humanize(e.key), _s(e.value)),
        ]),
    ]),
  ];
}

List<Widget> katapayadiVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    StatGrid(tiles: [
      StatTile(label: 'Input', value: _s(d['input'])),
      StatTile(label: 'Final number', value: _s(d['final_number'])),
    ]),
    _card('Derivation', Icons.numbers, [
      KeyValueTable(rows: [
        ('Rule', _s(d['rule'])),
        ('Applies to', _s(d['applies_to'])),
        ('Reversed digits', _s(d['reversed_digits'])),
      ]),
      if (_m(d['syllable_values']).isNotEmpty)
        DataTableCard(columns: const [
          'Syllable',
          'Value'
        ], rows: [
          for (final e in _m(d['syllable_values']).entries)
            [e.key, _s(e.value)],
        ]),
    ]),
  ];
}

List<Widget> ishtaKashtaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  // Either a planet map or a nested structure.
  final planets = d.values.every((v) => v is Map) ? d : _m(d['planets'] ?? d);
  return [
    _card('Ishta and kashta phala', Icons.balance, [
      DataTableCard(columns: [
        'Planet',
        for (final c in (planets.isEmpty
            ? <String>[]
            : _m(planets.values.first).keys.take(5)))
          humanize(c)
      ], rows: [
        for (final e in planets.entries)
          [
            e.key,
            for (final c in _m(planets.values.first).keys.take(5))
              _s(_m(e.value)[c]),
          ],
      ]),
    ]),
  ];
}

List<Widget> avasthaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  // Planet-keyed flat states ({Sun: {Baaladi: …, Jagradadi: …}}): one card
  // holding a record per planet instead of a card per planet.
  if (d.length >= 3 &&
      d.values.every((v) => v is Map && _m(v).values.every(_scalarish))) {
    return [
      _card('Avasthas by planet', Icons.mood, [
        _entityCards([
          for (final e in d.entries)
            (
              humanize(e.key),
              [
                for (final x in _m(e.value).entries)
                  (humanize(x.key), _s(x.value)),
              ]
            ),
        ]),
      ]),
    ];
  }
  return [
    for (final e in d.entries)
      _card(humanize(e.key), Icons.mood, [
        if (e.value is Map && _m(e.value).values.every(_scalarish))
          KeyValueTable(rows: [
            for (final x in _m(e.value).entries) (humanize(x.key), _s(x.value)),
          ])
        else if (e.value is Map)
          _entityCards([
            for (final p in _m(e.value).entries)
              (
                humanize(p.key),
                [
                  for (final x in _m(p.value).entries)
                    if (_scalarish(x.value)) (humanize(x.key), _s(x.value)),
                ]
              ),
          ])
        else
          Text(_s(e.value), softWrap: true),
      ]),
  ];
}

List<Widget> dispositorVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final maps = [
    for (final v in d.values)
      if (v is Map) _m(v),
  ];
  final sample = maps.isEmpty ? <String, Object?>{} : maps.first;
  final cols = sample.keys.take(4).toList();
  return [
    _card('Dispositors', Icons.account_tree_outlined, [
      if (cols.isNotEmpty)
        DataTableCard(columns: [
          'Planet',
          for (final c in cols) humanize(c)
        ], rows: [
          for (final e in d.entries)
            if (e.value is Map)
              [e.key, for (final c in cols) _s(_m(e.value)[c])],
        ])
      else
        KeyValueTable(rows: [
          for (final e in d.entries) (humanize(e.key), _s(e.value)),
        ]),
    ]),
  ];
}

List<Widget> prasnaMathVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final pile = _m(d['Sample_Ashtamangala_108_Pile']);
  final map = _m(d['Navamsa_Number_Mapping']);
  return [
    _card('Ashtamangala (108-pile)', Icons.casino_outlined, [
      StatGrid(tiles: [
        StatTile(
            label: 'Ashtamangala number',
            value: _s(pile['ashtamangala_number'])),
        StatTile(
            label: 'Auspiciousness', value: _s(pile['overall_auspiciousness'])),
      ]),
      if (_l(pile['breakdown']).isNotEmpty)
        DataTableCard(columns: [
          for (final c in _m(_l(pile['breakdown']).first).keys) humanize(c)
        ], rows: [
          for (final r in _l(pile['breakdown']).map(_m))
            [for (final c in _m(_l(pile['breakdown']).first).keys) _s(r[c])],
        ]),
    ]),
    if (map.isNotEmpty)
      _card('Navamsa number mapping', Icons.map_outlined, [
        DataTableCard(columns: const [
          'Number',
          'Reading'
        ], rows: [
          for (final e in map.entries) ['Number ${e.key}', _num(e.value, '°')],
        ]),
      ]),
  ];
}

List<Widget> planetKeyedTableVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final maps = [
    for (final v in d.values)
      if (v is Map) _m(v)
  ];
  if (maps.isEmpty) {
    // Flat values (Sphutas: `[deg, min, sec]` longitudes) as a grid, each
    // longitude as sign and degree so it reads at a glance.
    bool isDms(Object? v) =>
        v is List && v.length == 3 && v.every((x) => x is num);
    return [
      _card('Details', Icons.info_outline, [
        MetaGrid(items: [
          for (final e in d.entries)
            (
              humanize(e.key),
              isDms(e.value) ? signDmsText(e.value) : _s(e.value)
            ),
        ]),
      ]),
    ];
  }
  // Flatten one level of nested maps into columns so cells stay short.
  final preferred = maps.first.keys.toList();
  final cols = <(String path, String label)>[];
  String shortLabel(String parent, String child) {
    var p = humanize(parent);
    if (p.toLowerCase().endsWith(' status')) {
      p = p.substring(0, p.length - 7).trimRight();
    }
    var c = humanize(child);
    // Drop repeated parent tokens ("Pushkara Status · Pushkara Bhaga" → "Pushkara Bhaga").
    final pTok = p.toLowerCase().split(RegExp(r'\s+'));
    final cParts = c.split(RegExp(r'\s+'));
    final kept = [
      for (final w in cParts)
        if (!pTok.contains(w.toLowerCase())) w
    ];
    c = kept.isEmpty ? c : kept.join(' ');
    // Single-flag maps ("Is Active") and plain names keep the parent name
    // only ("Graha Samaya · Name" reads as "Graha Samaya").
    if (const {'is active', 'active', 'name', 'value', 'label'}
        .contains(c.toLowerCase())) {
      return p;
    }
    // Natural label: "Pushkara Bhaga", not "Pushkara · Bhaga".
    return '$p $c';
  }

  for (final c in preferred) {
    final nested = [
      for (final m in maps)
        if (m[c] is Map) _m(m[c]),
    ];
    if (nested.isNotEmpty) {
      final keys = <String>{for (final m in nested) ...m.keys};
      // Bool-only single-key maps collapse to one parent column.
      if (keys.length == 1 &&
          nested.every((m) => m[keys.first] is bool || m[keys.first] == null)) {
        cols.add(('$c.${keys.first}', humanize(c)));
      } else {
        // Prefer named / quality fields over raw ids so cells stay labelled.
        bool isIdKey(String k) {
          final l = k.toLowerCase();
          return l == 'id' ||
              l.endsWith('_id') ||
              l.endsWith('_number') ||
              l == 'index' ||
              l == 'calc';
        }

        final preferredKeys = [
          for (final k in keys)
            if (!isIdKey(k)) k
        ];
        final useKeys =
            (preferredKeys.isNotEmpty ? preferredKeys : keys.toList()).take(4);
        for (final k in useKeys) {
          cols.add(('$c.$k', shortLabel(c, k)));
        }
      }
    } else {
      cols.add((c, humanize(c)));
    }
  }
  // Every column is kept: rows render as record cards on phones, so a long
  // field list no longer crushes a table.
  final use = cols;
  String cellOf(Map<String, Object?> row, String path) {
    final parts = path.split('.');
    var v = row[parts.first];
    for (final part in parts.skip(1)) {
      v = _m(v)[part];
    }
    // The column label already names the number (the card shows it above
    // the value), so the value is not prefixed with it again; angles get
    // their degree sign.
    final last = parts.last.toLowerCase();
    if (v is num &&
        (last.contains('separation') ||
            last.contains('orb') ||
            last.contains('longitude') ||
            last.contains('degree'))) {
      return '${_s(v)}°';
    }
    return _s(v);
  }

  return [
    _card('By planet', Icons.public, [
      DataTableCard(columns: [
        'Planet',
        for (final c in use) c.$2
      ], rows: [
        for (final e in d.entries)
          if (e.value is Map)
            [
              humanize(e.key),
              for (final c in use) cellOf(_m(e.value), c.$1),
            ],
      ]),
    ]),
  ];
}

List<Widget> specialLagnaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  // The engine writes each lagna as its absolute longitude (a number);
  // show sign and degree in the header and the exact longitude below.
  if (d.isNotEmpty && d.values.every((v) => v is num)) {
    return [
      _card('Special lagnas', Icons.explore_outlined, [
        RecordCardGrid(minCardWidth: 260, children: [
          for (final e in d.entries)
            RecordCardShell(
              header: RecordHeader(
                title: humanize(e.key),
                subtitle: signDegreeText(e.value! as num),
              ),
              children: [
                MetaGrid(items: [
                  ('Longitude', '${e.value}°'),
                ]),
              ],
            ),
        ]),
      ]),
    ];
  }
  return [
    _card('Special lagnas', Icons.explore_outlined, [
      DataTableCard(columns: const [
        'Lagna',
        'Sign',
        'Degree',
        'Longitude'
      ], rows: [
        for (final e in d.entries)
          [
            humanize(e.key),
            _s(_m(e.value)['sign'] ?? _m(e.value)['Sign']),
            _s(_m(e.value)['degree'] ??
                _m(e.value)['Degree'] ??
                _m(e.value)['deg']),
            _lon(_m(e.value)['lon'] ??
                _m(e.value)['longitude'] ??
                _m(e.value)['Longitude']),
          ],
      ]),
    ]),
  ];
}

List<Widget> aspectVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    for (final e in d.entries)
      _card(humanize(e.key), Icons.share_outlined, [
        if (e.value is List)
          BulletList(items: _l(e.value).map(_s).toList())
        else if (e.value is Map &&
            _m(e.value).values.every((v) => v is List || _scalarish(v)))
          KeyValueTable(rows: [
            for (final x in _m(e.value).entries) (humanize(x.key), _s(x.value)),
          ])
        else if (e.value is Map)
          for (final x in _m(e.value).entries) ...[
            _Sub(humanize(x.key)),
            Text(_s(x.value), softWrap: true),
          ]
        else
          Text(_s(e.value), softWrap: true),
      ]),
  ];
}

List<Widget> westernAspectVisuals(BuildContext context, Object? data) {
  final rows = _l(data).map(_m).toList();
  if (rows.isEmpty) {
    return [_empty('No western aspects.')];
  }
  final cols = rows.first.keys.take(6).toList();
  return [
    _card('Western aspects', Icons.architecture, [
      DataTableCard(columns: [
        for (final c in cols) humanize(c)
      ], rows: [
        for (final r in rows) [for (final c in cols) _s(r[c])],
      ]),
    ]),
  ];
}

List<Widget> bhavaChalitVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final houses = _m(d['houses']);
  // The engine writes houses as a list of {house, cusp, occupants}; every
  // house becomes a card with its cusp, midpoint and occupants.
  final houseList = [
    for (final h in _l(d['houses']))
      if (h is Map) _m(h),
  ];
  return [
    StatGrid(tiles: [
      StatTile(label: 'System', value: _s(d['system'])),
      StatTile(label: 'Ayanamsa', value: _s(d['ayanamsa'])),
      StatTile(label: 'Chart', value: _s(d['chart'])),
    ]),
    if (houseList.isNotEmpty)
      _card(
          'Bhava chalit houses',
          Icons.home_outlined,
          [
            RecordCardGrid(children: [
              for (final h in houseList) BhavaHouseCard(house: h),
            ]),
          ],
          subtitle: 'Cusp and midpoint of each bhava, with its occupants'),
    if (houses.isNotEmpty)
      _card('Bhava chalit houses', Icons.home_outlined, [
        DataTableCard(columns: [
          'House',
          for (final c in _m(houses.values.first).keys.take(5)) humanize(c)
        ], rows: [
          for (final e in houses.entries)
            [
              keyLabel(e.key, houses: houseKeyed(houses.keys)),
              for (final c in _m(houses.values.first).keys.take(5))
                _s(_m(e.value)[c]),
            ],
        ]),
      ]),
  ];
}

List<Widget> samhitaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    StatGrid(tiles: [
      StatTile(label: 'Report', value: _s(d['report_type'])),
      StatTile(label: 'Time', value: _s(d['timestamp'])),
    ]),
    for (final e in d.entries)
      if (!{'report_type', 'timestamp'}.contains(e.key))
        _card(humanize(e.key), Icons.public, [
          if (e.value is Map)
            KeyValueTable(rows: [
              for (final x in _m(e.value).entries)
                if (_scalarish(x.value)) (humanize(x.key), _s(x.value)),
            ])
          else if (e.value is List)
            BulletList(items: _l(e.value).map(_s).toList())
          else
            Text(_s(e.value), softWrap: true),
        ]),
  ];
}

List<Widget> samudrikaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    StatGrid(tiles: [
      StatTile(label: 'Harmony', value: _num(d['harmony_percentage'], '%')),
      StatTile(label: 'Verdict', value: _s(d['overall_verdict'])),
      StatTile(label: 'Paradigm', value: _s(d['paradigm'])),
    ]),
    for (final k in [
      'dimensional_analysis',
      'qualitative_analysis',
      'astrological_correlations',
    ])
      if (d[k] != null)
        _card(humanize(k), Icons.face_retouching_natural, [
          if (_m(d[k]).isNotEmpty)
            KeyValueTable(rows: [
              for (final e in _m(d[k]).entries)
                if (_scalarish(e.value)) (humanize(e.key), _s(e.value)),
            ])
          else
            Text(_s(d[k]), softWrap: true),
        ]),
  ];
}

List<Widget> satyacharyaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    for (final e in d.entries)
      _card(humanize(e.key), Icons.star_outline, [
        if (e.value is Map)
          KeyValueTable(rows: [
            for (final x in _m(e.value).entries)
              if (_scalarish(x.value)) (humanize(x.key), _s(x.value)),
          ])
        else
          Text(_s(e.value), softWrap: true),
      ]),
  ];
}

List<Widget> bhriguBinduVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    StatGrid(tiles: [
      StatTile(label: 'Sign', value: _s(d['sign'])),
      StatTile(label: 'House', value: _house(d['house'])),
      StatTile(
          label: 'Longitude', value: _lon(d['longitude'], d['longitude_dms'])),
    ]),
  ];
}

List<Widget> bhriguKeysVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    for (final e in d.entries)
      _card(humanize(e.key), Icons.vpn_key_outlined, [
        if (e.value is List)
          BulletList(items: _l(e.value).map(_s).toList())
        else if (e.value is Map)
          KeyValueTable(rows: [
            for (final x in _m(e.value).entries) (humanize(x.key), _s(x.value)),
          ])
        else
          Text(_s(e.value), softWrap: true),
      ]),
  ];
}

List<Widget> ankaYantraVisuals(BuildContext context, Object? data) {
  final yantras = _m(_m(data)['Navagraha_Yantras']);
  if (yantras.isEmpty) {
    return [_empty('No yantras in this report.')];
  }
  return [
    for (final e in yantras.entries)
      _card(humanize(e.key), Icons.grid_4x4, [
        if (_l(_m(e.value)['square']).isNotEmpty) ...[
          MagicSquare(grid: [
            for (final row in _l(_m(e.value)['square'])) _l(row),
          ]),
          Text(
            [
              if (_m(e.value)['magic_constant'] != null)
                'Sum ${_s(_m(e.value)['magic_constant'])}',
              if (_m(e.value)['valid'] == true) 'valid',
              if (_m(e.value)['valid'] == false) 'not valid',
              if (_m(e.value)['type'] != null) _s(_m(e.value)['type']),
            ].join(' · '),
            softWrap: true,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        KeyValueTable(rows: [
          for (final x in _m(e.value).entries)
            if (x.key != 'square' && _scalarish(x.value))
              (humanize(x.key), _s(x.value)),
        ]),
      ]),
  ];
}

List<Widget> kalaNirnayaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    for (final e in d.entries)
      _card(humanize(e.key), Icons.event_available, [
        if (e.value is Map)
          KeyValueTable(rows: [
            for (final x in _m(e.value).entries) (humanize(x.key), _s(x.value)),
          ])
        else if (e.value is List)
          BulletList(items: _l(e.value).map(_s).toList())
        else
          Text(_s(e.value), softWrap: true),
      ]),
  ];
}

List<Widget> suryaSiddhantaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final planets = _m(d['Planets']);
  final cols = planets.isEmpty
      ? <String>[]
      : _m(planets.values.first).keys.take(5).toList();
  return [
    StatGrid(tiles: [
      StatTile(label: 'UTC', value: _s(d['Datetime_UTC'])),
      StatTile(label: 'Julian day', value: _s(d['Julian_Day_UTC'])),
      StatTile(label: 'Ahargana', value: _s(d['Surya_Siddhanta_Ahargana'])),
    ]),
    if (_m(d['Vedanga_Jyotisha']).isNotEmpty)
      _card('Vedanga jyotisha', Icons.brightness_5, [
        KeyValueTable(rows: [
          for (final e in _m(d['Vedanga_Jyotisha']).entries)
            (humanize(e.key), _s(e.value)),
        ]),
      ]),
    if (cols.isNotEmpty)
      _card('Planets (Surya Siddhanta)', Icons.public, [
        DataTableCard(columns: [
          'Planet',
          for (final c in cols) humanize(c)
        ], rows: [
          for (final e in planets.entries)
            [e.key, for (final c in cols) _s(_m(e.value)[c])],
        ]),
      ]),
  ];
}

List<Widget> dashaTimelineVisuals(BuildContext context, Object? data) {
  final periods = periodsFromJson(data);
  if (periods != null) {
    final now = nowFor(periods);
    return [
      InfoCard(
        title: 'Running periods',
        icon: Icons.timelapse,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TimelineStrip(periods: periods, now: now),
            const SizedBox(height: 8),
            TimelineView(periods: periods, now: now),
          ],
        ),
      ),
    ];
  }
  final d = _m(data);
  if (d.isEmpty) {
    return [_empty('No dasha periods in this report.')];
  }
  return [
    for (final e in d.entries)
      _card(humanize(e.key), Icons.timeline, [
        if (e.value is Map)
          KeyValueTable(rows: [
            for (final x in _m(e.value).entries) (humanize(x.key), _s(x.value)),
          ])
        else if (e.value is List)
          BulletList(items: _l(e.value).map(_s).toList())
        else
          Text(_s(e.value), softWrap: true),
      ]),
  ];
}

List<Widget> divisionalChartVisuals(BuildContext context, Object? data) {
  if (data is! Map) {
    return [_empty('No chart data.')];
  }
  final chart = data.cast<String, Object?>();
  return [
    _DivisionalChartView(chart: chart),
  ];
}

class _DivisionalChartView extends StatefulWidget {
  const _DivisionalChartView({required this.chart});
  final Map<String, Object?> chart;
  @override
  State<_DivisionalChartView> createState() => _DivisionalChartViewState();
}

class _DivisionalChartViewState extends State<_DivisionalChartView> {
  ChartStyle _style = ChartStyle.north;
  ChartOrigin _origin = ChartOrigin.lagna;
  Map<String, Object?>? _override;

  String _labelOf(Map<String, Object?> chart) {
    final c = chart['chart'] ?? chart['name'];
    return c == null ? 'Chart' : '$c';
  }

  @override
  Widget build(BuildContext context) {
    final chart = _override ?? widget.chart;
    final moon = moonSignOf(chart);
    final c = ReportScope.of(context);
    final vargas = c?.files('Divisional_Charts') ?? const <String>[];
    final selected = _labelOf(chart);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (vargas.length > 1)
          VargaStepper(
            vargas: vargas,
            selected: vargas.contains(selected) ? selected : vargas.first,
            onSelected: (v) async {
              final data = await c!.load('Divisional_Charts/$v');
              if (!mounted || data is! Map) return;
              setState(() => _override = data.cast<String, Object?>());
            },
          ),
        _card(
          _labelOf(chart),
          Icons.grid_view_rounded,
          [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<ChartStyle>(
                segments: const [
                  ButtonSegment(value: ChartStyle.north, label: Text('North')),
                  ButtonSegment(value: ChartStyle.south, label: Text('South')),
                ],
                selected: {_style},
                onSelectionChanged: (v) => setState(() => _style = v.first),
              ),
            ),
            const SizedBox(height: 8),
            ChartOriginToggle(
              value: _origin,
              moonOk: moon != null,
              onChanged: (o) => setState(() => _origin = o),
            ),
            const SizedBox(height: 8),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: KundliChart(
                  data: reorientChart(
                      KundliChartData.fromExport(chart), _origin,
                      moonSign: moon),
                  style: _style,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const KundliChartLegend(),
          ],
          subtitle: [
            if (chart['system'] != null) '${chart['system']}',
            if (chart['ayanamsa'] != null) '${chart['ayanamsa']}',
          ].where((e) => e.isNotEmpty).join(' · '),
        ),
        _card(
            'Positions (DMS)', Icons.straighten, [ChartDmsList(chart: chart)]),
      ],
    );
  }
}

List<Widget> panchangaAlmanacVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  // Festival / vrat list payloads.
  if (data is List) {
    final rows = data.map(_m).toList();
    if (rows.isEmpty) {
      return [_empty('No almanac entries.')];
    }
    final cols = rows.first.keys.take(6).toList();
    return [
      _card('Almanac', Icons.calendar_month, [
        DataTableCard(columns: [
          for (final c in cols) humanize(c)
        ], rows: [
          for (final r in rows.take(80)) [for (final c in cols) _s(r[c])],
        ]),
      ]),
    ];
  }

  final today = _m(d['today']);
  final details =
      _m(today['details']).isNotEmpty ? _m(today['details']) : _m(d['details']);
  if (details.isNotEmpty) {
    String limb(String key, List<String> prefer) {
      final m = _m(details[key]);
      for (final k in prefer) {
        if (m[k] != null) return _s(m[k]);
      }
      return _s(details[key]);
    }

    final tiles = <StatTile>[
      StatTile(label: 'Tithi', value: limb('Tithi', ['name', 'paksha_name'])),
      StatTile(
          label: 'Nakshatra',
          value: [
            limb('Nakshatra', ['name']),
            if (_m(details['Nakshatra'])['pada'] != null)
              'pada ${_s(_m(details['Nakshatra'])['pada'])}',
          ].where((e) => e.isNotEmpty).join(' · ')),
      StatTile(label: 'Yoga', value: limb('Yoga', ['name'])),
      StatTile(label: 'Karana', value: limb('Karana', ['name'])),
      StatTile(label: 'Vara', value: limb('Vara', ['name'])),
      if (details['Sunrise'] != null)
        StatTile(label: 'Sunrise', value: _s(details['Sunrise'])),
      if (details['Sunset'] != null)
        StatTile(label: 'Sunset', value: _s(details['Sunset'])),
      if (today['date'] != null || d['date'] != null)
        StatTile(label: 'Date', value: _s(today['date'] ?? d['date'])),
    ];
    final out = <Widget>[
      _card("Today's panchanga", Icons.wb_sunny_outlined, [
        StatGrid(tiles: tiles),
      ]),
    ];
    final muhurta = _m(d['muhurta_evaluation']);
    if (muhurta.isNotEmpty) {
      out.add(_card('Muhurta windows', Icons.schedule, [
        KeyValueTable(rows: [
          for (final e in muhurta.entries)
            if (_scalarish(e.value)) (humanize(e.key), _s(e.value)),
        ]),
        for (final e in muhurta.entries)
          if (e.value is List && _l(e.value).every((x) => x is Map))
            DataTableCard(columns: [
              for (final c in _m(_l(e.value).first).keys.take(5)) humanize(c)
            ], rows: [
              for (final r in _l(e.value).map(_m).take(24))
                [for (final c in _m(_l(e.value).first).keys.take(5)) _s(r[c])],
            ]),
      ]));
    }
    // Remaining nested sections (skip the five limbs already shown).
    const shown = {
      'Tithi',
      'Nakshatra',
      'Yoga',
      'Karana',
      'Vara',
      'Sunrise',
      'Sunset',
      'Display_Settings',
      'Units',
    };
    for (final e in details.entries) {
      if (shown.contains(e.key) || _scalarish(e.value)) continue;
      if (e.value is Map) {
        final rows = [
          for (final x in _m(e.value).entries)
            if (_scalarish(x.value)) (humanize(x.key), _s(x.value)),
        ];
        if (rows.isNotEmpty) {
          out.add(_card(humanize(e.key), Icons.event_note, [
            KeyValueTable(rows: rows),
          ]));
        }
      } else if (e.value is List && _l(e.value).every((x) => x is Map)) {
        final cols = _m(_l(e.value).first).keys.take(5).toList();
        out.add(_card(humanize(e.key), Icons.event_note, [
          DataTableCard(columns: [
            for (final c in cols) humanize(c)
          ], rows: [
            for (final r in _l(e.value).map(_m).take(40))
              [for (final c in cols) _s(r[c])],
          ]),
        ]));
      }
    }
    return out;
  }

  // Month calendar.
  final calendar = _l(d['calendar']);
  if (calendar.isNotEmpty && calendar.every((x) => x is Map)) {
    final cols = _m(calendar.first).keys.take(6).toList();
    return [
      if (_m(d['meta']).isNotEmpty)
        StatGrid(tiles: [
          for (final e in _m(d['meta']).entries.take(6))
            if (_scalarish(e.value))
              StatTile(label: humanize(e.key), value: _s(e.value)),
        ]),
      _card('Month calendar', Icons.calendar_month, [
        DataTableCard(columns: [
          for (final c in cols) humanize(c)
        ], rows: [
          for (final r in calendar.map(_m).take(40))
            [for (final c in cols) _s(r[c])],
        ]),
      ]),
    ];
  }

  // Eclipses list.
  final eclipses = _l(d['eclipses']);
  if (eclipses.isNotEmpty && eclipses.every((x) => x is Map)) {
    final cols = _m(eclipses.first).keys.take(6).toList();
    return [
      _card('Eclipses', Icons.brightness_2, [
        DataTableCard(columns: [
          for (final c in cols) humanize(c)
        ], rows: [
          for (final r in eclipses.map(_m).take(60))
            [for (final c in cols) _s(r[c])],
        ]),
      ]),
    ];
  }

  // Festivals / vrats: either a flat list or the by_date almanac shape.
  for (final key in ['festivals', 'vrats', 'events', 'observances']) {
    final block = d[key];
    final list = _l(block);
    final byDate = _m(_m(block)['by_date']);
    final rows = <Map<String, Object?>>[];
    if (list.isNotEmpty && list.every((x) => x is Map)) {
      rows.addAll(list.map(_m));
    } else if (byDate.isNotEmpty) {
      for (final e in byDate.entries) {
        for (final item in _l(e.value).map(_m)) {
          rows.add({'date': e.key, ...item});
        }
      }
    }
    if (rows.isEmpty) continue;
    final meta = _m(block);
    final tiles = <StatTile>[
      if (meta['year'] != null)
        StatTile(label: 'Year', value: _s(meta['year'])),
      if (meta['festival_day_count'] != null)
        StatTile(label: 'Festival days', value: _s(meta['festival_day_count'])),
      if (meta['festival_entry_count'] != null)
        StatTile(
            label: 'Festival entries', value: _s(meta['festival_entry_count'])),
      if (meta['vrat_day_count'] != null)
        StatTile(label: 'Vrat days', value: _s(meta['vrat_day_count'])),
      if (meta['vrat_entry_count'] != null)
        StatTile(label: 'Vrat entries', value: _s(meta['vrat_entry_count'])),
      if (meta['total_festivals'] != null)
        StatTile(
            label: 'Catalog festivals', value: _s(meta['total_festivals'])),
      if (meta['total_vrats'] != null)
        StatTile(label: 'Catalog vrats', value: _s(meta['total_vrats'])),
    ];
    const prefer = [
      'date',
      'name',
      'deity',
      'fasting',
      'observance_note',
      'description',
    ];
    final cols = [
      for (final c in prefer)
        if (rows.any((r) => r[c] != null)) c,
    ];
    return [
      if (tiles.isNotEmpty) StatGrid(tiles: tiles),
      _card(humanize(key), Icons.celebration, [
        DataTableCard(columns: [
          for (final c in cols) humanize(c)
        ], rows: [
          for (final r in rows.take(120))
            [
              for (final c in cols)
                if (c == 'fasting' && r[c] == true)
                  'Yes'
                else if (c == 'fasting' && r[c] == false)
                  'No'
                else if (c == 'fasting')
                  _s(r[c])
                else
                  _s(r[c]),
            ],
        ]),
      ]),
    ];
  }

  // Generic fallback for remaining almanac shapes.
  return [
    if (d.isNotEmpty)
      StatGrid(tiles: [
        for (final e in d.entries.take(8))
          if (_scalarish(e.value))
            StatTile(label: humanize(e.key), value: _s(e.value)),
      ]),
    for (final e in d.entries)
      if (!_scalarish(e.value))
        _card(humanize(e.key), Icons.event_note, [
          if (e.value is Map)
            KeyValueTable(rows: [
              for (final x in _m(e.value).entries)
                if (_scalarish(x.value)) (humanize(x.key), _s(x.value)),
            ])
          else if (e.value is List && _l(e.value).every((x) => x is Map))
            DataTableCard(columns: [
              for (final c in _m(_l(e.value).first).keys.take(5)) humanize(c)
            ], rows: [
              for (final r in _l(e.value).map(_m).take(40))
                [for (final c in _m(_l(e.value).first).keys.take(5)) _s(r[c])],
            ])
          else if (e.value is List)
            BulletList(items: _l(e.value).take(40).map(_s).toList())
          else
            Text(_s(e.value), softWrap: true),
        ]),
  ];
}

List<Widget> doshaAnalysisVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  if (d.isEmpty) {
    return [_empty('No dosha analysis in this report.')];
  }
  final scheme = Theme.of(context).colorScheme;
  final entries = [
    for (final e in d.entries)
      if (e.value is Map) (e.key, _m(e.value)),
  ];
  return [
    StatGrid(tiles: [
      for (final (k, v) in entries)
        StatTile(
          label: humanize(k),
          value: v['Has_Dosha'] == true ? 'Present' : 'Absent',
          caption: _s(v['Status'] ?? v['Type']),
          color: v['Has_Dosha'] == true ? scheme.error : Colors.green.shade700,
          icon: v['Has_Dosha'] == true
              ? Icons.warning_amber_rounded
              : Icons.check_circle_outline,
        ),
    ]),
    for (final (k, v) in entries)
      _card(
          humanize(k),
          Icons.shield_moon_outlined,
          [
            if (v['Description'] != null)
              Text(_s(v['Description']), softWrap: true),
            KeyValueTable(rows: [
              for (final e in v.entries)
                if (_scalarish(e.value) && e.key != 'Description')
                  (humanize(e.key), _s(e.value)),
            ]),
            for (final e in v.entries)
              if (e.value is List)
                BulletList(items: _l(e.value).map(_s).toList()),
            for (final e in v.entries)
              if (e.value is Map)
                KeyValueTable(rows: [
                  for (final x in _m(e.value).entries)
                    if (_scalarish(x.value)) (humanize(x.key), _s(x.value)),
                ]),
          ],
          subtitle: _s(v['Status'] ?? v['Type'])),
  ];
}

const Map<String, List<Widget> Function(BuildContext, Object?)>
    designedReports = {
  'Doshas/Dosha_Analysis': doshaAnalysisVisuals,
  'Jaimini/Chara_Karakas': charaKarakaVisuals,
  'Jaimini/Jaimini_Sthira_Karakas': sthiraKarakaVisuals,
  'Jaimini/Jaimini_Advanced_Report': jaiminiAdvancedVisuals,
  'Jaimini/Jaimini_AL_Transits': jaiminiTransitVisuals,
  'Jaimini/Jaimini_Amsha_Lagna_Transits': jaiminiTransitVisuals,
  'Jaimini/Jaimini_Karakamsha_Transits': jaiminiTransitVisuals,
  'Jaimini/Jaimini_Upapada_Transits': jaiminiTransitVisuals,
  'Jaimini/Jaimini_Trinity_Transits': jaiminiTransitVisuals,
  'Jaimini/Jaimini_Argala': argalaVisuals,
  'Jaimini/Jaimini_Shoola_Dasha': shoolaDashaVisuals,
  'Jaimini/Varga_Deities': vargaDeityVisuals,
  'KP/KP_Horary_Seed_241': kpHoraryVisuals,
  'Nadi/Bhrigu_Nandi_Nadi': bhriguNandiVisuals,
  'Nadi/Bhrigu_Annual_Progression': bhriguProgressionVisuals,
  'Nadi/Nadi_600_Amsha_Progression': nadiAmshaProgressionVisuals,
  'Nadi/Nadi_600_Amsha_Micro_Transits': microTransitVisuals,
  'Nadi/Nadi_Amsa_Projections': nadiAmsaProjectionVisuals,
  'Nadi/Nadi_Connections': nadiConnectionVisuals,
  'Nadi/Nadi_Directional_Transits': nadiTransitVisuals,
  'Nadi/Nadi_Navamsa_Tulya_Rasi': nadiTransitVisuals,
  'Nadi/Nadi_Transit_Timing': nadiTimingVisuals,
  'Tajika_Varshphal/Tajika_Annual_Yogini_Dasha': tajikaYoginiVisuals,
  'Tajika_Varshphal/Tajika_Patyayini_Dasha': tajikaPatyayiniVisuals,
  'Tajika_Varshphal/Tajika_Aspect_Pairs': tajikaAspectVisuals,
  'Tajika_Varshphal/Tajika_Elements': tajikaElementVisuals,
  'Tajika_Varshphal/Tajika_Natal_Yogas': tajikaNatalYogaVisuals,
  'Tajika_Varshphal/Tajika_Sahams': tajikaSahamVisuals,
  'Tajika_Varshphal/Tajika_Yogas': tajikaYogaVisuals,
  'Tajika_Varshphal/Year_Lord': yearLordVisuals,
  'Lal_Kitab/Lal_Kitab_Report': lalKitabReportVisuals,
  'Lal_Kitab/Lal_Kitab_35Y_Dasha': lalKitabDashaVisuals,
  'Lal_Kitab/Lal_Kitab_Debts': lalKitabDebtVisuals,
  'Medical_Gemology/Longevity_Report': longevityVisuals,
  'Medical_Gemology/Varahamihira_Longevity': longevityVisuals,
  'Medical_Gemology/Gemology_Ratna_Report': gemologyVisuals,
  'Medical_Gemology/Medical_Astrology_Report': medicalVisuals,
  'Classical_Texts/Hemadri_Remedial_Report': remedyVisuals,
  'Esoteric_Mystic/Sudarshana_Chakra': sudarshanaVisuals,
  'Esoteric_Mystic/Sarvatobhadra_Chakra': sarvatobhadraVisuals,
  'Esoteric_Mystic/TriPataki_Chakra': tripatakiVisuals,
  'Esoteric_Mystic/Navagraha_Magic_Squares': magicSquareVisuals,
  'Dynamic_Anchors/Dual_Reference_Transits': dualReferenceVisuals,
  'Dynamic_Anchors/Transit_Vedha_Full_Report': vedhaVisuals,
  'Dynamic_Anchors/Prasna_Gochara_Transits': prasnaGocharaVisuals,
  'Dynamic_Anchors/Saptashalaka_Chakra': saptashalakaVisuals,
  'Medical_Gemology/Death_and_Longevity_Prediction': deathLongevityVisuals,
  'Nadi/Nadi_Report': nadiReportVisuals,
  'Shadbala_Avasthas/Shadbala_Report': shadbalaVisuals,
  'Shadbala_Avasthas/Vimshopaka_Bala': vimshopakaVisuals,
  'Shadbala_Avasthas/Ishta_Kashta_Phala': ishtaKashtaVisuals,
  'Shadbala_Avasthas/Avasthas_Classic': avasthaVisuals,
  'Shadbala_Avasthas/Planetary_Avasthas_Enhanced': avasthaVisuals,
  'Ashtakavarga/Ashtakavarga': ashtakavargaVisuals,
  'Core_Horoscope/House_Lords': houseLordVisuals,
  'Core_Horoscope/Planetary_States': planetaryStateVisuals,
  'Core_Horoscope/Dispositors': dispositorVisuals,
  'Dynamic_Anchors/Sakuna_Omen_Report': sakunaVisuals,
  'Dynamic_Anchors/Katapayadi_Numerology_Report': katapayadiVisuals,
  'Dynamic_Anchors/Prasna_Mathematics': prasnaMathVisuals,
  'Core_Horoscope/Special_Lagnas': specialLagnaVisuals,
  'Core_Horoscope/Combustion_Details': planetKeyedTableVisuals,
  'Core_Horoscope/Nakshatra_Attributes': planetKeyedTableVisuals,
  'Core_Horoscope/Sign_Attributes': planetKeyedTableVisuals,
  'Core_Horoscope/Sphutas': planetKeyedTableVisuals,
  'Core_Horoscope/Planetary_Analysis': planetKeyedTableVisuals,
  'Core_Horoscope/BPHS_Deep_Features': planetKeyedTableVisuals,
  'Core_Horoscope/Graha_Drishti_Aspects': aspectVisuals,
  'Core_Horoscope/Rashi_Drishti_Aspects': aspectVisuals,
  'Core_Horoscope/Western_Aspects': westernAspectVisuals,
  'Core_Horoscope/Bhava_Chalit_Chart': bhavaChalitVisuals,
  'Dynamic_Anchors/Samhita_Mundane_Report': samhitaVisuals,
  'Dynamic_Anchors/Samudrika_Physiognomy_Report': samudrikaVisuals,
  'Satyacharya_Bhrigu/Satyacharya_Report': satyacharyaVisuals,
  'Satyacharya_Bhrigu/Bhrigu_Bindu': bhriguBinduVisuals,
  'Satyacharya_Bhrigu/Bhrigu_Keys': bhriguKeysVisuals,
  'Classical_Texts/Anka_Yantra_Report': ankaYantraVisuals,
  'Classical_Texts/Kala_Nirnaya_Report': kalaNirnayaVisuals,
  'Classical_Texts/Surya_Siddhanta_Ephemeris': suryaSiddhantaVisuals,
  'Dashas/Ashtakavarga_Dasha': dashaTimelineVisuals,
  'Dashas/BPHS_Amshayu_Ayur_Dasha': dashaTimelineVisuals,
  'Dashas/BPHS_Chakra_Dasha': dashaTimelineVisuals,
  'Dashas/BPHS_Karaka_Dasha': dashaTimelineVisuals,
  'Dashas/BPHS_Kendra_Dasha': dashaTimelineVisuals,
  'Dashas/BPHS_Naisargika_Dasha': dashaTimelineVisuals,
  'Dashas/BPHS_Panchasvara_Dasha': dashaTimelineVisuals,
  'Dashas/BPHS_Pindayu_Ayur_Dasha': dashaTimelineVisuals,
  'Dashas/BPHS_Sandhya_Dasha': dashaTimelineVisuals,
  'Dashas/BPHS_Saptashiti_Dasha': dashaTimelineVisuals,
  'Dashas/BPHS_Shastihayani_Dasha': dashaTimelineVisuals,
  'Dashas/BPHS_Shishu_Dasha': dashaTimelineVisuals,
  'Dashas/BPHS_Sthira_Dasha': dashaTimelineVisuals,
  'Dashas/BPHS_Tara_Dasha': dashaTimelineVisuals,
  'Dashas/BPHS_Trikona_Dasha': dashaTimelineVisuals,
  'Dashas/BPHS_Yogardha_Dasha': dashaTimelineVisuals,
  'Dashas/Conditional_Dasha_Status': dashaTimelineVisuals,
  'Dashas/Conditional_Dashas_Full': dashaTimelineVisuals,
  'Dashas/Jaimini_Chara_Dasha': dashaTimelineVisuals,
  'Dashas/Jaimini_Chara_Paryaya': dashaTimelineVisuals,
  'Dashas/Jaimini_Drekkana_Dasha': dashaTimelineVisuals,
  'Dashas/Jaimini_Drig_Dasha': dashaTimelineVisuals,
  'Dashas/Jaimini_Mandooka_Dasha': dashaTimelineVisuals,
  'Dashas/Jaimini_Moola_Dasha': dashaTimelineVisuals,
  'Dashas/Jaimini_Narayana_Dasha': dashaTimelineVisuals,
  'Dashas/Jaimini_Navamsha_Dasha': dashaTimelineVisuals,
  'Dashas/Jaimini_Sthira_Dasha': dashaTimelineVisuals,
  'Dashas/Jaimini_Surya_Dasha': dashaTimelineVisuals,
  'Dashas/Jaimini_Trikona_Dasha': dashaTimelineVisuals,
  'Dashas/Kaala_Chakra_Dasha': dashaTimelineVisuals,
  'Dashas/Satyacharya_Dasha_Timeline': dashaTimelineVisuals,
  'Dashas/Tajika_Mudda_Dasha': dashaTimelineVisuals,
  'Dashas/Vimsottari_Dasha_Timeline': dashaTimelineVisuals,
  'Dashas/Yogini_Dasha_Timeline': dashaTimelineVisuals,
  'Divisional_Charts/D1': divisionalChartVisuals,
  'Divisional_Charts/D10': divisionalChartVisuals,
  'Divisional_Charts/D108': divisionalChartVisuals,
  'Divisional_Charts/D11': divisionalChartVisuals,
  'Divisional_Charts/D12': divisionalChartVisuals,
  'Divisional_Charts/D144': divisionalChartVisuals,
  'Divisional_Charts/D150': divisionalChartVisuals,
  'Divisional_Charts/D16': divisionalChartVisuals,
  'Divisional_Charts/D2': divisionalChartVisuals,
  'Divisional_Charts/D20': divisionalChartVisuals,
  'Divisional_Charts/D24': divisionalChartVisuals,
  'Divisional_Charts/D27': divisionalChartVisuals,
  'Divisional_Charts/D3': divisionalChartVisuals,
  'Divisional_Charts/D30': divisionalChartVisuals,
  'Divisional_Charts/D300': divisionalChartVisuals,
  'Divisional_Charts/D4': divisionalChartVisuals,
  'Divisional_Charts/D40': divisionalChartVisuals,
  'Divisional_Charts/D45': divisionalChartVisuals,
  'Divisional_Charts/D5': divisionalChartVisuals,
  'Divisional_Charts/D6': divisionalChartVisuals,
  'Divisional_Charts/D60': divisionalChartVisuals,
  'Divisional_Charts/D7': divisionalChartVisuals,
  'Divisional_Charts/D72': divisionalChartVisuals,
  'Divisional_Charts/D8': divisionalChartVisuals,
  'Divisional_Charts/D81': divisionalChartVisuals,
  'Divisional_Charts/D9': divisionalChartVisuals,
  'Divisional_Charts/Moon_Chart': divisionalChartVisuals,
  'Divisional_Charts/Sun_Chart': divisionalChartVisuals,
  'panchanga/eclipses_2026_2032': panchangaAlmanacVisuals,
  'panchanga/festivals_2026': panchangaAlmanacVisuals,
  'panchanga/festivals_only_2026': panchangaAlmanacVisuals,
  'panchanga/month_2026_06': panchangaAlmanacVisuals,
  'panchanga/today': panchangaAlmanacVisuals,
  'panchanga/vrats_2026': panchangaAlmanacVisuals,
};
