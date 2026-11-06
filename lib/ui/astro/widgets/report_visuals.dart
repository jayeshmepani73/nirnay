import 'package:flutter/material.dart';

import '../auto_view.dart';
import 'arudha_visuals.dart';
import 'cards.dart';
import 'humanize.dart';
import 'plots.dart';
import 'report_scope.dart';
import 'timeline.dart';
import 'transit_chart.dart';
import 'vastu_visuals.dart';

/// Dedicated visuals for the panchanga, muhurta, svara, prashna, transit
/// and marriage report files. Each builder returns cards shown above the
/// file's full generic view.
typedef ReportBuilder = List<Widget> Function(BuildContext, Object?);

Map<String, Object?> _m(Object? v) =>
    v is Map ? v.map((k, x) => MapEntry('$k', x)) : const {};
List<Object?> _l(Object? v) => v is List ? v : const [];
String _t(Object? v) => switch (v) {
      null => '—',
      final bool b => b ? 'Yes' : 'No',
      final double d => d.toStringAsFixed(d.abs() >= 100 ? 2 : 3),
      _ => displayText('$v'),
    };

Color _good(bool? ok) => ok == null
    ? Colors.blueGrey
    : (ok ? Colors.green.shade700 : Colors.red.shade700);

/// Rows of a flat map, scalar values only, with readable keys.
List<(String, String)> _rows(Object? v, {Set<String> skip = const {}}) => [
      for (final e in _m(v).entries)
        if (!skip.contains(e.key) && e.value is! Map && e.value is! List)
          (humanize(e.key), _t(e.value)),
    ];

Widget _kv(String title, Object? v,
        {IconData? icon, Set<String> skip = const {}}) =>
    InfoCard(
        title: title,
        icon: icon,
        child: KeyValueTable(rows: _rows(v, skip: skip)));

// ---------------------------------------------------------------- natal

/// Core_Horoscope/Natal_Horoscope_Analysis.
List<Widget> natalAnalysisVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final b = _m(d['Basic_Details']);
  final p = _m(d['Panchanga']);
  final dosha = _m(d['Dosha_Analysis']);
  final fav = _m(d['Favourable_Points']);
  final gems = _m(fav['Gemstones']);
  return [
    StatGrid(tiles: [
      StatTile(
          label: 'Ascendant',
          value: _t(b['Ascendant']),
          caption: 'Lord ${_t(b['Ascendant_Lord'])}',
          icon: Icons.north_east),
      StatTile(
          label: 'Moon sign',
          value: _t(b['Rasi']),
          caption: 'Lord ${_t(b['Rasi_Lord'])}',
          icon: Icons.nightlight_round),
      StatTile(
          label: 'Nakshatra',
          value: _t(b['Nakshatra']),
          caption: 'Pada ${_t(b['Charan'])} · ${_t(b['Nakshatra_Lord'])}',
          icon: Icons.star_outline),
      StatTile(
          label: 'Dasha balance',
          value: _t(_m(d['Chart_Auxiliary'])['Dasha_Balance']),
          icon: Icons.hourglass_bottom),
    ]),
    InfoCard(
      title: 'Birth panchanga',
      icon: Icons.wb_twilight,
      child: KeyValueTable(rows: [
        (
          'Tithi',
          '${_t(_m(p['Tithi'])['name'])} (${_t(_m(p['Tithi'])['paksha_name'])})'
        ),
        ('Weekday', _t(_m(p['Vara'])['name'])),
        (
          'Nakshatra',
          '${_t(_m(p['Nakshatra'])['name'])} · pada ${_t(_m(p['Nakshatra'])['pada'])}'
        ),
        ('Yoga', _t(_m(p['Yoga'])['name'])),
        ('Karana', _t(_m(p['Karana'])['name'])),
        ('Sunrise', _t(p['Sunrise'])),
        ('Sunset', _t(p['Sunset'])),
        ('Ishtkaal', _t(p['Ishtkaal'])),
      ]),
    ),
    _kv('Hindu calendar', d['Hindu_Calendar'], icon: Icons.calendar_month),
    InfoCard(
      title: 'Doshas',
      icon: Icons.shield_moon_outlined,
      child: Column(children: [
        for (final e in dosha.entries)
          ListTile(
            dense: true,
            leading: Icon(
                _m(e.value)['Has_Dosha'] == true
                    ? Icons.warning_amber
                    : Icons.check_circle_outline,
                color: _good(_m(e.value)['Has_Dosha'] != true)),
            title: Text(humanize(e.key)),
            subtitle: Text(_t(_m(e.value)['Description'])),
          ),
      ]),
    ),
    _kv('Avakahada chakra', d['Avkahada_Chakra'], icon: Icons.blur_on),
    _kv('Ghatak chakra (unfavourable)', d['Ghatak_Chakra'],
        icon: Icons.do_not_disturb_on_outlined),
    _kv('Numerology', fav['Numerology'], icon: Icons.pin_outlined),
    InfoCard(
      title: 'Gemstones',
      icon: Icons.diamond_outlined,
      child: DataTableCard(
        columns: const ['Kind', 'Stone', 'Planet', 'Metal'],
        rows: [
          for (final e in gems.entries)
            [
              humanize(e.key),
              _t(_m(e.value)['Stone']),
              _t(_m(e.value)['Planet']),
              _t(_m(e.value)['Metal'])
            ],
        ],
      ),
    ),
    _kv('Lucky points', fav['Astrological_Points'],
        icon: Icons.thumb_up_alt_outlined),
    _kv('Birth details', d['Birth_Details'], icon: Icons.place_outlined),
    _kv('Configuration', d['Configuration'], icon: Icons.settings_outlined),
  ];
}

