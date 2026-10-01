import 'package:flutter/material.dart';
import 'package:nirnay_flutter/ui/theme/app_theme.dart';

/// Full-day almanac. Every block is a real panchang-core payload section.
class AlmanacScreen extends StatefulWidget {
  const AlmanacScreen({
    required this.payload,
    required this.dateLabel,
    super.key,
    this.initialSection = 'now',
  });

  final Map<String, dynamic> payload;
  final String dateLabel;
  final String initialSection;

  @override
  State<AlmanacScreen> createState() => _AlmanacScreenState();
}

class _AlmanacScreenState extends State<AlmanacScreen> {
  late String _section;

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
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Almanac')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Text(
              widget.dateLabel,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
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
    final sunrise = _map(widget.payload['sunrise_panchang']);
    final now = _map(widget.payload['current_panchang']);
    final phase = _map(widget.payload['Current_Moon_Phase_At_Input_Now']);
    final sunrisePhase = _map(widget.payload['Moon_Phase_At_Sunrise']);
    final measures = _map(widget.payload['Day_Night_Measures']);
    return [
      _hero(
        context,
        eyebrow: phase['name']?.toString() ?? 'Moon phase',
        title: _percent(phase['illumination_percent']),
        subtitle: phase['visibility']?.toString() ?? '',
      ),
      const SizedBox(height: 12),
      _pair(
        context,
        'At sunrise',
        [
          _line('Tithi', sunrise['tithi_name']),
          _line(
              'Nakshatra',
              _withPada(sunrise['nakshatra_name'], sunrise['nakshatra_pada'],
                  sunrise['nakshatra_lord'])),
          _line('Yoga', sunrise['yoga_name']),
          _line('Karana', sunrise['karana_name']),
          _line('Moon phase', sunrisePhase['name']),
        ],
        'At this moment',
        [
          _line('Tithi', now['tithi_name']),
          _line(
              'Nakshatra',
              _withPada(now['nakshatra_name'], now['nakshatra_pada'],
                  now['nakshatra_lord'])),
          _line('Yoga', now['yoga_name']),
          _line('Karana', now['karana_name']),
          _line('Vishti', now['is_vishti'] == true ? 'Yes' : 'No'),
        ],
      ),
      const SizedBox(height: 12),
      _card(
        context,
        'Day measures',
        [
          _line('Ishtkaal', widget.payload['Ishtkaal']),
          _line('Ayanamsa', widget.payload['Ayanamsa']),
          _line('Ayanamsa value', widget.payload['Ayanamsa_Degree']),
          _line('Dinamana', _map(measures['dinamana'])['display']),
          _line('Ratrimana', _map(measures['ratrimana'])['display']),
          _line('Tithi left', widget.payload['tithi_fraction_left']),
          _line('Sun longitude', widget.payload['sun_sunrise_lon']),
          _line('Moon longitude', widget.payload['moon_sunrise_lon']),
        ],
      ),
      const SizedBox(height: 12),
      _plainCard(context, 'Day length', _dayLengthLines()),
      const SizedBox(height: 12),
      _plainCard(context, 'Sankranti punya kaal', _punyaLines()),
      const SizedBox(height: 12),
      _plainCard(context, 'What changed since sunrise',
          _stringLines(widget.payload['Changes_Today'])),
      if (_list(widget.payload['festivals']).isNotEmpty ||
          _list(widget.payload['vrats']).isNotEmpty) ...[
        const SizedBox(height: 12),
        _namedList(context, 'On this date', [
          ..._list(widget.payload['festivals']),
          ..._list(widget.payload['vrats']),
        ]),
      ],
    ];
  }

  List<Widget> _yoga(BuildContext context) => [
        _plainCard(context, 'Special yogas',
            _specialYogaLines(widget.payload['Special_Yogas'])),
        const SizedBox(height: 12),
        _plainCard(
            context,
            'Anandadi',
            _namedWindowLines(
                'Anandadi', widget.payload['Anandadi_Yoga'], 'name')),
        const SizedBox(height: 12),
        _plainCard(
            context,
            'Amritadi',
            _namedWindowLines(
                'Amritadi', widget.payload['Amritadi_Yoga'], 'classification')),
        const SizedBox(height: 12),
        _plainCard(context, 'Panchak', _panchakLines()),
        const SizedBox(height: 12),
        _plainCard(context, 'Maitreya',
            _presenceLines('Maitreya Yoga', widget.payload['Maitreya_Yoga'])),
        const SizedBox(height: 12),
        _plainCard(context, 'Gajachchhaya', _gajachchhayaLines()),
        const SizedBox(height: 12),
        _plainCard(context, 'Nitya yoga', [
          _map(widget.payload['Nitya_Yoga_Observations'])['description']
                  ?.toString() ??
              'No special Nitya Yoga dosha.',
        ]),
      ];

  List<Widget> _direction(BuildContext context) {
    final disha = _map(widget.payload['Disha_Shool']);
    final nakshool = _map(widget.payload['Nakshatra_Shool']);
    final nakCurrent = _map(nakshool['current']);
    final yatraNow =
        _map(_map(widget.payload['Yatra_Screening'])['current_at_input_now']);
    final rahu = _map(widget.payload['Rahu_Vaasa']);
    final chandra = _map(widget.payload['Chandra_Vaasa']);
    final pada = _map(_map(chandra['nakshatra_pada_vaasa'])['current']);
    final shiva = _map(widget.payload['Shiva_Vaasa']);
    final shivaNow = _map(shiva['method_1']);
    final agni = _map(widget.payload['Agni_Vaasa']);
    final yogini = _map(widget.payload['Yogini_Vaasa']);
    final open = _stringList(yatraNow['recommended_directions']);
    final blocked = _stringList(yatraNow['blocked_directions']);
    return [
      _plainCard(context, 'Directions', [
        'Avoid ${disha['direction_to_avoid'] ?? 'no direction'} today.',
        if (nakCurrent.isEmpty)
          'No nakshatra shool at this minute.'
        else
          '${nakCurrent['nakshatra']} avoids ${nakCurrent['direction']}.',
        'Rahu resides in the ${rahu['direction']}.',
        'Face ${chandra['direction']} while the Moon is in ${chandra['moon_sign']}.',
        if (pada.isNotEmpty)
          'Moon pada vaasa: ${pada['abode']}, ${pada['quality']}, until ${pada['end']}.',
        'Shiva: ${shivaNow['state']}. ${shivaNow['effect']}.',
        'Agni: ${agni['state'] ?? _map(agni['method_1'])['state']}. ${agni['effect'] ?? _map(agni['effect'])}.',
        'Yogini vaasa is ${yogini['direction']}.',
      ]),
      const SizedBox(height: 12),
      _plainCard(context, 'Travel directions', [
        if (open.isNotEmpty) 'Open: ${open.join(', ')}.',
        if (blocked.isNotEmpty) 'Blocked: ${blocked.join(', ')}.',
        'Same-day return and a departure between 4 am and sunrise can ignore this screen.',
      ]),
    ];
  }

  List<Widget> _dosha(BuildContext context) {
    final evaluation = _map(widget.payload['Muhurta_Evaluation']);
    final report = _map(evaluation['rejection_report']);
    final verdict = evaluation['verdict'] ??
        evaluation['status'] ??
        evaluation['decision'] ??
        report['overall_verdict'];
    final detail = evaluation['summary']?.toString() ??
        report['recommendation']?.toString() ??
        'Transit muhurta screening for the selected moment.';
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
    final panchaka = _map(widget.payload['Panchaka_Rahita']);
    final vara = _map(widget.payload['Vara_Tithi_Doshas']);
    final active = _map(vara['active']);
    final dagdhaTithi = _map(widget.payload['Dagdha_Tithi']);
    final dagdhaYoga = _map(widget.payload['Dagdha_Yoga']);
    final rikta = _map(widget.payload['Rikta_Tithi']);
    final abhijit = _map(widget.payload['Abhijit_Cancellation']);
    final kunda = _map(widget.payload['Kunda_Lagna']);
    final nitya = _map(widget.payload['Nitya_Yoga_Observations']);
    final activeNames = active.keys.map(_title).join(', ');
    return [
      if (panchaka['has_dosha'] == true)
        'Panchaka: ${panchaka['panchaka_name']}. Inauspicious.'
      else
        'Panchaka: ${panchaka['panchaka_name'] ?? 'Rahita'}. Auspicious.',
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
    ].where((line) => line.isNotEmpty).toList();
  }

  List<Widget> _time(BuildContext context) {
    final gowri = _map(widget.payload['Gowri_Panchangam']);
    final kala = _map(widget.payload['Kala_Vela']);
    return [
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
          if (_map(_map(widget.payload['Sandhya'])[key]).isNotEmpty)
            '${_map(_map(widget.payload['Sandhya'])[key])['name']}: ${_map(_map(widget.payload['Sandhya'])[key])['start']} to ${_map(_map(widget.payload['Sandhya'])[key])['end']}',
      ]),
      const SizedBox(height: 12),
      _timeline(context, 'Praharas', _list(widget.payload['Prahara_Full_Day']),
          'name'),
      const SizedBox(height: 12),
      _timeline(
        context,
        'Fivefold day and night',
        _list(widget.payload['DayNight_Tenfold_Kala_Division']),
        'name',
      ),
    ];
  }

  List<Widget> _shraddha(BuildContext context) {
    final branch = _map(widget.payload['Shannavati_Shraddha']);
    final memberships = _list(branch['memberships'] ?? branch['items']);
    final kala =
        _map(branch['shraddha_kala'] ?? widget.payload['Shraddha_Kala']);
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
            '${_map(entry.value)['name']}: ${_map(entry.value)['start']} to ${_map(entry.value)['end']}',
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

  String _membershipLine(Map<String, dynamic> item) {
    final name = (item['name'] ?? item['label'] ?? 'Shraddha').toString();
    final category = item['category']?.toString();
    final anchor = item['anchor_ashtaka_date']?.toString();
    final bits = [
      name,
      if (category != null && category.isNotEmpty) category,
      if (anchor != null && anchor.isNotEmpty) 'anchored to Ashtaka on $anchor',
    ];
    return bits.join(' · ');
  }

  List<String> _dayLengthLines() {
    final types = _map(widget.payload['Day_Types']);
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
    final punya = widget.payload['Punya_Kaal'];
    if (punya is! Map) return const ['No sankranti punya kaal today.'];
    final line = punya['line']?.toString() ?? '';
    return [if (line.isEmpty) 'No sankranti punya kaal today.' else line];
  }

  List<String> _stringLines(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .map((item) => item.toString())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  List<String> _stringList(Object? raw) {
    if (raw is! List) return const [];
    return raw.map((item) => item.toString()).toList();
  }

  Widget _plainCard(BuildContext context, String title, List<String> lines) {
    final scheme = Theme.of(context).colorScheme;
    final visible = lines.where((line) => line.trim().isNotEmpty).toList();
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
          if (visible.isEmpty)
            Text('Not available for this day.',
                style: Theme.of(context).textTheme.bodySmall)
          else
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
    final absent = <String>[];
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
      } else {
        absent.add(name);
      }
    });
    return [
      if (present.isEmpty) 'No special yoga is present today.',
      ...present,
      if (absent.isNotEmpty) 'Not present: ${absent.join(', ')}.',
    ];
  }

  List<String> _namedWindowLines(String title, Object? raw, String nameKey) {
    final data = _map(raw);
    final current = _map(data['current']);
    if (current.isEmpty) return ['$title is not available for this day.'];
    final name =
        current[nameKey] ?? current['name'] ?? current['classification'];
    final effect = current['effect'];
    final nakshatra = current['nakshatra'];
    return [
      '$title now: $name'
          '${effect == null ? '' : ', $effect'}'
          '${nakshatra == null ? '' : ', during $nakshatra'}'
          ', ${_when(current)}.',
    ];
  }

  List<String> _panchakLines() {
    final panchak = _map(widget.payload['Panchak']);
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
    final data = _map(widget.payload['Gajachchhaya_Yoga']);
    final variants = _map(data['variants']);
    if (data['is_present'] != true) {
      return const ['Gajachchhaya Yoga is not present today.'];
    }
    final lines = <String>[];
    variants.forEach((key, value) {
      if (value is! Map || value['is_present'] != true) return;
      final name = _title(key);
      final windows = _list(value['windows']);
      if (windows.isEmpty) {
        lines.add('$name is present.');
      } else {
        for (final window in windows) {
          lines.add('$name, ${_when(window)}.');
        }
      }
    });
    return lines.isEmpty
        ? const ['Gajachchhaya Yoga is not present today.']
        : lines;
  }

  List<String> _mahadikshaLines() {
    final guidance = _map(widget.payload['Mahadiksha_Guidance']);
    if (guidance.isEmpty) {
      return const ['Mahadiksha guidance is not available.'];
    }
    final blocking = _stringList(guidance['blocking_condition_names']);
    if (guidance['eligible'] == true) {
      return const ['Mahadiksha is allowed. None of the blockers are active.'];
    }
    return ['Mahadiksha is blocked: ${blocking.join(', ')}.'];
  }

  List<String> _tithiObservanceLines() {
    final analysis = _map(widget.payload['Tithi_Observance_Analysis']);
    if (analysis.isEmpty) return const ['Tithi observance is not available.'];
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
    final parana = widget.payload['Vrata_Parana'];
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
    final observance = _map(widget.payload['Ekadashi_Observance']);
    if (observance.isEmpty) {
      return const ['This is not an Ekadashi observance day.'];
    }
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
    final periods = _map(widget.payload['calendar_period_windows']);
    if (periods.isEmpty) {
      return const ['Calendar periods are not available for this month.'];
    }
    final lines = <String>[];
    periods.forEach((key, value) {
      for (final window in _list(value)) {
        final name = window['name'] ?? window['value'] ?? _title(key);
        final start = window['start_iso'] ?? window['start'];
        final end = window['end_iso'] ?? window['end'];
        lines.add('$name: $start to $end.');
      }
    });
    return lines.isEmpty
        ? const ['Calendar periods are not available for this month.']
        : lines;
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
          if (stacked) {
            return Column(
              children: [
                _card(context, leftTitle, left),
                const SizedBox(height: 12),
                _card(context, rightTitle, right),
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
          if (visible.isEmpty)
            Text('Not available for this day.',
                style: Theme.of(context).textTheme.bodySmall)
          else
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

  Widget _payloadCard(BuildContext context, String title, Object? raw) {
    if (raw == null) {
      return _card(context, title, const []);
    }
    if (raw is List) {
      final rows = raw
          .whereType<Map<dynamic, dynamic>>()
          .map(Map<String, dynamic>.from)
          .toList();
      if (rows.isEmpty) return _card(context, title, const []);
      if (rows.first.containsKey('start') ||
          rows.first.containsKey('start_iso')) {
        return _timeline(context, title, rows,
            rows.first.containsKey('label') ? 'label' : 'name');
      }
      return _namedList(context, title, rows);
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      final lines = <Widget>[];
      map.forEach((key, value) {
        if (value is Map || value is List) return;
        lines.add(_line(_title(key), value));
      });
      final nested =
          map.entries.where((e) => e.value is Map || e.value is List);
      return Column(
        children: [
          _card(context, title, lines),
          for (final entry in nested) ...[
            const SizedBox(height: 8),
            _payloadCard(context, _title(entry.key), entry.value),
          ],
        ],
      );
    }
    return _card(context, title, [_line('Value', raw)]);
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
                        (row[nameKey] ??
                                row['name'] ??
                                row['label'] ??
                                row['sign_name'] ??
                                '')
                            .toString(),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      '${row['start'] ?? row['start_iso'] ?? ''} – ${row['end'] ?? row['end_iso'] ?? ''}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _namedList(
    BuildContext context,
    String title,
    List<Map<String, dynamic>> rows,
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
          const SizedBox(height: 8),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (row['name'] ??
                            row['label'] ??
                            row['id'] ??
                            row['category'] ??
                            'Item')
                        .toString(),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  if ((row['description'] ?? row['summary'] ?? row['note']) !=
                      null)
                    Text(
                      (row['description'] ?? row['summary'] ?? row['note'])
                          .toString(),
                      style: Theme.of(context).textTheme.bodySmall,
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
