import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:nirnay_flutter/ui/theme/app_theme.dart';
import 'package:nirnay_flutter/ui/widgets/ishtkaal_clock.dart';

/// Full-day almanac. Every block is a real panchang-core payload section.
class AlmanacScreen extends StatefulWidget {
  const AlmanacScreen({
    required this.payload,
    required this.dateLabel,
    super.key,
    this.initialSection = 'now',
    this.civilDate,
    this.onRefresh,
  });

  final Map<String, dynamic> payload;
  final String dateLabel;
  final String initialSection;
  final DateTime? civilDate;
  final Future<Map<String, dynamic>> Function()? onRefresh;

  @override
  State<AlmanacScreen> createState() => _AlmanacScreenState();
}

class _AlmanacScreenState extends State<AlmanacScreen> {
  late String _section;
  late Map<String, dynamic> _payload;
  Timer? _clock;
  bool _refreshing = false;
  late DateTime _shownNow;

  static const _sections = [
    ('now', 'Now', Icons.wb_twilight_rounded),
    ('yoga', 'Yogas', Icons.auto_awesome_rounded),
    ('direction', 'Directions', Icons.explore_rounded),
    ('dosha', 'Doshas', Icons.gpp_maybe_rounded),
    ('time', 'Time', Icons.schedule_rounded),
    ('shraddha', 'Shraddha', Icons.local_florist_rounded),
    ('guidance', 'Guidance', Icons.menu_book_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
    _payload = widget.payload;
    _shownNow = DateTime.now();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _shownNow = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final reload = widget.onRefresh;
    if (reload == null || _refreshing) return;
    setState(() => _refreshing = true);
    try {
      final next = await reload();
      if (mounted) setState(() => _payload = next);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  DateTime? get _liveSunrise {
    final raw = _map(_payload['sunrise_panchang'])['sunrise_time']?.toString();
    final day = widget.civilDate;
    if (raw == null || raw.isEmpty || day == null) return null;
    final parsed = DateFormat('hh:mm:ss a').tryParse(raw) ??
        DateFormat('h:mm:ss a').tryParse(raw) ??
        DateFormat('hh:mm a').tryParse(raw);
    if (parsed == null) return null;
    return DateTime(day.year, day.month, day.day, parsed.hour, parsed.minute,
        parsed.second);
  }

  DateTime? get _liveSunset {
    final raw = _map(_payload['sunrise_panchang'])['sunset_time']?.toString() ??
        _map(_payload['Panchanga'])['Sunset']?['iso']?.toString() ??
        _payload['Sunset']?.toString();
    final day = widget.civilDate;
    if (raw == null || raw.isEmpty) return null;
    final iso = DateTime.tryParse(raw);
    if (iso != null) return iso;
    if (day == null) return null;
    final parsed = DateFormat('hh:mm:ss a').tryParse(raw) ??
        DateFormat('h:mm:ss a').tryParse(raw) ??
        DateFormat('HH:mm:ss').tryParse(raw);
    if (parsed == null) return null;
    return DateTime(day.year, day.month, day.day, parsed.hour, parsed.minute,
        parsed.second);
  }

  DateTime? get _liveNextSunrise {
    final raw = _map(_payload['sunrise_panchang'])['next_sunrise_time']
            ?.toString() ??
        (_payload['next_sunrise_iso'] ?? _payload['Next_Sunrise'])?.toString();
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Almanac'),
        actions: [
          if (_refreshing)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              tooltip: 'Refresh',
              onPressed: widget.onRefresh == null ? null : _refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.dateLabel,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                ),
                Text(
                  DateFormat('hh:mm:ss a').format(_shownNow),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppTheme.primaryColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: [
                for (final section in _sections)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      showCheckmark: false,
                      label: Text(section.$2),
                      avatar: Icon(section.$3, size: 18),
                      selected: _section == section.$1,
                      onSelected: (_) => setState(() => _section = section.$1),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: _body(context),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context) => switch (_section) {
        'yoga' => _yoga(context),
        'direction' => _direction(context),
        'dosha' => _dosha(context),
        'time' => _time(context),
        'shraddha' => _shraddha(context),
        'guidance' => _guidance(context),
        _ => _now(context),
      };

  List<Widget> _now(BuildContext context) {
    final sunrise = _map(_payload['sunrise_panchang']);
    final now = _map(_payload['current_panchang']);
    final phase = _map(_payload['Current_Moon_Phase_At_Input_Now']);
    final sunrisePhase = _map(_payload['Moon_Phase_At_Sunrise']);
    final showPhase = phase['illumination_percent'] is num;
    final measures = _map(_payload['Day_Night_Measures']);
    return [
      if (showPhase) ...[
        _hero(
          context,
          eyebrow: phase['name']?.toString() ?? 'Moon phase',
          title: _percent(phase['illumination_percent']),
          subtitle: phase['visibility']?.toString() ?? '',
        ),
        const SizedBox(height: 12),
      ],
      _pair(
        context,
        'At sunrise',
        [
          _line('Tithi', _until(sunrise['tithi_name'], sunrise['tithi_end'])),
          _line('Tithi left', sunrise['fraction_left']),
          _line(
              'Nakshatra',
              _until(
                  _withPada(sunrise['nakshatra_name'],
                      sunrise['nakshatra_pada'], sunrise['nakshatra_lord']),
                  sunrise['nakshatra_end'])),
          _line('Yoga', _until(sunrise['yoga_name'], sunrise['yoga_end'])),
          _line(
              'Karana', _until(sunrise['karana_name'], sunrise['karana_end'])),
          _line('Moon', _phaseLine(sunrisePhase)),
        ],
        _payload['almanac_moment_label']?.toString() ?? 'At this moment',
        [
          _line('Tithi', _until(now['tithi_name'], now['tithi_end'])),
          _line('Tithi left', now['fraction_left']),
          _line(
              'Nakshatra',
              _until(
                  _withPada(now['nakshatra_name'], now['nakshatra_pada'],
                      now['nakshatra_lord']),
                  now['nakshatra_end'])),
          _line('Yoga', _until(now['yoga_name'], now['yoga_end'])),
          _line('Karana', _until(now['karana_name'], now['karana_end'])),
          _line('Lagna', _until(now['lagna'], now['lagna_degree'])),
          _line('Sun sign', now['sun_sign']),
          _line('Moon sign', now['moon_sign']),
          _line('Moon', _phaseLine(phase)),
          _line('Vishti', now['is_vishti'] == true ? 'Yes' : 'No'),
        ],
      ),
      const SizedBox(height: 12),
      _plainCard(context, 'Open at this minute', _activeLines()),
      if (_payload['Ishtkaal_Parts'] is Map ||
          _payload['Ishtkaal_30_Parts'] is Map) ...[
        const SizedBox(height: 12),
        IshtkaalClock(
          liveFrom: _liveSunrise,
          sunset: _liveSunset,
          nextSunrise: _liveNextSunrise,
          parts: Map<String, dynamic>.from(
            (_payload['Ishtkaal_30_Parts'] ?? _payload['Ishtkaal_Parts'])
                as Map,
          ),
          parts60: _payload['Ishtkaal_60_Parts'] is Map
              ? Map<String, dynamic>.from(_payload['Ishtkaal_60_Parts'] as Map)
              : null,
        ),
      ],
      const SizedBox(height: 12),
      _card(
        context,
        'Day measures',
        [
          _line('Ayanamsa', _payload['Ayanamsa']),
          _line('Ayanamsa value', _payload['Ayanamsa_Degree']),
          _line('Dinamana', _map(measures['dinamana'])['display']),
          _line('Ratrimana', _map(measures['ratrimana'])['display']),
          _line('Tithi left', _payload['tithi_fraction_left']),
          _line('Sun longitude', _payload['sun_sunrise_lon']),
          _line('Moon longitude', _payload['moon_sunrise_lon']),
        ],
      ),
      const SizedBox(height: 12),
      _plainCard(context, 'Day length', _dayLengthLines()),
      if (_punyaLines().isNotEmpty) ...[
        const SizedBox(height: 12),
        _plainCard(context, 'Sankranti punya kaal', _punyaLines()),
      ],
    ];
  }

  List<Widget> _yoga(BuildContext context) => [
        _plainCard(context, 'Special yogas',
            _specialYogaLines(_payload['Special_Yogas'])),
        const SizedBox(height: 12),
        _plainCard(context, 'Anandadi',
            _namedWindowLines('Anandadi', _payload['Anandadi_Yoga'], 'name')),
        const SizedBox(height: 12),
        _plainCard(
            context,
            'Amritadi',
            _namedWindowLines(
                'Amritadi', _payload['Amritadi_Yoga'], 'classification')),
        const SizedBox(height: 12),
        _plainCard(context, 'Panchak', _panchakLines()),
        const SizedBox(height: 12),
        _plainCard(context, 'Maitreya',
            _presenceLines('Maitreya Yoga', _payload['Maitreya_Yoga'])),
        const SizedBox(height: 12),
        _plainCard(context, 'Gajachchhaya', _gajachchhayaLines()),
      ];

  List<Widget> _direction(BuildContext context) {
    final disha = _map(_payload['Disha_Shool']);
    final nakshool = _map(_payload['Nakshatra_Shool']);
    final nakCurrent = _map(nakshool['current']);
    final yatraNow =
        _map(_map(_payload['Yatra_Screening'])['current_at_input_now']);
    final rahu = _map(_payload['Rahu_Vaasa']);
    final chandra = _map(_payload['Chandra_Vaasa']);
    final pada = _map(_map(chandra['nakshatra_pada_vaasa'])['current']);
    final shiva = _map(_payload['Shiva_Vaasa']);
    final shivaNow = _map(shiva['method_1']);
    final agni = _map(_payload['Agni_Vaasa']);
    final yogini = _map(_payload['Yogini_Vaasa']);
    final open = _stringList(yatraNow['recommended_directions']);
    final blocked = _stringList(yatraNow['blocked_directions']);
    final shivaState = _clean(shivaNow['state']);
    final shivaEffect = _clean(shivaNow['effect']);
    final agniState = _clean(agni['state']);
    final agniEffect = _clean(agni['effect']);
    return [
      _chipBoard(context, 'Directions', [
        if (_clean(disha['direction_to_avoid']) != null)
          _ChipFact('Avoid ${_clean(disha['direction_to_avoid'])}',
              warning: true),
        if (nakCurrent.isNotEmpty && _clean(nakCurrent['direction']) != null)
          _ChipFact(
            '${_clean(nakCurrent['nakshatra']) ?? 'Nakshatra'} avoids ${_clean(nakCurrent['direction'])}',
          ),
        if (_clean(rahu['direction']) != null)
          _ChipFact('Rahu in ${_clean(rahu['direction'])}'),
        if (_clean(chandra['direction']) != null)
          _ChipFact(
            'Face ${_clean(chandra['direction'])}${_clean(chandra['moon_sign']) == null ? '' : ' · Moon in ${_clean(chandra['moon_sign'])}'}',
          ),
        if (_clean(pada['abode']) != null)
          _ChipFact(
            'Pada vaasa ${_clean(pada['abode'])}${_clean(pada['end']) == null ? '' : ' until ${_clean(pada['end'])}'}',
          ),
        if (shivaState != null)
          _ChipFact(
              'Shiva: $shivaState${shivaEffect == null ? '' : ' · $shivaEffect'}'),
        if (agniState != null)
          _ChipFact(
              'Agni: $agniState${agniEffect == null ? '' : ' · $agniEffect'}'),
        if (_clean(yogini['direction']) != null)
          _ChipFact('Yogini now: ${_clean(yogini['direction'])}'),
        if (_clean(_map(yogini['at_sunrise'])['direction']) != null)
          _ChipFact(
              'Yogini at sunrise: ${_clean(_map(yogini['at_sunrise'])['direction'])}'),
      ]),
      const SizedBox(height: 12),
      _plainCard(context, 'Travel at this minute', [
        'Inputs: ${_travelInputs(yatraNow)}',
        if (open.isNotEmpty) 'Open: ${open.join(', ')}.',
        if (blocked.isNotEmpty) 'Blocked: ${blocked.join(', ')}.',
        ..._gridLines(yatraNow),
      ]),
      const SizedBox(height: 12),
      _plainCard(context, 'Travel at sunrise',
          _travelBlock(_map(_map(_payload['Yatra_Screening'])['at_sunrise']))),
      const SizedBox(height: 12),
      _plainCard(context, 'Chandra pada vaasa', _padaLines(chandra)),
      const SizedBox(height: 12),
      _plainCard(context, 'Shiva and Agni', [
        ..._vaasaMoment('Shiva now', shivaNow),
        ..._vaasaMoment('Shiva at sunrise', _map(shiva['at_sunrise'])),
        ..._vaasaMoment('Agni now', agni),
        ..._vaasaMoment('Agni at sunrise', _map(agni['at_sunrise'])),
      ]),
    ];
  }

  List<Widget> _dosha(BuildContext context) {
    final evaluation = _map(_payload['Muhurta_Evaluation']);
    final report = _map(evaluation['rejection_report']);
    final verdict = evaluation['verdict'] ??
        evaluation['status'] ??
        evaluation['decision'] ??
        report['overall_verdict'];
    final detail = _verdictDetail(report);
    return [
      if (verdict != null)
        _statusBanner(
          context,
          title: verdict.toString(),
          detail: detail,
          ok: _isClear(verdict.toString()),
        ),
      const SizedBox(height: 12),
      _plainCard(context, 'Doshas', _doshaLines()),
    ];
  }

  List<String> _doshaLines() {
    final panchaka = _map(_payload['Panchaka_Rahita']);
    final vara = _map(_payload['Vara_Tithi_Doshas']);
    final active = _map(vara['active']);
    final dagdhaTithi = _map(_payload['Dagdha_Tithi']);
    final dagdhaYoga = _map(_payload['Dagdha_Yoga']);
    final rikta = _map(_payload['Rikta_Tithi']);
    final abhijit = _map(_payload['Abhijit_Cancellation']);
    final kunda = _map(_payload['Kunda_Lagna']);
    final nitya = _map(_payload['Nitya_Yoga_Observations']);
    final activeNames = active.keys.map(_title).join(', ');
    return [
      if (panchaka.isNotEmpty) _panchakaLine('Now', panchaka),
      if (_map(panchaka['at_sunrise']).isNotEmpty)
        _panchakaLine('At sunrise', _map(panchaka['at_sunrise'])),
      if (active.isEmpty)
        'None of the six vara-tithi doshas are active.'
      else
        'Vara-tithi dosha: $activeNames.',
      if (dagdhaTithi['has_dosha'] == true)
        'Dagdha tithi is active.'
      else
        'Dagdha tithi is not active.',
      if (dagdhaYoga['has_dosha'] == true)
        'Dagdha yoga is active.'
      else
        'Dagdha yoga is not active.',
      if (rikta['has_dosha'] == true)
        'Rikta tithi is active.'
      else
        'This tithi is not rikta.',
      abhijit['description']?.toString() ?? 'Abhijit is not running.',
      nitya['description']?.toString() ?? '',
      if (kunda.isNotEmpty)
        'Kunda lagna is ${kunda['nakshatra']} pada ${kunda['pada']}, lord ${kunda['lord']}.',
      ..._windowFact(
          'Varjyam',
          _map(_map(_payload['Muhurta_Evaluation'])['evaluation_results'])[
              'varjyam']),
      ..._windowFact(
          'Amrita Kaal',
          _map(_map(_payload['Muhurta_Evaluation'])['evaluation_results'])[
              'amrita_kaal']),
    ].where((line) => line.isNotEmpty).toList();
  }

  String _panchakaLine(String when, Map<String, dynamic> node) {
    final name = _clean(node['panchaka_name']);
    if (name == null) return '';
    final titled =
        name.toLowerCase().contains('panchaka') ? name : '$name Panchaka';
    final good = node['is_auspicious'] == true || node['has_dosha'] == false;
    return '$when: $titled. ${good ? 'Auspicious.' : 'Inauspicious.'}';
  }

  String _verdictDetail(Map<String, dynamic> report) {
    final rows = report['detailed_rejections'];
    if (rows is! List || rows.isEmpty) {
      return report['recommendation']?.toString() ??
          'No dosha is active at this minute.';
    }
    final names = <String>[
      for (final raw in rows.whereType<Map<dynamic, dynamic>>())
        if (_clean(raw['description']) != null) _clean(raw['description'])!,
    ];
    if (names.isEmpty) {
      return report['recommendation']?.toString() ??
          'A dosha is active at this minute.';
    }
    return '${names.join('. ')}. The other lines on this card are clear.';
  }

  List<Widget> _time(BuildContext context) {
    final gowri = _map(_payload['Gowri_Panchangam']);
    final kala = _map(_payload['Kala_Vela']);
    final panchak = _list(_payload['panchak_table'] ??
        _payload['Panchak_Table'] ??
        _payload['Panchaka_Rahita_Full_Day']);
    return [
      if (panchak.isNotEmpty) ...[
        _timeline(context, 'Panchaka Rahita', panchak, 'name'),
        const SizedBox(height: 12),
      ],
      _timeline(context, 'Gowri day', _list(gowri['day']), 'label'),
      const SizedBox(height: 12),
      _timeline(context, 'Gowri night', _list(gowri['night']), 'label'),
      const SizedBox(height: 12),
      _kala(context, _map(kala['named_kala_velas'])),
      const SizedBox(height: 12),
      _plainCard(context, 'Sandhya', [
        for (final key in [
          'pratah_sandhya',
          'madhyahna_sandhya',
          'sayahna_sandhya'
        ])
          if (_map(_map(_payload['Sandhya'])[key]).isNotEmpty)
            '${_map(_map(_payload['Sandhya'])[key])['name'] ?? _title(key)}: ${_map(_map(_payload['Sandhya'])[key])['start']} to ${_map(_map(_payload['Sandhya'])[key])['end']}',
      ]),
      const SizedBox(height: 12),
      _brahmaMuhurtaCard(context),
      const SizedBox(height: 12),
      _timeline(
          context, 'Praharas', _list(_payload['Prahara_Full_Day']), 'name'),
      const SizedBox(height: 12),
      _timeline(
        context,
        'Fivefold day and night',
        _list(_payload['DayNight_Tenfold_Kala_Division']),
        'name',
      ),
    ];
  }

  List<Widget> _shraddha(BuildContext context) {
    final branch = _map(_payload['Shannavati_Shraddha']);
    final memberships = _list(branch['memberships'] ?? branch['items']);
    final kala = _map(branch['shraddha_kala'] ?? _payload['Shraddha_Kala']);
    return [
      _hero(
        context,
        eyebrow: 'Ṣaṇṇavati',
        title: memberships.isEmpty
            ? 'No shraddha membership today'
            : '${memberships.length} membership${memberships.length == 1 ? '' : 's'}',
        subtitle:
            'Ninety-six is the traditional count. A day can hold more than one, and adhika months can repeat a name.',
      ),
      const SizedBox(height: 12),
      _plainCard(context, 'Shraddha kala', [
        for (final entry in kala.entries)
          if (entry.value is Map)
            '${_map(entry.value)['name'] ?? _shraddhaKalaLabels[entry.key] ?? _humanizeKey(entry.key)}: ${_map(entry.value)['start']} to ${_map(entry.value)['end']}',
      ]),
      const SizedBox(height: 12),
      if (memberships.isEmpty)
        _empty(context, 'This civil date has no Ṣaṇṇavati membership.')
      else
        _plainCard(context, 'Memberships', [
          for (final item in memberships) _membershipLine(item),
        ]),
    ];
  }

  // Human-readable labels for the shraddha-kala sub-windows returned by the backend.
  static const _shraddhaKalaLabels = <String, String>{
    'kutapa': 'Kutapa (muhurta 8)',
    'rauhina': 'Rauhina (muhurta 9)',
    'aparahna': 'Aparāhna (muhurtas 10–12)',
    'kutapa_to_aparahna_end': 'Shraddha span (muhurtas 8–12)',
  };

  String _membershipLine(Map<String, dynamic> item) {
    final name = (item['name'] ?? item['label'] ?? 'Shraddha').toString();
    final rawCategory = item['category']?.toString() ?? '';
    final category = rawCategory.isNotEmpty
        ? rawCategory[0].toUpperCase() + rawCategory.substring(1).toLowerCase()
        : null;
    final anchor = item['anchor_ashtaka_date']?.toString();
    final bits = [
      name,
      if (category != null &&
          category.isNotEmpty &&
          !name.toLowerCase().contains(category.toLowerCase()))
        category,
      if (anchor != null && anchor.isNotEmpty) 'anchored to Ashtaka on $anchor',
    ];
    final kala = item['shraddha_kala'];
    final clocks = <String>[];
    if (kala is Map) {
      for (final entry in kala.entries) {
        if (entry.value is! Map) continue;
        final span = Map<String, dynamic>.from(entry.value as Map);
        final start = _clean(span['start']);
        final end = _clean(span['end']);
        if (start == null || end == null) continue;
        final label = _shraddhaKalaLabels[entry.key.toString()] ??
            _humanizeKey(entry.key.toString());
        clocks.add('$label: $start–$end');
      }
    }
    return [bits.join(' · '), ...clocks].join('\n');
  }

  /// Fallback: converts snake_case keys to Title Case for any future additions.
  static String _humanizeKey(String key) => key
      .split('_')
      .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');

  List<String> _dayLengthLines() {
    final types = _map(_payload['Day_Types']);
    if (types.isEmpty) {
      return const ['Day length is not available for this date.'];
    }
    return [
      'Civil day: ${types['civil_day_length']}. ${types['civil_day_note']}',
      'Mean solar day: ${types['mean_solar_day_length']}. ${types['mean_solar_day_note']}',
      'Apparent solar day: ${types['apparent_solar_day_length']}. ${types['apparent_solar_day_note']}',
    ];
  }

  List<String> _punyaLines() {
    final punya = _payload['Punya_Kaal'];
    if (punya is! Map) return const [];
    final line = _clean(punya['line']);
    return line == null ? const [] : [line];
  }

  String? _until(Object? name, Object? end) {
    final label = _clean(name);
    if (label == null) return null;
    final until = _clean(end);
    return until == null ? label : '$label · until $until';
  }

  String? _phaseLine(Map<String, dynamic> phase) {
    final name = _clean(phase['name']);
    if (name == null) return null;
    final percent = phase['illumination_percent'];
    if (percent is! num) return name;
    return '$name · ${percent.toStringAsFixed(1)}%';
  }

  List<String> _activeLines() {
    final rows = _list(_payload['active_now']);
    return [
      for (final row in rows)
        if (_clean(row['label']) != null)
          '${row['label']}: ${row['value']}${_clean(row['until']) == null ? '' : ' · until ${row['until']}'}',
    ];
  }

  String _travelInputs(Map<String, dynamic> yatra) {
    final inputs = _map(yatra['current_inputs']);
    if (inputs.isEmpty) return '';
    return 'tithi ${inputs['tithi_number']}, ${inputs['weekday']}, ${inputs['nakshatra']}, lagna ${inputs['lagna']}';
  }

  List<String> _gridLines(Map<String, dynamic> yatra) {
    final grid = yatra['direction_grid'];
    if (grid is! List) return const [];
    return [
      for (final raw in grid.whereType<Map<dynamic, dynamic>>())
        '${raw['direction']}: ${raw['is_allowed'] == true ? 'open' : 'blocked'}${_blockedBy(raw['blocked_by'])}',
    ];
  }

  static const _blockedByLabels = <String, String>{
    'disha_shool': 'Disha Shool',
    'rahu_kaal': 'Rahu Kaal',
    'nakshatra_shoola': 'Nakshatra Shoola',
    'shoola': 'Shoola',
    'yogini': 'Yogini',
    'chandra_shuddhi': 'Chandra Shuddhi',
  };

  String _blockedBy(Object? raw) {
    if (raw is! Map) return '';
    final hits = <String>[
      for (final entry in raw.entries)
        if (entry.value == true)
          _blockedByLabels[entry.key.toString()] ??
              _title(entry.key.toString()),
    ];
    return hits.isEmpty ? '' : ' by ${hits.join(', ')}';
  }

  List<String> _travelBlock(Map<String, dynamic> yatra) {
    if (yatra.isEmpty) return const [];
    final open = _stringList(yatra['recommended_directions']);
    final blocked = _stringList(yatra['blocked_directions']);
    return [
      'Inputs: ${_travelInputs(yatra)}',
      if (open.isNotEmpty) 'Open: ${open.join(', ')}.',
      if (blocked.isNotEmpty) 'Blocked: ${blocked.join(', ')}.',
      ..._gridLines(yatra),
    ];
  }

  List<String> _padaLines(Map<String, dynamic> chandra) {
    final pada = _map(chandra['nakshatra_pada_vaasa']);
    final windows = pada['windows'];
    if (windows is! List || windows.isEmpty) return const [];
    final current = _map(pada['current']);
    return [
      if (current.isNotEmpty)
        'Now: ${current['nakshatra']} pada ${current['pada']} · ${current['abode']} · ${current['quality']} · ${current['start']} to ${current['end']}',
      for (final raw in windows.whereType<Map<dynamic, dynamic>>())
        '${raw['nakshatra']} pada ${raw['pada']}: ${raw['abode']} (${raw['quality']}) ${raw['start']} to ${raw['end']}',
    ];
  }

  List<String> _vaasaMoment(String title, Map<String, dynamic> node) {
    final state = _clean(node['state']);
    if (state == null) return const [];
    final effect = _clean(node['effect']);
    final until = _clean(node['valid_until']);
    return [
      '$title: $state${effect == null ? '' : ' · $effect'}${until == null ? '' : ' · until $until'}',
    ];
  }

  List<String> _windowFact(String title, Object? raw) {
    final node = _map(raw);
    if (node.isEmpty) return const [];
    final window = _map(node['window']);
    final start = _clean(window['start_iso']) ?? _clean(window['start']);
    final end = _clean(window['end_iso']) ?? _clean(window['end']);
    final active = node['is_active'] == true ? 'running' : 'not running';
    if (start == null && end == null) return ['$title is $active.'];
    return ['$title $start to $end · $active.'];
  }

  String? _clean(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    if (text.isEmpty || text == 'null') return null;
    return text;
  }

  bool _junk(String line) {
    final text = line.toLowerCase();
    return text.trim().isEmpty ||
        text.contains('null') ||
        text.contains('not available') ||
        text.contains('unavailable');
  }

  Widget _chipBoard(BuildContext context, String title, List<_ChipFact> facts) {
    if (facts.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final fact in facts)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: fact.warning
                        ? const Color(0xFFC96A1B).withValues(alpha: 0.12)
                        : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: fact.warning
                          ? const Color(0xFFC96A1B)
                          : scheme.outlineVariant,
                    ),
                  ),
                  child: Text(fact.label),
                ),
            ],
          ),
        ],
      ),
    );
  }

  List<String> _stringList(Object? raw) {
    if (raw is! List) return const [];
    return raw.map((item) => item.toString()).toList();
  }

  Widget _plainCard(BuildContext context, String title, List<String> lines) {
    final scheme = Theme.of(context).colorScheme;
    final visible = lines.where((line) => !_junk(line)).toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final line in visible)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(line),
            ),
        ],
      ),
    );
  }

  List<Widget> _guidance(BuildContext context) => [
        _plainCard(context, 'Mahadiksha', _mahadikshaLines()),
        const SizedBox(height: 12),
        _plainCard(context, 'Tithi observance', _tithiObservanceLines()),
        const SizedBox(height: 12),
        _plainCard(context, 'Vrata parana', _paranaLines()),
        const SizedBox(height: 12),
        _plainCard(context, 'Ekadashi', _ekadashiLines()),
        const SizedBox(height: 12),
        _plainCard(context, 'Calendar periods', _periodLines()),
      ];

  List<String> _specialYogaLines(Object? raw) {
    if (raw is! Map) return const ['Special yogas are not available.'];
    final present = <String>[];
    raw.forEach((key, value) {
      if (key == 'summary' || value is! Map) return;
      final node = Map<String, dynamic>.from(value);
      final name = node['name']?.toString() ?? _title(key.toString());
      if (node['is_present'] == true) {
        final windows = _list(node['windows']);
        if (windows.isEmpty) {
          present.add('$name is present.');
        } else {
          for (final window in windows) {
            present.add('$name, ${_when(window)}.');
          }
        }
      }
    });
    return present.isEmpty
        ? const ['No special yoga is running today.']
        : present;
  }

  List<String> _namedWindowLines(String title, Object? raw, String nameKey) {
    final data = _map(raw);
    final current = _map(data['current']);
    if (current.isEmpty) return ['$title is not available for this day.'];
    final name =
        current[nameKey] ?? current['name'] ?? current['classification'];
    final effect = current['effect'];
    final nakshatra = current['nakshatra'];
    final effectText = effect == null ? '' : ', $effect';
    final nakshatraText = nakshatra == null ? '' : ', during $nakshatra';
    final windows = _list(data['windows']);
    return [
      '$title now: $name$effectText$nakshatraText, ${_when(current)}.',
      for (final window in windows)
        if ('${window['start']}' != '${current['start']}')
          '$title also: ${window[nameKey] ?? window['name'] ?? window['classification']}, ${_when(window)}.',
    ];
  }

  List<String> _panchakLines() {
    final panchak = _map(_payload['Panchak']);
    if (panchak.isEmpty) return const ['Panchak is not available.'];
    if (panchak['is_present'] != true) {
      return const [
        'Panchak is not running. The Moon is outside Dhanishta pada 3 through Revati.'
      ];
    }
    return [
      for (final window in _list(panchak['windows']))
        '${window['weekday_type'] ?? 'Panchak'}, ${_when(window)}.',
    ];
  }

  List<String> _presenceLines(String title, Object? raw) {
    final data = _map(raw);
    if (data.isEmpty) return ['$title is not available.'];
    if (data['is_present'] != true) return ['$title is not present today.'];
    final windows = _list(data['windows']);
    if (windows.isEmpty) return ['$title is present.'];
    return [
      for (final window in windows)
        '$title: ${window['nakshatra'] ?? window['combination'] ?? title}, lagna ${window['lagna'] ?? ''}, ${_when(window)}.'
            .replaceAll('lagna , ', ''),
    ];
  }

  List<String> _gajachchhayaLines() {
    final data = _map(_payload['Gajachchhaya_Yoga']);
    final variants = _map(data['variants']);
    if (data['is_present'] != true) {
      return const ['Gajachchhaya Yoga is not present today.'];
    }
    final lines = <String>[];
    variants.forEach((key, value) {
      if (value is! Map || value['is_present'] != true) return;
      final name = _clean(value['description']) ?? _title(key);
      final windows = _list(value['windows']);
      if (windows.isEmpty) {
        lines.add('$name is present.');
      } else {
        for (final window in windows) {
          final sun = _clean(window['sun_nakshatra']);
          final moon = _clean(window['moon_nakshatra']);
          final limbs = [
            if (sun != null) 'Sun $sun',
            if (moon != null) 'Moon $moon',
          ].join(', ');
          lines.add(
            limbs.isEmpty
                ? '$name, ${_when(window)}.'
                : '$name ($limbs), ${_when(window)}.',
          );
        }
      }
    });
    return lines.isEmpty
        ? const ['Gajachchhaya Yoga is not present today.']
        : lines;
  }

  List<String> _mahadikshaLines() {
    final guidance = _map(_payload['Mahadiksha_Guidance']);
    if (guidance.isEmpty) {
      return const [];
    }
    final blocking = _stringList(guidance['blocking_condition_names']);
    if (guidance['eligible'] == true) {
      return const ['Mahadiksha is allowed. None of the blockers are active.'];
    }
    return ['Mahadiksha is blocked: ${blocking.join(', ')}.'];
  }

  List<String> _tithiObservanceLines() {
    final analysis = _map(_payload['Tithi_Observance_Analysis']);
    if (analysis.isEmpty) return const [];
    final status = analysis['status']?.toString() ?? '';
    final lines = <String>['This tithi is $status.'];
    if (analysis['is_tithi_vriddhi'] == true) {
      lines.add(
          'Vriddhi: the same tithi is present at both this sunrise and the next.');
    }
    if (analysis['is_tithi_kshaya'] == true) {
      lines.add('Kshaya: this tithi is at neither sunrise.');
    }
    return lines;
  }

  List<String> _paranaLines() {
    final parana = _payload['Vrata_Parana'];
    if (parana is! Map) {
      return const [
        'No Sankashti, Pradosh, Shivaratri, or Skanda parana applies to this tithi.'
      ];
    }
    final after = parana['parana_after'] ?? parana['parana_after_jd'];
    return [
      '${parana['family_name']}: ${parana['parana_basis_label']}${after == null ? '' : ', after $after'}.',
    ];
  }

  List<String> _ekadashiLines() {
    final observance = _map(_payload['Ekadashi_Observance']);
    if (observance.isEmpty) return const [];
    final smarta = _map(observance['ekadashi_smarta']);
    final vaishnava = _map(observance['ekadashi_vaishnava']);
    final parana = _map(observance['parana']);
    final start = parana['preferred_parana_start'] ?? parana['parana_start'];
    final end = parana['preferred_parana_end'] ?? parana['parana_end'];
    return [
      'Smarta fast: ${smarta['fasting_day_label'] ?? smarta['fasting_day'] ?? 'not applicable'}.',
      'Vaishnava fast: ${vaishnava['fasting_day_label'] ?? vaishnava['fasting_day'] ?? 'not applicable'}.',
      if (start != null) 'Parana: $start to ${end ?? ''}.',
    ];
  }

  List<String> _periodLines() {
    final periods = _map(_payload['calendar_period_windows']);
    if (periods.isEmpty || periods.containsKey('only_via_spans_screen')) {
      return const [];
    }
    final lines = <String>[];
    periods.forEach((key, value) {
      if (key == 'samvatsara_windows') return;
      for (final window in _list(value)) {
        final name = _clean(window['name']) ??
            _clean(window['value']) ??
            _clean(window['era_year']);
        final start = _clean(window['start_iso']) ?? _clean(window['start']);
        final end = _clean(window['end_iso']) ?? _clean(window['end']);
        if (name == null) continue;
        lines.add('$name: ${start ?? '—'} to ${end ?? '—'}.');
      }
    });
    return lines;
  }

  String _when(Map<String, dynamic> window) {
    final start = window['start'] ?? window['start_iso'] ?? '';
    final end = window['end'] ?? window['end_iso'] ?? '';
    if (start.toString().isEmpty && end.toString().isEmpty) {
      return 'time unavailable';
    }
    return '$start to $end';
  }

  Widget _hero(
    BuildContext context, {
    required String eyebrow,
    required String title,
    required String subtitle,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(24),
        border:
            Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppTheme.primaryColor,
                  letterSpacing: 0.4,
                ),
          ),
          const SizedBox(height: 6),
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statusBanner(
    BuildContext context, {
    required String title,
    required String detail,
    required bool ok,
  }) {
    final color = ok ? const Color(0xFF2E7D32) : const Color(0xFFB45309);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ok ? Icons.check_circle_rounded : Icons.info_rounded,
              color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(detail, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pair(
    BuildContext context,
    String leftTitle,
    List<Widget> left,
    String rightTitle,
    List<Widget> right,
  ) =>
      LayoutBuilder(
        builder: (context, constraints) {
          final stacked = constraints.maxWidth < 560;
          final cards = [
            Expanded(child: _card(context, leftTitle, left)),
            Expanded(child: _card(context, rightTitle, right)),
          ];
          final leftCard = _card(context, leftTitle, left);
          final rightCard = _card(context, rightTitle, right);
          if (stacked) {
            return Column(
              children: [
                if (leftCard is! SizedBox) leftCard,
                if (leftCard is! SizedBox && rightCard is! SizedBox)
                  const SizedBox(height: 12),
                if (rightCard is! SizedBox) rightCard,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              cards[0],
              const SizedBox(width: 12),
              cards[1],
            ],
          );
        },
      );

  Widget _card(BuildContext context, String title, List<Widget> lines) {
    final scheme = Theme.of(context).colorScheme;
    final visible = lines.where((line) => line is! SizedBox).toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...lines,
        ],
      ),
    );
  }

  Widget _line(String label, Object? value) {
    final text = _text(value);
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(label,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  String _formatTimelineValue(dynamic val) {
    if (val == null) return '';
    if (val is DateTime) {
      final h = val.hour % 12 == 0 ? 12 : val.hour % 12;
      final m = val.minute.toString().padLeft(2, '0');
      final s = val.second.toString().padLeft(2, '0');
      final ap = val.hour >= 12 ? 'PM' : 'AM';
      return '${h.toString().padLeft(2, '0')}:$m:$s $ap';
    }
    final s = val.toString();
    if (s.contains('-') && (s.contains(':') || s.contains('T'))) {
      final parsed = DateTime.tryParse(s);
      if (parsed != null) {
        final h = parsed.hour % 12 == 0 ? 12 : parsed.hour % 12;
        final m = parsed.minute.toString().padLeft(2, '0');
        final sec = parsed.second.toString().padLeft(2, '0');
        final ap = parsed.hour >= 12 ? 'PM' : 'AM';
        return '${h.toString().padLeft(2, '0')}:$m:$sec $ap';
      }
    }
    return s;
  }

  Widget _timeline(
    BuildContext context,
    String title,
    List<Map<String, dynamic>> rows,
    String nameKey,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          if (rows.isEmpty)
            Text('Not available for this day.',
                style: Theme.of(context).textTheme.bodySmall)
          else
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      row['is_auspicious'] == false
                          ? Icons.remove_circle_outline
                          : Icons.circle,
                      size: 14,
                      color: row['is_auspicious'] == false
                          ? scheme.error
                          : AppTheme.secondaryColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _title((row[nameKey] ??
                                row['name'] ??
                                row['label'] ??
                                row['sign_name'] ??
                                '')
                            .toString()),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      '${_formatTimelineValue(row['start_time'] ?? row['start'] ?? row['start_iso'])} – ${_formatTimelineValue(row['end_time'] ?? row['end'] ?? row['end_iso'])}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _brahmaMuhurtaCard(BuildContext context) {
    final brahma = _map(_payload['Brahma_Muhurta'] ??
        _payload['brahma_muhurta'] ??
        _map(_payload['classical_karmakala_details'])['brahma_muhurta']);
    if (brahma.isEmpty) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final dynStart =
        _clean(brahma['brahma_muhurta_start'] ?? brahma['start']) ?? '--:--';
    final dynEnd =
        _clean(brahma['brahma_muhurta_end'] ?? brahma['end']) ?? '--:--';
    final dynDuration = (brahma['duration_minutes'] as num?)?.round() ?? 48;

    final fixed = _map(brahma['fixed_48_minute_convention']);
    final fixStart =
        _clean(fixed['brahma_muhurta_start'] ?? fixed['start']) ?? '--:--';
    final fixEnd =
        _clean(fixed['brahma_muhurta_end'] ?? fixed['end']) ?? '--:--';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.wb_twilight_rounded,
                  color: Colors.amber.shade800, size: 20),
              const SizedBox(width: 8),
              Text(
                'Brahma Muhurta',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Two Classical Calculation Traditions',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 12),
          // 1. Dynamic
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Dynamic (Location-based)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: scheme.onSurface,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade800.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '$dynDuration min',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '$dynStart to $dynEnd',
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  'Penultimate (14th) night Muhurta: exactly 1/15th of local Ratrimana (2 Ghaṭīs).',
                  style:
                      TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // 2. Fixed 48-minute
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Fixed 48-Minute Standard',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: scheme.onSurface,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: scheme.secondary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '48 min',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: scheme.secondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '$fixStart to $fixEnd',
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  'Standard classical measure: exactly 96 min to 48 min before sunrise.',
                  style:
                      TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kala(BuildContext context, Map<String, dynamic> named) {
    final rows = <Map<String, dynamic>>[];
    named.forEach((key, value) {
      if (value is! List) return;
      for (final item in value.whereType<Map<dynamic, dynamic>>()) {
        rows.add({
          'name': _title(key),
          ...Map<String, dynamic>.from(item),
        });
      }
    });
    return _timeline(context, 'Kala Vela', rows, 'name');
  }

  Widget _empty(BuildContext context, String message) =>
      _card(context, 'Shraddha', [Text(message)]);

  static Map<String, dynamic> _map(Object? raw) =>
      raw is Map ? Map<String, dynamic>.from(raw) : const {};

  static List<Map<String, dynamic>> _list(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map(Map<String, dynamic>.from)
        .toList();
  }

  static String _text(Object? value) {
    if (value == null) return '';
    if (value is double) {
      if (value > 0 && value <= 1) {
        return '${(value * 100).toStringAsFixed(1)}%';
      }
      return value.toStringAsFixed(value.abs() >= 100 ? 2 : 3);
    }
    if (value is bool) return value ? 'Yes' : 'No';
    return value.toString();
  }

  static String _percent(Object? value) {
    if (value is! num) return 'Illumination unavailable';
    return '${value.toStringAsFixed(1)}% illuminated';
  }

  static String _withPada(Object? name, Object? pada, Object? lord) {
    final base = name?.toString() ?? '';
    if (base.isEmpty) return '';
    final bits = [
      if (pada != null) 'pada $pada',
      if (lord != null && lord.toString().isNotEmpty) lord.toString(),
    ];
    return bits.isEmpty ? base : '$base · ${bits.join(' · ')}';
  }

  static String _title(String key) => key
      .replaceAll('_', ' ')
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1).toLowerCase())
      .join(' ');

  static bool _isClear(String verdict) {
    final lower = verdict.toLowerCase();
    return lower.contains('accept') ||
        lower.contains('auspicious') ||
        lower.contains('clear') ||
        lower.contains('eligible');
  }
}

class _ChipFact {
  const _ChipFact(this.label, {this.warning = false});
  final String label;
  final bool warning;
}