// ---------------------------------------------------------------- muhurta

/// Panchanga_Muhurta/Muhurta_Report.
List<Widget> muhurtaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final hora = _m(d['Hora']);
  final ch = _m(d['Chogadiya']);
  final pr = _m(d['Panchaka_Rahita']);
  final tb = _m(d['Tarabala']);
  final cb = _m(d['Chandrabala']);
  final ab = _m(d['Abhijit_Muhurta']);
  return [
    StatGrid(tiles: [
      if (hora.isNotEmpty)
        StatTile(
            label: 'Hora',
            value: _t(hora['ruler']),
            caption:
                '#${_t(hora['hora_number'])} · ${_t(hora['hora_duration_minutes'])}',
            icon: Icons.schedule),
      if (ch.isNotEmpty)
        StatTile(
            label: 'Choghadiya',
            value: _t(ch['name']),
            caption: '${_t(ch['mode'])} #${_t(ch['division'])}',
            color: _good(ch['is_auspicious'] as bool?),
            icon: Icons.view_week_outlined),
      // Tarabala and Chandrabala are natal-relative; the electional
      // (birth-free) muhurta has neither.
      if (tb.isNotEmpty)
        StatTile(
            label: 'Tarabala',
            value: _t(tb['tara_name']),
            caption: _t(tb['tara_english']),
            color: _good(tb['is_tarabala_good'] as bool?),
            icon: Icons.star_half),
      if (cb.isNotEmpty)
        StatTile(
            label: 'Chandrabala',
            value: 'House ${_t(cb['house_from_moon'])}',
            caption: _t(cb['effect']),
            color: _good(cb['is_chandrabala_good'] as bool?),
            icon: Icons.brightness_3),
      StatTile(
          label: 'Panchaka',
          value: _t(pr['panchaka_name']),
          caption: _t(pr['description']),
          color: _good(pr['is_auspicious'] as bool?),
          icon: Icons.filter_5),
    ]),
    if (d['Rahu_Kaal_Gulika_Yamaganda'] != null)
      InfoCard(
        title: 'Inauspicious periods today',
        icon: Icons.block,
        child: DataTableCard(
          columns: const ['Period', 'Start', 'End', 'Length'],
          rows: [
            for (final e in _m(d['Rahu_Kaal_Gulika_Yamaganda']).entries)
              [
                humanize(e.key),
                _t(_m(e.value)['start']),
                _t(_m(e.value)['end']),
                _t(_m(e.value)['duration_min'])
              ],
          ],
        ),
      ),
    if (ab.isNotEmpty)
      InfoCard(
        title: 'Abhijit muhurta',
        icon: Icons.wb_sunny_outlined,
        subtitle: _t(ab['nature']),
        child: KeyValueTable(rows: [
          ('Start', _t(ab['abhijit_start'])),
          ('Solar noon', _t(ab['solar_noon'])),
          ('End', _t(ab['abhijit_end'])),
          ('Length', _t(ab['muhurta_duration_minutes'])),
          ('Suitable for', _t(ab['suitable_for'])),
        ]),
      ),
    InfoCard(
      title: 'Mahadoshas now',
      icon: Icons.report_gmailerrorred,
      child: _l(d['Mahadoshas']).isEmpty
          ? const Text('None of the 21 mahadoshas is active.')
          : DataTableCard(columns: const [
              'Dosha',
              'Severity',
              'Meaning'
            ], rows: [
              for (final x in _l(d['Mahadoshas']))
                [_t(_m(x)['name']), _t(_m(x)['severity']), _t(_m(x)['desc'])],
            ]),
    ),
    if (cb.isNotEmpty)
      InfoCard(
        title: 'Chandrabala houses from the natal Moon',
        icon: Icons.brightness_3,
        child: ChipWrap(
            labels: [
              for (var h = 1; h <= 12; h++)
                '$h ${_l(cb['auspicious_houses']).contains(h) ? '✓' : '✗'}',
            ],
            selected:
                '${cb['house_from_moon']} ${_l(cb['auspicious_houses']).contains(cb['house_from_moon']) ? '✓' : '✗'}'),
      ),
  ];
}

