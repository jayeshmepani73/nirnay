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

  List<Widget> _yoga(BuildContext context) {
    final specials = widget.payload['Special_Yogas'];
    final widgets = <Widget>[
      _statusBanner(
        context,
        title: 'Special yogas',
        detail: 'Sarvartha Siddhi through Gajachchhaya, for this panchang day.',
        ok: true,
      ),
      const SizedBox(height: 12),
    ];
    widgets.add(_yogaBlock(context, 'Day yogas', specials));
    for (final key in [
      'Anandadi_Yoga',
      'Amritadi_Yoga',
      'Panchak',
      'Maitreya_Yoga',
      'Gajachchhaya_Yoga',
      'Nitya_Yoga_Observations',
    ]) {
      widgets
        ..add(const SizedBox(height: 12))
        ..add(_payloadCard(context, _title(key), widget.payload[key]));
    }
    return widgets;
  }

  List<Widget> _direction(BuildContext context) => [
        for (final key in [
          'Disha_Shool',
          'Nakshatra_Shool',
          'Yatra_Screening',
          'Rahu_Vaasa',
          'Chandra_Vaasa',
          'Shiva_Vaasa',
          'Agni_Vaasa',
          'Yogini_Vaasa',
        ]) ...[
          _payloadCard(context, _title(key), widget.payload[key]),
          const SizedBox(height: 12),
        ],
      ];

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
      for (final key in [
        'Panchaka_Rahita',
        'Vara_Tithi_Doshas',
        'Dagdha_Tithi',
        'Dagdha_Yoga',
        'Rikta_Tithi',
        'Abhijit_Cancellation',
        'Bhadra',
        'Kunda_Lagna',
      ]) ...[
        _payloadCard(context, _title(key), widget.payload[key]),
        const SizedBox(height: 12),
      ],
    ];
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
      _payloadCard(context, 'Sandhya', widget.payload['Sandhya']),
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
      if (kala.isNotEmpty) _payloadCard(context, 'Shraddha kala', kala),
      const SizedBox(height: 12),
      if (memberships.isEmpty)
        _empty(context, 'This civil date has no Ṣaṇṇavati membership.')
      else
        _namedList(context, 'Memberships', memberships),
    ];
  }

  List<Widget> _guidance(BuildContext context) => [
        _payloadCard(
            context, 'Mahadiksha', widget.payload['Mahadiksha_Guidance']),
        const SizedBox(height: 12),
        _payloadCard(
          context,
          'Tithi observance',
          widget.payload['Tithi_Observance_Analysis'],
        ),
        const SizedBox(height: 12),
        _payloadCard(context, 'Vrata parana', widget.payload['Vrata_Parana']),
        const SizedBox(height: 12),
        _payloadCard(
            context, 'Ekadashi', widget.payload['Ekadashi_Observance']),
        const SizedBox(height: 12),
        _payloadCard(
          context,
          'Calendar periods',
          widget.payload['calendar_period_windows'],
        ),
      ];

  Widget _yogaBlock(BuildContext context, String title, Object? raw) {
    if (raw is List) {
      return _namedList(
        context,
        title,
        raw
            .whereType<Map<dynamic, dynamic>>()
            .map(Map<String, dynamic>.from)
            .toList(),
      );
    }
    return _payloadCard(context, title, raw);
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