/// Parts of the muhurta report that Today's "Right now" card already
/// shows for the current moment (and the day sheet tabs for the day).
const muhurtaShownOnToday = [
  'Hora',
  'Chogadiya',
  'Rahu_Kaal_Gulika_Yamaganda',
  'Abhijit_Muhurta',
];

/// The muhurta report for the Muhurta tab, without [muhurtaShownOnToday].
List<Widget> electionalMuhurtaVisuals(BuildContext context, Object? data) {
  final d = {..._m(data)}
    ..removeWhere((k, _) => muhurtaShownOnToday.contains(k));
  return [
    ...muhurtaVisuals(context, d),
    const InfoCard(
      title: 'Hora, Choghadiya, Rahu Kaal and Abhijit',
      icon: Icons.wb_sunny_outlined,
      child: Text('These run on the Today tab under "Right now", and a '
          "day's full tables are in its day sheet in the Month tab."),
    ),
  ];
}

/// Panchanga_Muhurta/Panchanga_Predictions.
List<Widget> panchangaPredictionVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    StatGrid(tiles: [
      StatTile(
          label: 'Vishti (Bhadra) karana',
          value: _t(d['is_vishti_karana']),
          color: _good(d['is_vishti_karana'] != true),
          icon: Icons.warning_amber),
    ]),
    InfoCard(
      title: 'Birth panchanga predictions',
      icon: Icons.auto_stories_outlined,
      child: Column(children: [
        for (final e in _m(d['predictions']).entries)
          ListTile(
              dense: true,
              title: Text(humanize(e.key)),
              subtitle: Text(_t(e.value))),
      ]),
    ),
  ];
}

/// Panchanga_Muhurta/Kunda_Lagna_Rectification.
List<Widget> kundaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final lon = (d['kunda_longitude'] as num?)?.toDouble() ?? 0;
  return [
    StatGrid(tiles: [
      StatTile(
          label: 'Kunda longitude',
          value: '${lon.toStringAsFixed(2)}°',
          icon: Icons.explore),
      StatTile(
          label: 'Nakshatra',
          value: _t(d['nakshatra']),
          caption: 'Pada ${_t(d['pada'])}',
          icon: Icons.star_outline),
      StatTile(label: 'Lord', value: _t(d['lord']), icon: Icons.person_outline),
    ]),
    InfoCard(
      title: 'Position in the zodiac',
      icon: Icons.linear_scale,
      subtitle: 'Formula ${_t(d['formula'])}',
      child: HBarChartView(data: [Datum('Kunda', lon)], maxValue: 360),
    ),
  ];
}

/// Panchanga_Muhurta/Sankranti_Phala_Report.
List<Widget> sankrantiVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  return [
    StatGrid(tiles: [
      StatTile(
          label: 'Makara Sankranti ${_t(d['year'])}',
          value: _t(d['ingress_moment']),
          icon: Icons.wb_sunny),
    ]),
    _kv('Panchanga at the ingress', d['panchanga_at_ingress'],
        icon: Icons.wb_twilight),
    InfoCard(
      title: 'Forecast attributes',
      icon: Icons.public,
      child: Column(children: [
        for (final e in _m(d['sankranti_phala_comprehensive_forecast']).entries)
          SectionAccordion(
            title: humanize(e.key),
            subtitle: _t(_m(e.value)['name']),
            children: [Text(_t(_m(e.value)['prediction']))],
          ),
      ]),
    ),
  ];
}

// ---------------------------------------------------------------- rhythms

/// Dynamic_Anchors/Svara_Shastra_Report.
List<Widget> svaraVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final tiles = <Widget>[];
  for (final e in d.entries) {
    final v = _m(e.value);
    final scal = v.entries
        .where((x) => x.value is String || x.value is num || x.value is bool)
        .take(2)
        .toList();
    if (scal.isNotEmpty) {
      tiles.add(StatTile(
          label: humanize(e.key),
          value: _t(scal.first.value),
          caption: scal.length > 1
              ? '${humanize(scal[1].key)}: ${_t(scal[1].value)}'
              : null));
    }
  }
  return [
    if (tiles.isNotEmpty) StatGrid(tiles: tiles),
    for (final e in d.entries)
      if (e.value is Map)
        SectionAccordion(
            title: humanize(e.key),
            children: [KeyValueTable(rows: _rows(e.value))]),
  ];
}

/// Dynamic_Anchors/Biological_Rhythm_Report.
List<Widget> bioRhythmVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final ayu = _m(d['Ayurvedic_Profile']);
  final dosha = <Datum>[];
  void collect(Map<String, Object?> m) {
    for (final e in m.entries) {
      if (e.value is num &&
          const ['Vata', 'Pitta', 'Kapha'].any(e.key.contains)) {
        dosha.add(Datum(humanize(e.key), (e.value! as num).toDouble()));
      } else if (e.value is Map) {
        collect(_m(e.value));
      }
    }
  }

  collect(ayu);
  final pp = _m(d['Panchapakshi_Biorhythms']);
  return [
    StatGrid(tiles: [
      StatTile(
          label: 'Ritu at birth',
          value: _t(d['Hindu_Calendar_Ritu']),
          icon: Icons.eco_outlined),
      for (final e in pp.entries.where((x) => x.value is String).take(3))
        StatTile(
            label: humanize(e.key),
            value: _t(e.value),
            icon: Icons.flutter_dash),
    ]),
    if (dosha.isNotEmpty)
      InfoCard(
          title: 'Dosha balance',
          icon: Icons.spa_outlined,
          child: BarChartView(data: dosha.take(8).toList())),
    _kv('Ayurvedic profile', ayu, icon: Icons.spa_outlined),
    _kv('Panchapakshi', pp, icon: Icons.flutter_dash),
    ...svaraVisuals(context, d['Svara_Shastra']),
  ];
}

/// Dynamic_Anchors/Individual_Transit_Report.
List<Widget> individualTransitVisuals(BuildContext context, Object? data) {
  final overlay = [
    if (ReportScope.of(context) != null) const LiveTransitOverlay()
  ];
  final d = _m(data);
  final tb = _m(d['Tarabala']);
  final cb = _m(d['Chandrabala']);
  final kota = _m(d['Kota_Chakra_Analysis']);
  final bnn = _m(d['Bhrigu_Nandi_Nadi_Transits']);
  return [
    ...overlay,
    StatGrid(tiles: [
      StatTile(
          label: 'Tarabala',
          value: _t(tb['tara_name']),
          caption: _t(tb['tara_nature']),
          color: _good(tb['is_tarabala_good'] as bool?)),
      StatTile(
          label: 'Chandrabala',
          value: 'House ${_t(cb['house_from_moon'])}',
          caption: _t(cb['nature']),
          color: _good(cb['is_chandrabala_good'] as bool?)),
      StatTile(
          label: 'Janma nakshatra (Kota)', value: _t(kota['janma_nakshatra'])),
    ]),
    InfoCard(
      title: 'Kota chakra transits',
      icon: Icons.fort,
      child: DataTableCard(
        columns: const ['Planet', 'Nakshatra', 'Region', 'Path'],
        rows: [
          for (final e in _m(kota['transits']).entries)
            [
              e.key,
              _t(_m(e.value)['nakshatra']),
              _t(_m(e.value)['region']),
              _t(_m(e.value)['path'])
            ],
        ],
      ),
    ),
    InfoCard(
      title: 'Bhrigu Nandi Nadi links',
      icon: Icons.hub_outlined,
      subtitle: 'Natal planets each transiting planet meets',
      child: DataTableCard(
        columns: const ['Transit', 'In sign', 'Natal links'],
        rows: [
          for (final e in bnn.entries)
            [
              '${e.key} (${_t(_m(e.value)['transit_type'])})',
              _t(_m(e.value)['transit_sign']),
              [
                for (final x in _l(_m(e.value)['links']))
                  [
                    _t(_m(x)['type']).replaceAll(RegExp(r' \(.*\)'), ''),
                    _t(_m(x)['natal_planet']),
                  ].join(' '),
              ].join(' · '),
            ],
        ],
      ),
    ),
  ];
}

/// Dynamic_Anchors/Prashna_Horary_Report.
List<Widget> prashnaVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final v = _m(d['system_6_prashna_verdict']);
  final s = (v['score'] as num?)?.toDouble() ?? 0;
  final mx = (v['max_score'] as num?)?.toDouble() ?? 6;
  final st = _m(d['system_5_prashna_lagna_strength']);
  return [
    StatGrid(tiles: [
      StatTile(
          label: 'Verdict',
          value: '${s.toInt()} / ${mx.toInt()}',
          caption: _t(v['verdict']),
          color: _good(s >= mx / 2),
          icon: Icons.gavel),
      StatTile(label: 'Prashna lagna', value: _t(st['prashna_lagna'])),
      StatTile(label: 'Moon', value: _t(st['moon_sign'])),
      StatTile(
          label: 'Nadi',
          value: _t(_m(d['system_4_mook_prashna'])['active_nadi']),
          caption: _t(_m(d['system_4_mook_prashna'])['answer_tendency'])),
    ]),
    InfoCard(
        title: 'Score',
        icon: Icons.speed,
        child: HBarChartView(data: [Datum('Score', s)], maxValue: mx)),
    InfoCard(
        title: 'Factors',
        icon: Icons.checklist,
        child: BulletList(items: [for (final x in _l(v['factors'])) _t(x)])),
    InfoCard(
      title: 'Lagna strength',
      icon: Icons.fitness_center,
      child: KeyValueTable(rows: [
        ..._rows(st),
        ('Benefics in kendra', _l(st['benefics_in_kendra']).map(_t).join(', ')),
        (
          'Benefics in trikona',
          _l(st['benefics_in_trikona']).map(_t).join(', ')
        ),
        (
          'Malefics in dusthana',
          _l(st['malefics_in_dusthana']).map(_t).join(', ')
        ),
      ]),
    ),
    _kv('Chhatra rashi', d['system_2_chhatra_rashi'], icon: Icons.umbrella),
    _kv('Mook prashna', d['system_4_mook_prashna'], icon: Icons.air),
    SectionAccordion(
      title: 'House meanings',
      icon: Icons.house_outlined,
      children: [
        DataTableCard(columns: const [
          'House',
          'Signifies'
        ], rows: [
          for (final e in _m(d['reference_house_meanings']).entries)
            [keyLabel(e.key, houses: true), _t(e.value)],
        ]),
      ],
    ),
  ];
}

// ---------------------------------------------------------------- marriage

/// Relationship/Master_Marriage_Analysis.
List<Widget> marriageVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final verdict = _m(_m(d['Practical_Synthesis'])['Final_Synthesis_Verdict']);
  final portrait = _m(d['Spouse_Portrait']);
  final win = _m(_m(d['Metadata'])['Prediction_Window']);
  final affair = _m(_m(d['Primary_Systems'])['Affair_Index']);
  final dashaRows = <List<String>>[];
  for (final e in _m(d['Dasha_Timeline_Analysis']).entries) {
    for (final x in _l(e.value)) {
      final r = _m(x);
      if (r['start'] != null && r['end'] != null) {
        dashaRows.add([
          humanize(e.key),
          _t(r['lord'] ?? r['entity'] ?? r['sign']),
          _t(r['start']),
          _t(r['end']),
        ]);
      }
    }
  }
  final windows = <Period>[];
  for (final x in _l(d['Future_Transit_Summary'])) {
    final a = decimalYear(_m(x)['Window_Start']);
    final b = decimalYear(_m(x)['Window_End']);
    if (a != null && b != null && b > a) {
      windows.add(Period(label: _t(_m(x)['Sign_State']), start: a, end: b));
    }
  }
  return [
    StatGrid(tiles: [
      StatTile(
          label: 'Promise',
          value: _t(verdict['Promise']),
          icon: Icons.favorite),
      StatTile(
          label: 'Window',
          value: 'Age ${_t(win['Age_Start'])}–${_t(win['Age_End'])}',
          icon: Icons.date_range),
      StatTile(
          label: 'Spouse nakshatra',
          value: _t(portrait['Nakshatra']),
          caption: 'Lord ${_t(portrait['Lord'])}',
          icon: Icons.star_outline),
      StatTile(
          label: 'Affair index',
          value: _t(affair['Affair_Propensity_Score']),
          icon: Icons.insights),
    ]),
    if (dashaRows.isNotEmpty)
      InfoCard(
          title: 'Marriage dasha windows',
          icon: Icons.timeline,
          child: DataTableCard(
              columns: const ['System', 'Period', 'From', 'To'],
              rows: dashaRows)),
    if (windows.isNotEmpty)
      InfoCard(
          title: 'Transit windows',
          icon: Icons.view_timeline_outlined,
          child: TimelineStrip(periods: windows, now: nowDecimalYear())),
    _kv('Final verdict', verdict, icon: Icons.verified_outlined),
    InfoCard(
      title: 'Spouse portrait',
      icon: Icons.face_retouching_natural,
      child: Column(children: [
        KeyValueTable(rows: [
          ..._rows(portrait),
          ('Deity', _t(_m(portrait['Deity'])['name'])),
          ('Shakti', _t(_m(portrait['Shakti'])['name'])),
        ]),
        for (final e in _m(portrait['Attributes']).entries)
          SectionAccordion(title: humanize(e.key), children: [
            BulletList(items: [for (final x in _l(e.value)) _t(x)])
          ]),
      ]),
    ),
    for (final e in _m(d['Primary_Systems']).entries)
      SectionAccordion(
          title: humanize(e.key),
          icon: Icons.account_tree_outlined,
          children: [AutoView(data: e.value)]),
  ];
}

// ---------------------------------------------------------------- KP

String _lv(Object? v) => _l(v).map(_t).join(', ');

/// KP/KP_System.
List<Widget> kpSystemVisuals(BuildContext context, Object? data) {
  final d = _m(data);
  final rp = _m(_m(d['Ruling_Planets'])['primary_rps']);
  final ay = _m(d['Ayanamsa']);
  final pd = _m(d['Planetary_Details']);
  const levels = ['I', 'II', 'III', 'IV'];
  return [
    StatGrid(tiles: [
      StatTile(
          label: 'KP ayanamsa',
          value: '${((ay['Degree'] as num?) ?? 0).toStringAsFixed(4)}°',
          caption: _t(ay['Name']),
          icon: Icons.tune),
      StatTile(
          label: 'Part of Fortune',
          value: '${((d['Fortuna'] as num?) ?? 0).toStringAsFixed(2)}°',
          icon: Icons.casino_outlined),
      StatTile(label: 'Day lord', value: _t(rp['Day']), icon: Icons.today),
    ]),
    InfoCard(
      title: 'Ruling planets',
      icon: Icons.gavel,
      child: DataTableCard(columns: const [
        'Point',
        'Sign lord',
        'Star lord',
        'Sub lord'
      ], rows: [
        [
          'Ascendant',
          _t(rp['Asc_Sign']),
          _t(rp['Asc_Star']),
          _t(rp['Asc_Sub'])
        ],
        ['Moon', _t(rp['Moon_Sign']), _t(rp['Moon_Star']), _t(rp['Moon_Sub'])],
      ]),
    ),
    InfoCard(
      title: 'Planet star and sub lords',
      icon: Icons.public,
      child: DataTableCard(columns: const [
        'Planet',
        'Nakshatra',
        'Star lord',
        'Sub lord',
        'Sub-sub'
      ], rows: [
        for (final e in pd.entries)
          [
            e.key,
            _t(_m(e.value)['nakshatra']),
            _t(_m(e.value)['star_lord']),
            _t(_m(e.value)['sub_lord']),
            _t(_m(e.value)['sub_sub_lord'])
          ],
      ]),
    ),
    InfoCard(
      title: 'House significators',
      icon: Icons.house_outlined,
      child: DataTableCard(columns: const [
        'House',
        'Level I',
        'Level II',
        'Level III',
        'Level IV'
      ], rows: [
        for (final e in _m(d['House_Significators']).entries)
          [e.key, for (final l in levels) _lv(_m(e.value)[l])],
      ]),
    ),
    InfoCard(
      title: 'Planet significators (houses)',
      icon: Icons.person_pin_circle_outlined,
      child: DataTableCard(columns: const [
        'Planet',
        'Level I',
        'Level II',
        'Level III',
        'Level IV'
      ], rows: [
        for (final e in _m(d['Planetary_Significators']).entries)
          [e.key, for (final l in levels) _lv(_m(e.value)[l])],
      ]),
    ),
    SectionAccordion(
        title: 'Planet aspects',
        icon: Icons.compare_arrows,
        children: [
          DataTableCard(columns: const [
            'Planet',
            'Aspect',
            'Target',
            'Orb'
          ], rows: [
            for (final x in _l(d['Planetary_Aspects']))
              [
                _t(_m(x)['Planet']),
                _t(_m(x)['Type']),
                _t(_m(x)['Target']),
                '${((_m(x)['Orb'] as num?) ?? 0).toStringAsFixed(2)}°'
              ],
          ]),
        ]),
    SectionAccordion(
        title: 'Aspects to house cusps',
        icon: Icons.compare_arrows,
        children: [
          DataTableCard(columns: const [
            'Planet',
            'Aspect',
            'House',
            'Orb'
          ], rows: [
            for (final x in _l(d['House_Aspects']))
              [
                _t(_m(x)['Planet']),
                _t(_m(x)['Type']),
                _t(_m(x)['House']),
                '${((_m(x)['Orb'] as num?) ?? 0).toStringAsFixed(2)}°'
              ],
          ]),
        ]),
  ];
}

/// KP/KP_Cusps_Detailed.
List<Widget> kpCuspsVisuals(BuildContext context, Object? data) {
  final rows = [for (final x in _l(data)) _m(x)];
  return [
    StatGrid(tiles: [
      if (rows.isNotEmpty)
        StatTile(
            label: 'Cusp 1 sub lord',
            value: _t(rows.first['sub_lord']),
            caption: _t(rows.first['nakshatra']),
            icon: Icons.north_east),
      if (rows.length > 6)
        StatTile(
            label: 'Cusp 7 sub lord',
            value: _t(rows[6]['sub_lord']),
            caption: _t(rows[6]['nakshatra']),
            icon: Icons.favorite_outline),
      if (rows.length > 9)
        StatTile(
            label: 'Cusp 10 sub lord',
            value: _t(rows[9]['sub_lord']),
            caption: _t(rows[9]['nakshatra']),
            icon: Icons.work_outline),
    ]),
    InfoCard(
      title: 'Cusp lords',
      icon: Icons.tune,
      child: DataTableCard(columns: const [
        'Cusp',
        'Sign lord',
        'Nakshatra',
        'Star lord',
        'Sub lord',
        'Sub-sub'
      ], rows: [
        for (final r in rows)
          [
            _t(r['cusp_number']),
            _t(r['sign_lord']),
            _t(r['nakshatra']),
            _t(r['star_lord']),
            _t(r['sub_lord']),
            _t(r['sub_sub_lord'])
          ],
      ]),
    ),
  ];
}

List<Widget> vastuAyadiReportVisuals(BuildContext context, Object? data) =>
    vastuVisuals(context, data);

List<Widget> vastuShadvargaReportVisuals(BuildContext context, Object? data) =>
    vastuVisuals(context, null, data);

/// File path → dedicated builder for the files above.
const Map<String, ReportBuilder> reportVisuals = {
  'Jaimini/Arudha_Padas': arudhaVisuals,
  'Jaimini/Jaimini_Arudha_Padas': arudhaVisuals,
  'Core_Horoscope/Natal_Horoscope_Analysis': natalAnalysisVisuals,
  'Panchanga_Muhurta/Muhurta_Report': muhurtaVisuals,
  'Panchanga_Muhurta/Panchanga_Predictions': panchangaPredictionVisuals,
  'Panchanga_Muhurta/Kunda_Lagna_Rectification': kundaVisuals,
  'Panchanga_Muhurta/Sankranti_Phala_Report': sankrantiVisuals,
  'Dynamic_Anchors/Svara_Shastra_Report': svaraVisuals,
  'Dynamic_Anchors/Biological_Rhythm_Report': bioRhythmVisuals,
  'Dynamic_Anchors/Individual_Transit_Report': individualTransitVisuals,
  'Dynamic_Anchors/Prashna_Horary_Report': prashnaVisuals,
  'Relationship/Master_Marriage_Analysis': marriageVisuals,
  'KP/KP_System': kpSystemVisuals,
  'KP/KP_Cusps_Detailed': kpCuspsVisuals,
  'Panchanga_Muhurta/Vastu_Ayadi_Report': vastuAyadiReportVisuals,
  'Classical_Texts/Vastu_Ayadi_Shadvarga_Report': vastuShadvargaReportVisuals,
};

/// Reports whose builder shows every value, so the raw data card is left
/// out.
const completeVisuals = {
  'Jaimini/Arudha_Padas',
  'Jaimini/Jaimini_Arudha_Padas',
  'Dynamic_Anchors/Prashna_Horary_Report',
  'Dynamic_Anchors/Individual_Transit_Report',
  'Dynamic_Anchors/Biological_Rhythm_Report',
  'Dynamic_Anchors/Svara_Shastra_Report',
  'Core_Horoscope/Natal_Horoscope_Analysis',
  'Relationship/Master_Marriage_Analysis',
  'KP/KP_System',
  'KP/KP_Cusps_Detailed',
  'Panchanga_Muhurta/Vastu_Ayadi_Report',
  'Classical_Texts/Vastu_Ayadi_Shadvarga_Report',
};
