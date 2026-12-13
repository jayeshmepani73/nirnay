import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:nirnay_flutter/src/core/localization.dart';
import 'package:nirnay_flutter/src/engine/civil_calendar.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/ui/screens/almanac_screen.dart';
import 'package:nirnay_flutter/ui/widgets/ishtkaal_clock.dart';
import 'package:nirnay_flutter/ui/screens/muhurta_tabs.dart';
import 'package:nirnay_flutter/src/services/output_formatter.dart';
import 'package:nirnay_flutter/src/settings/app_settings.dart';
import 'package:nirnay_flutter/src/services/view_cache_store.dart';
import 'package:nirnay_flutter/ui/theme/app_theme.dart';
import 'package:nirnay_flutter/ui/widgets/astro_symbols.dart';
import 'package:nirnay_flutter/ui/widgets/day_timeline_band.dart';

final DateFormat _astroDateTimeParser = DateFormat('dd/MM/yyyy hh:mm:ss a');
final DateFormat _astroTileTimeFormat = DateFormat('hh:mm a');
final DateFormat _astroTileDateFormat = DateFormat('d MMM yyyy');
final DateFormat _astroInfoDateTimeFormat =
    DateFormat('d MMM yyyy, hh:mm:ss a');

String _formatAstroInfoValue(String? primaryValue, [String? fallbackValue]) {
  final primaryParsed = _tryParseAstroDateTime(primaryValue);
  if (primaryParsed != null) {
    return _astroInfoDateTimeFormat.format(primaryParsed);
  }

  final fallbackParsed = _tryParseAstroDateTime(fallbackValue);
  if (fallbackParsed != null) {
    return _astroInfoDateTimeFormat.format(fallbackParsed);
  }

  if (primaryValue != null && primaryValue.isNotEmpty) {
    return primaryValue;
  }

  if (fallbackValue != null && fallbackValue.isNotEmpty) {
    return fallbackValue;
  }

  return 'Not available';
}

DateTime? _tryParseAstroDateTime(String? rawValue) {
  if (rawValue == null || rawValue.isEmpty) {
    return null;
  }

  try {
    return _astroDateTimeParser.parseStrict(rawValue);
  } on Object catch (_) {}

  try {
    return DateTime.parse(rawValue).toLocal();
  } on Object catch (_) {}

  return null;
}

class PanchangCard extends StatelessWidget {
  const PanchangCard(
      {required this.todayData, required this.settings, super.key});
  final Map<String, dynamic> todayData;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final sunrisePanchang =
        todayData['sunrise_panchang'] as Map<String, dynamic>? ?? {};
    final scheme = Theme.of(context).colorScheme;

    final sunrise = (sunrisePanchang['sunrise_time'] as String?) ?? 'N/A';
    final sunset = (sunrisePanchang['sunset_time'] as String?) ?? 'N/A';
    final moonrise =
        _formatAstroInfoValue(sunrisePanchang['moonrise_time']?.toString());
    final moonset =
        _formatAstroInfoValue(sunrisePanchang['moonset_time']?.toString());

    final tithiIdx = (sunrisePanchang['tithi'] as num?)?.toInt() ?? 0;
    final moonPhase =
        AstroSymbols.buildMoonPhaseBadge(context, tithiIdx, size: 40);

    return Column(
      children: [
        _buildHinduHeader(context, todayData, settings),
        _buildRightNow(context, todayData),
        _buildActionStrip(context, todayData),
        if (todayData['Ekadashi_Observance'] != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: _buildEkadashiObservanceCard(
              context,
              todayData['Ekadashi_Observance'] as Map<String, dynamic>,
            ),
          ),
        _buildTodayObservances(context, todayData),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'Astro Dashboard',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: scheme.primary,
                                ),
                      ),
                    ),
                    moonPhase,
                  ],
                ),
                const SizedBox(height: 24),
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: _buildAstroTile(
                                context,
                                Icons.wb_sunny_rounded,
                                'Sunrise',
                                sunrise,
                                Colors.orange)),
                        const SizedBox(width: 16),
                        Expanded(
                            child: _buildAstroTile(
                                context,
                                Icons.wb_twilight_rounded,
                                'Sunset',
                                sunset,
                                Colors.deepOrange)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                            child: _buildAstroTile(
                                context,
                                Icons.brightness_3_rounded,
                                'Moonrise',
                                moonrise,
                                Colors.indigo)),
                        const SizedBox(width: 16),
                        Expanded(
                            child: _buildAstroTile(
                                context,
                                Icons.brightness_2_rounded,
                                'Moonset',
                                moonset,
                                Colors.blueGrey)),
                      ],
                    ),
                  ],
                ),
                const Divider(height: 48),
                _buildModernRow(context, Icons.calendar_today_rounded, 'Vara',
                    (sunrisePanchang['vara_name'] as String?) ?? ''),
                _buildModernRow(context, Icons.auto_awesome_rounded, 'Tithi',
                    (sunrisePanchang['tithi_name'] as String?) ?? ''),
                _buildModernRow(context, Icons.stars_rounded, 'Nakshatra',
                    (sunrisePanchang['nakshatra_name'] as String?) ?? ''),
                _buildModernRow(context, Icons.join_inner_rounded, 'Yoga',
                    (sunrisePanchang['yoga_name'] as String?) ?? ''),
                _buildModernRow(context, Icons.category_rounded, 'Karana',
                    (sunrisePanchang['karana_name'] as String?) ?? ''),
              ],
            ),
          ),
        ),
      ],
    );
  }

  DateTime? _sunriseInstant(Map<String, dynamic> data) {
    final raw = (data['sunrise_panchang'] as Map?)?['sunrise_time']?.toString();
    final dayRaw = (data['metadata'] as Map?)?['panchang_date']?.toString() ??
        (data['metadata'] as Map?)?['time']?.toString();
    if (raw == null || dayRaw == null) return null;
    final day = DateTime.tryParse(dayRaw.split('T').first);
    if (day == null) return null;
    final parsed = DateFormat('hh:mm:ss a').tryParse(raw) ??
        DateFormat('h:mm:ss a').tryParse(raw);
    if (parsed == null) return null;
    return DateTime(
      day.year,
      day.month,
      day.day,
      parsed.hour,
      parsed.minute,
      parsed.second,
    );
  }

  DateTime? _sunsetInstant(Map<String, dynamic> data) {
    final raw =
        (data['sunrise_panchang'] as Map?)?['sunset_time']?.toString() ??
            (data['Panchanga'] as Map?)?['Sunset']?['iso']?.toString() ??
            data['Sunset']?.toString();
    if (raw == null || raw.isEmpty) return null;
    final iso = DateTime.tryParse(raw);
    if (iso != null) return iso;
    final dayRaw = (data['metadata'] as Map?)?['panchang_date']?.toString() ??
        (data['metadata'] as Map?)?['time']?.toString();
    if (dayRaw == null) return null;
    final day = DateTime.tryParse(dayRaw.split('T').first);
    if (day == null) return null;
    final parsed = DateFormat('hh:mm:ss a').tryParse(raw) ??
        DateFormat('h:mm:ss a').tryParse(raw) ??
        DateFormat('HH:mm:ss').tryParse(raw);
    if (parsed == null) return null;
    return DateTime(
      day.year,
      day.month,
      day.day,
      parsed.hour,
      parsed.minute,
      parsed.second,
    );
  }

  DateTime? _nextSunriseInstant(Map<String, dynamic> data) {
    final raw =
        (data['sunrise_panchang'] as Map?)?['next_sunrise_time']?.toString() ??
            (data['next_sunrise_iso'] ?? data['Next_Sunrise'])?.toString();
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Widget _buildRightNow(BuildContext context, Map<String, dynamic> data) {
    final items = ((data['active_now'] as List?) ?? const [])
        .whereType<Map<dynamic, dynamic>>()
        .map(Map<String, dynamic>.from)
        .toList();
    if (items.isEmpty) return const SizedBox.shrink();
    final open = items.where((item) => item['kind'] == 'open').toList();
    final current = items.where((item) => item['kind'] == 'current').toList();
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Right now',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'The limb or window that is running at this minute.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            _heroTiles(context, current),
            if (data['Ishtkaal_Parts'] is Map ||
                data['Ishtkaal_30_Parts'] is Map) ...[
              const SizedBox(height: 12),
              IshtkaalClock(
                embedded: true,
                liveFrom: _sunriseInstant(data),
                sunset: _sunsetInstant(data),
                nextSunrise: _nextSunriseInstant(data),
                parts: Map<String, dynamic>.from(
                  (data['Ishtkaal_30_Parts'] ?? data['Ishtkaal_Parts']) as Map,
                ),
                parts60: data['Ishtkaal_60_Parts'] is Map
                    ? Map<String, dynamic>.from(
                        data['Ishtkaal_60_Parts'] as Map)
                    : null,
              ),
            ],
            if (open.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in open)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _activeLabel(item),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: AppTheme.primaryColor,
                            ),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            for (final item
                in current.where((i) => !_heroLabels.contains(i['label'])))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 108,
                      child: Text(
                        item['label']?.toString() ?? '',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Expanded(
                      child: Text.rich(TextSpan(children: [
                        TextSpan(text: item['value']?.toString() ?? ''),
                        if ((item['until']?.toString() ?? '').isNotEmpty)
                          TextSpan(
                            text: '  until ${item['until']}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ])),
                    ),
                  ],
                ),
              ),
            ..._buildTimeline(context, data),
          ],
        ),
      ),
    );
  }

  static const _heroLabels = {'Hora', 'Choghadiya', 'Lagna'};

  /// Hora, choghadiya and lagna as three prominent tiles, as in the mock-up.
  Widget _heroTiles(BuildContext context, List<Map<String, dynamic>> current) {
    final picked = [
      for (final l in _heroLabels)
        ...current.where((i) => i['label'] == l).take(1),
    ];
    if (picked.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, item) in picked.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['label']?.toString() ?? '',
                      style: theme.labelMedium
                          ?.copyWith(color: AppTheme.primaryColor)),
                  const SizedBox(height: 2),
                  Text(item['value']?.toString() ?? '',
                      style: theme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  if ((item['until']?.toString() ?? '').isNotEmpty)
                    Text('until ${item['until']}', style: theme.bodySmall),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// The day-timeline band under the hero, built from the day's named
  /// windows. Nothing is shown when the payload lacks the windows.
  List<Widget> _buildTimeline(BuildContext context, Map<String, dynamic> data) {
    final windows = ((data['classical_karmakala'] as List?) ?? const [])
        .whereType<Map<dynamic, dynamic>>()
        .map(Map<String, dynamic>.from)
        .toList();
    final rise = _sunriseInstant(data);
    final set = _sunsetInstant(data);
    if (windows.isEmpty || rise == null || set == null) return const [];
    return [
      const Divider(height: 24),
      Text('Day timeline',
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      DayTimelineBand(
        windows: windows,
        sunrise: rise,
        sunset: set,
        now: DateTime.now(),
      ),
      const SizedBox(height: 8),
    ];
  }

  String _activeLabel(Map<String, dynamic> item) {
    final until = item['until']?.toString() ?? '';
    final value = item['value']?.toString() ?? '';
    final label = item['label']?.toString() ?? '';
    final detail =
        value == 'Running' || value.isEmpty ? label : '$label · $value';
    return until.isEmpty ? detail : '$detail · until $until';
  }

  Widget _buildTodayObservances(
    BuildContext context,
    Map<String, dynamic> data,
  ) {
    final items = <Map<String, dynamic>>[
      ...((data['festivals'] as List?) ?? const [])
          .whereType<Map<dynamic, dynamic>>()
          .map(Map<String, dynamic>.from),
      ...((data['vrats'] as List?) ?? const [])
          .whereType<Map<dynamic, dynamic>>()
          .map(Map<String, dynamic>.from),
    ];
    final pending =
        ((data['pending_sections'] as List?) ?? const []).contains('festivals');
    if (pending) return const _PendingObservances();
    if (items.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'On this date',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  Localization.translateFestival(
                    item['name']?.toString() ?? '',
                    settings.locale,
                  ),
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEkadashiObservanceCard(
    BuildContext context,
    Map<String, dynamic> observance,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final smarta =
        observance['ekadashi_smarta'] as Map<String, dynamic>? ?? const {};
    final vaishnava =
        observance['ekadashi_vaishnava'] as Map<String, dynamic>? ?? const {};
    final parana = observance['parana'] as Map<String, dynamic>? ?? const {};
    final preferredStart = parana['preferred_parana_start']?.toString();
    final preferredEnd = parana['preferred_parana_end']?.toString();
    final paranaStart = preferredStart ?? parana['parana_start']?.toString();
    final paranaEnd = preferredEnd ?? parana['parana_end']?.toString();
    final ruleLabel = ((parana['daytime_preference_rule']
                as Map<String, dynamic>?)?['rule_label'])
            ?.toString() ??
        ((parana['daytime_preference_rule']
                as Map<String, dynamic>?)?['rule_key'])
            ?.toString() ??
        'Standard Dwadashi Parana';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.self_improvement_rounded,
                  color: Colors.orange.shade700, size: 20),
              const SizedBox(width: 8),
              Text(
                'Ekadashi Observance',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildEkadashiInfoCard(
                context,
                'Phase',
                observance['phase_tithi_name']?.toString() ?? 'Ekadashi',
              ),
              _buildEkadashiInfoCard(
                context,
                'Smarta',
                smarta['fasting_day_label']?.toString() ??
                    smarta['fasting_day']?.toString() ??
                    'Not applicable',
              ),
              _buildEkadashiInfoCard(
                context,
                'Vaishnava',
                vaishnava['fasting_day_label']?.toString() ??
                    vaishnava['fasting_day']?.toString() ??
                    'Not applicable',
              ),
              _buildEkadashiInfoCard(
                context,
                'Parana Basis',
                parana['hari_vasara_classification_label']?.toString() ??
                    parana['hari_vasara_classification']?.toString() ??
                    'Not available',
              ),
              _buildEkadashiInfoCard(
                context,
                'Parana Window',
                (paranaStart != null && paranaEnd != null)
                    ? '${_formatAstroInfoValue(paranaStart)} to ${_formatAstroInfoValue(paranaEnd)}'
                    : 'Not available',
              ),
              _buildEkadashiInfoCard(
                context,
                'Preference',
                ruleLabel,
              ),
            ],
          ),
          // Satsangi Jeevan fasting guidance (v9.5+)
          if (observance['fasting_guidance'] != null ||
              parana['fasting_guidance'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: _buildFastingGuidanceNote(
                  context,
                  (observance['fasting_guidance'] ?? parana['fasting_guidance'])
                      as Map<String, dynamic>),
            ),
        ],
      ),
    );
  }

  Widget _buildFastingGuidanceNote(
      BuildContext context, Map<String, dynamic> guidance) {
    final scheme = Theme.of(context).colorScheme;
    final keys =
        (guidance['guidance_keys'] as List?)?.cast<String>() ?? const [];
    final labels = keys.map((k) {
      if (k.contains('prabodhini')) {
        return 'Prabodhini: stricter fast (Satsangi tradition)';
      }
      if (k.contains('unable')) {
        return 'If unable: modified allowances permitted';
      }
      return 'Standard: Nirjala or Phalahari recommended';
    }).join(' • ');

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.deepPurple.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 16, color: Colors.deepPurple),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Fasting Guidance (Satsangi Jeevan): $labels',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEkadashiInfoCard(
    BuildContext context,
    String label,
    String value,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 68) / 2,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHinduHeader(
      BuildContext context, Map<String, dynamic> data, AppSettings settings) {
    final hindu = data['hindu_calendar'] as Map<String, dynamic>? ?? {};
    final scheme = Theme.of(context).colorScheme;
    final amantaRaw = (hindu['Month_Amanta'] as String?) ?? '';
    final amanta = OutputFormatter.fullLunarMonthName(
      amantaRaw,
      useNijPrefix: hindu['Is_Nija'] == true,
    );
    final paksha = (hindu['Paksha'] ?? '') == 'Shukla' ? 'Shukla' : 'Krishna';
    final tithiDay = hindu['Tithi_Day_Number']?.toString() ?? '';
    final tithiName = OutputFormatter.bareTithiName(
      (data['sunrise_panchang']?['tithi_name'] ?? '').toString(),
    );

    var samvatLabel = '';
    final vikramSamvat = hindu['Vikram_Samvat'];
    final gujaratiSamvat = hindu['Gujarati_Samvat'];
    final sakaSamvat = hindu['Saka_Samvat'];

    if (vikramSamvat != null) {
      switch (settings.yearType) {
        case CalendarYearType.vikramSamvat:
          samvatLabel = 'Vikram Samvat $vikramSamvat';
          break;
        case CalendarYearType.gujaratiSamvat:
          samvatLabel = 'Gujarati Samvat ${gujaratiSamvat ?? vikramSamvat}';
          break;
        case CalendarYearType.sakaSamvat:
          samvatLabel = 'Saka Samvat ${sakaSamvat ?? (vikramSamvat - 135)}';
          break;
        case CalendarYearType.kaliSamvat:
          final kaliSamvat = hindu['Kali_Samvat'];
          samvatLabel = 'Kali Samvat ${kaliSamvat ?? (vikramSamvat + 3044)}';
          break;
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            samvatLabel,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: scheme.secondary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            '$amanta $paksha Paksha ${tithiName.isNotEmpty ? tithiName : tithiDay}',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: scheme.onSurface,
                ),
            textAlign: TextAlign.center,
          ),
          if (_calendarLayerValue(
                    hindu,
                    ayanaKey: 'Nirayana_Ayana',
                    rituKey: 'Nirayana_Ritu',
                  ) !=
                  null ||
              _calendarLayerValue(
                    hindu,
                    ayanaKey: 'Sayana_Ayana',
                    rituKey: 'Sayana_Ritu',
                  ) !=
                  null ||
              hindu['Samvatsara'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                children: [
                  if (_calendarLayerValue(
                        hindu,
                        ayanaKey: 'Nirayana_Ayana',
                        rituKey: 'Nirayana_Ritu',
                      ) !=
                      null)
                    _buildCalendarLayerText(
                      context,
                      label: 'Nirayana (Vedic / Sidereal)',
                      value: _calendarLayerValue(
                        hindu,
                        ayanaKey: 'Nirayana_Ayana',
                        rituKey: 'Nirayana_Ritu',
                      )!,
                    ),
                  if (_calendarLayerValue(
                        hindu,
                        ayanaKey: 'Sayana_Ayana',
                        rituKey: 'Sayana_Ritu',
                      ) !=
                      null)
                    _buildCalendarLayerText(
                      context,
                      label: 'Sayana (Astronomical / Tropical)',
                      value: _calendarLayerValue(
                        hindu,
                        ayanaKey: 'Sayana_Ayana',
                        rituKey: 'Sayana_Ritu',
                      )!,
                    ),
                  if (hindu['Samvatsara'] != null ||
                      hindu['Samvatsara_South'] != null ||
                      hindu['Samvatsara_North'] != null ||
                      hindu['Samvatsara_Gujarati'] != null)
                    ..._buildSamvatsaraSummary(context, hindu, scheme),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String? _calendarLayerValue(
    Map<String, dynamic> hindu, {
    required String ayanaKey,
    required String rituKey,
  }) {
    final ayana = hindu[ayanaKey]?.toString();
    final ritu = hindu[rituKey]?.toString();
    final parts = [
      if (ayana != null && ayana.isNotEmpty) '$ayana Ayana',
      if (ritu != null && ritu.isNotEmpty) '$ritu Ritu',
    ];
    return parts.isEmpty ? null : parts.join(' • ');
  }

  Widget _buildCalendarLayerText(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final textStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
          fontStyle: FontStyle.italic,
        );

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: textStyle?.copyWith(fontWeight: FontWeight.w700),
          ),
          TextSpan(text: value),
        ],
      ),
      style: textStyle,
      textAlign: TextAlign.center,
    );
  }

  /// Regional Saṃvatsara summary (South Shaka, North Vikram/Brihaspati, Gujarati).
  List<Widget> _buildSamvatsaraSummary(
    BuildContext context,
    Map<String, dynamic> hindu,
    ColorScheme scheme,
  ) {
    final south = hindu['Samvatsara_South']?.toString() ??
        hindu['Samvatsara']?.toString();
    final northDisplay = hindu['Samvatsara_North_Display']?.toString() ??
        hindu['Samvatsara_North']?.toString();
    final gujarati = hindu['Samvatsara_Gujarati']?.toString();
    final saka = hindu['Saka_Samvat']?.toString();
    final vikram = hindu['Vikram_Samvat']?.toString();
    final gujYear = hindu['Gujarati_Samvat']?.toString();

    final lines = <String>[];
    if (south != null && south.isNotEmpty) {
      final era = saka != null && saka.isNotEmpty ? ' (Shaka $saka)' : '';
      lines.add('South · $south$era');
    }
    if (northDisplay != null && northDisplay.isNotEmpty) {
      final era =
          vikram != null && vikram.isNotEmpty ? ' (Vikram $vikram)' : '';
      lines.add('North · $northDisplay$era');
    }
    if (gujarati != null && gujarati.isNotEmpty) {
      final era =
          gujYear != null && gujYear.isNotEmpty ? ' (Gujarati $gujYear)' : '';
      lines.add('Gujarati · $gujarati$era');
    }

    if (lines.isEmpty) return const [];

    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
          fontStyle: FontStyle.italic,
        );

    return [
      for (final line in lines)
        Text(
          line,
          style: style,
          textAlign: TextAlign.center,
        ),
    ];
  }

  Widget _buildActionStrip(BuildContext context, Map<String, dynamic> data) {
    final chips = <Widget>[];

    if (data['is_ekadashi'] == true) {
      chips.add(_statusChip(
          context, 'Ekadashi', Colors.orange, Icons.wb_sunny_rounded));
    }
    if (data['is_purnima'] == true) {
      chips.add(_statusChip(
          context, 'Purnima', Colors.indigo, Icons.brightness_high_rounded));
    }
    if (data['is_amavasya'] == true) {
      chips.add(_statusChip(
          context, 'Amavasya', Colors.blueGrey, Icons.brightness_low_rounded));
    }
    if (data['is_festival'] == true) {
      chips.add(_statusChip(
          context, 'Festival', Colors.pink, Icons.celebration_rounded));
    }
    if (data['is_vrat'] == true) {
      chips.add(_statusChip(
          context, 'Vrat', Colors.teal, Icons.self_improvement_rounded));
    }
    if (data['is_eclipse'] == true) {
      chips.add(
          _statusChip(context, 'Eclipse', Colors.red, Icons.dark_mode_rounded));
    }

    if (chips.isEmpty) return const SizedBox.shrink();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: chips
            .map((c) =>
                Padding(padding: const EdgeInsets.only(right: 8), child: c))
            .toList(),
      ),
    );
  }

  Widget _statusChip(
          BuildContext context, String label, Color color, IconData icon) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
      );

  Widget _buildAstroTile(BuildContext context, IconData icon, String label,
      String time, Color color) {
    final scheme = Theme.of(context).colorScheme;
    final parsed = _tryParseAstroDateTime(time);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 170;
        final iconSize = compact ? 22.0 : 26.0;
        final contentGap = compact ? 10.0 : 12.0;
        final timeStyle = (compact
                ? Theme.of(context).textTheme.titleSmall
                : Theme.of(context).textTheme.titleMedium)
            ?.copyWith(
          fontWeight: FontWeight.bold,
          color: scheme.onSurface,
        );
        final dateStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            );

        return Container(
          padding: EdgeInsets.all(compact ? 10 : 12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: iconSize, color: color),
                  SizedBox(width: contentGap),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              SizedBox(height: compact ? 8 : 10),
              if (parsed != null) ...[
                Text(
                  _astroTileTimeFormat.format(parsed),
                  style: timeStyle,
                ),
                const SizedBox(height: 2),
                Text(
                  _astroTileDateFormat.format(parsed),
                  style: dateStyle,
                ),
              ] else
                Text(
                  time,
                  style: timeStyle,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildModernRow(
      BuildContext context, IconData icon, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: scheme.outline),
          const SizedBox(width: 12),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: scheme.onSurface,
                ),
          )),
        ],
      ),
    );
  }
}

typedef ObservanceLoader = Map<String, dynamic> Function(
  PanchangService service,
  int year,
  double latitude,
  double longitude,
);

class YearObservanceView extends StatefulWidget {
  const YearObservanceView({
    required this.title,
    required this.emptyTitle,
    required this.accentColor,
    required this.leadingIcon,
    required this.panchangService,
    required this.latitude,
    required this.longitude,
    required this.yearType,
    required this.loader,
    super.key,
    this.jplKernelPath,
    this.initialYearPayload,
    this.initialYear,
  });

  final String title;
  final String emptyTitle;
  final Color accentColor;
  final IconData leadingIcon;
  final PanchangService panchangService;
  final double latitude;
  final double longitude;
  final CalendarYearType yearType;
  final ObservanceLoader loader;
  final String? jplKernelPath;

  /// `{items: [...]}` seed for screenshots; skips the live loader.
  final Map<String, dynamic>? initialYearPayload;
  final int? initialYear;

  @override
  State<YearObservanceView> createState() => _YearObservanceViewState();
}

class _YearObservanceViewState extends State<YearObservanceView> {
  final Map<int, Map<String, dynamic>> _yearCache = {};
  late int _visibleYear;
  bool _isLoading = false;

  final TextEditingController _searchController = TextEditingController();
  int? _selectedMonth;
  DateTimeRange? _dateRange;

  @override
  void initState() {
    super.initState();
    _visibleYear = widget.initialYear ?? DateTime.now().year;
    final seed = widget.initialYearPayload;
    if (seed != null) {
      _yearCache[_visibleYear] = Map<String, dynamic>.from(seed);
    } else {
      unawaited(_primeYear(_visibleYear));
    }
    _searchController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _selectedMonth = null;
      _dateRange = null;
    });
  }

  /// Disk + in-memory cache namespace. Bump when observance payload shape changes
  /// or when stale empty caches must be invalidated (e.g. 2025 listing bug).
  String get _observanceCacheNamespace =>
      'observances_${widget.title.toLowerCase()}_v10';

  bool _isUsableObservancePayload(Map<String, dynamic>? data) {
    if (data == null) return false;
    final items = data['items'];
    // A civil year of festivals/vrats is never empty for a full catalog.
    // Empty payloads are almost always a failed/partial write — recompute.
    return items is List && items.isNotEmpty;
  }

  Future<void> _primeYear(int year) async {
    final inMemory = _yearCache[year];
    if (_isUsableObservancePayload(inMemory)) {
      if (mounted) setState(() {});
      return;
    }
    // Drop unusable in-memory entry so we recompute.
    _yearCache.remove(year);

    final cached = await viewCacheStore.readMap(
      _observanceCacheNamespace,
      year.toString(),
    );
    if (_isUsableObservancePayload(cached) && mounted) {
      setState(() {
        _yearCache[year] = cached!;
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });

    try {
      final title = widget.title.toLowerCase();
      final taskType = title == 'festivals'
          ? 'festivals'
          : title == 'shraddha'
              ? 'shraddha'
              : 'vrats';

      final computed = await PanchangService.computeTask<Map<String, dynamic>>(
        taskType,
        {
          'year': year,
          'latitude': widget.latitude,
          'longitude': widget.longitude,
        },
        widget.jplKernelPath,
      );

      // Never persist a failed/empty yearly payload (caused 2025 empty list).
      if (_isUsableObservancePayload(computed)) {
        await viewCacheStore.writeJson(
          _observanceCacheNamespace,
          year.toString(),
          computed,
        );
      } else {
        print(
          'YearObservanceView: refusing to cache empty $taskType for $year '
          '(items=${(computed['items'] as List?)?.length ?? 'null'})',
        );
      }

      if (mounted) {
        setState(() {
          if (_isUsableObservancePayload(computed)) {
            _yearCache[year] = computed;
          }
          _isLoading = false;
        });
      }
    } on Object catch (e) {
      print('Error calculating observances: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _yearCache[_visibleYear] ?? {};
    final rawObservances =
        (data['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    // Filtering logic
    final query = _searchController.text.toLowerCase();
    final observances = rawObservances.where((item) {
      // 1. Search
      final name = item['name']?.toString().toLowerCase() ?? '';
      final aliases = (item['aliases'] as List?)?.join(' ').toLowerCase() ?? '';
      final matchesSearch = name.contains(query) || aliases.contains(query);

      // 2. Month
      var matchesMonth = true;
      DateTime? itemDate;
      if (item['date'] != null) {
        itemDate = DateTime.tryParse(item['date'].toString());
      }
      if (_selectedMonth != null && itemDate != null) {
        matchesMonth = itemDate.month == _selectedMonth;
      }

      // 3. Date Range
      var matchesRange = true;
      if (_dateRange != null && itemDate != null) {
        matchesRange = (itemDate.isAfter(_dateRange!.start) ||
                itemDate.isAtSameMomentAs(_dateRange!.start)) &&
            (itemDate.isBefore(_dateRange!.end) ||
                itemDate.isAtSameMomentAs(_dateRange!.end));
      }

      return matchesSearch && matchesMonth && matchesRange;
    }).toList();

    final metadata = data['metadata'] as Map<String, dynamic>? ?? {};
    final totalCount = metadata['total_festivals'] ?? rawObservances.length;
    final filteredCount = observances.length;
    final isFiltered =
        query.isNotEmpty || _selectedMonth != null || _dateRange != null;

    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surfaceContainerLow,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    _navButton(Icons.arrow_back_rounded, () {
                      setState(() {
                        _visibleYear -= 1;
                        _clearFilters();
                      });
                      unawaited(_primeYear(_visibleYear));
                    }),
                    Expanded(
                      child: Center(
                        child: Text(
                          _visibleYear.toString(),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: scheme.secondary,
                              ),
                        ),
                      ),
                    ),
                    _navButton(Icons.arrow_forward_rounded, () {
                      setState(() {
                        _visibleYear += 1;
                        _clearFilters();
                      });
                      unawaited(_primeYear(_visibleYear));
                    }),
                    IconButton(
                      tooltip: 'Refresh',
                      onPressed: _isLoading
                          ? null
                          : () async {
                              _yearCache.remove(_visibleYear);
                              await viewCacheStore.delete(
                                _observanceCacheNamespace,
                                _visibleYear.toString(),
                              );
                              await _primeYear(_visibleYear);
                            },
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _sectionHero(
                  context,
                  title: widget.title,
                  subtitle: _isLoading
                      ? 'Calculating...'
                      : isFiltered
                          ? '$filteredCount Results found'
                          : '$totalCount Unique ${widget.title} in $_visibleYear',
                  icon: widget.leadingIcon,
                  color: widget.accentColor,
                  yearLabel: _yearLabel(_visibleYear),
                ),
              ],
            ),
          ),
          if (!_isLoading) _buildDiscoveryBar(context),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Calculating Astronomical Data...'),
                      ],
                    ),
                  )
                : observances.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                isFiltered
                                    ? 'No results match your filters'
                                    : widget.emptyTitle,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                              ),
                              if (!isFiltered) ...[
                                const SizedBox(height: 12),
                                Text(
                                  'If this year should have data, tap Retry to recompute.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                ),
                                const SizedBox(height: 16),
                                FilledButton.icon(
                                  onPressed: () {
                                    _yearCache.remove(_visibleYear);
                                    unawaited(_primeYear(_visibleYear));
                                  },
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('Retry'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    : NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification is ScrollStartNotification) {
                            FocusScope.of(context).unfocus();
                          }
                          return false;
                        },
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                          itemCount: observances.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final item = observances[index];
                            return _observanceCard(context, item);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiscoveryBar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isFiltered = _searchController.text.isNotEmpty ||
        _selectedMonth != null ||
        _dateRange != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search ${widget.title.toLowerCase()}...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: scheme.surfaceContainerHigh,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: EdgeInsets.zero,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildMonthSelector(context),
                      const SizedBox(width: 8),
                      _buildDateRangeButton(context),
                    ],
                  ),
                ),
              ),
              if (isFiltered)
                TextButton.icon(
                  onPressed: _clearFilters,
                  icon: const Icon(Icons.clear_all_rounded, size: 18),
                  label: const Text('Clear'),
                  style: TextButton.styleFrom(foregroundColor: scheme.error),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMonthSelector(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: _selectedMonth != null
            ? widget.accentColor.withValues(alpha: 0.1)
            : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        border: _selectedMonth != null
            ? Border.all(color: widget.accentColor.withValues(alpha: 0.5))
            : null,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int?>(
          value: _selectedMonth,
          hint: Text('All Months',
              style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500)),
          onChanged: (val) => setState(() => _selectedMonth = val),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('All Months', style: TextStyle(fontSize: 13)),
            ),
            ...List.generate(12, (i) => i + 1)
                .map((m) => DropdownMenuItem<int?>(
                      value: m,
                      child: Text(DateFormat('MMMM').format(DateTime(2024, m)),
                          style: const TextStyle(fontSize: 13)),
                    )),
          ],
        ),
      ),
    );
  }

  Widget _buildDateRangeButton(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isActive = _dateRange != null;
    return ActionChip(
      onPressed: () async {
        final picked = await showDateRangePicker(
          context: context,
          firstDate: DateTime(_visibleYear, 1, 1),
          lastDate: DateTime(_visibleYear, 12, 31),
          initialDateRange: _dateRange,
          builder: (context, child) => Theme(
            data: Theme.of(context).copyWith(
              colorScheme: scheme.copyWith(
                primary: widget.accentColor,
              ),
            ),
            child: child!,
          ),
        );
        if (picked != null) {
          setState(() => _dateRange = picked);
        }
      },
      label: Text(
        isActive
            ? '${DateFormat('d MMM').format(_dateRange!.start)} - ${DateFormat('d MMM').format(_dateRange!.end)}'
            : 'Select Range',
        style: TextStyle(
          fontSize: 13,
          color: isActive ? widget.accentColor : scheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
      avatar: Icon(
        Icons.calendar_today_rounded,
        size: 16,
        color: isActive ? widget.accentColor : scheme.onSurfaceVariant,
      ),
      backgroundColor: isActive
          ? widget.accentColor.withValues(alpha: 0.1)
          : scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isActive
            ? BorderSide(color: widget.accentColor.withValues(alpha: 0.5))
            : BorderSide.none,
      ),
    );
  }

  String _yearLabel(int gregorianYear) {
    // Year-only navigator has no Amānta context. Use mid-year civil month so
    // labels track the post-Chaitra Chaitradi year that covers most of the
    // Gregorian year (not January's pre-Chaitra year via static April cutoff).
    final era = CivilCalendarService.eraYearsPreferringHinduCalendar(
      null,
      civilYear: gregorianYear,
      civilMonth: 6,
      // Mid-year is still pre-Kartika, so Gujarati is typically VS−1.
      amantaIndexFallback: 2,
    );
    return switch (widget.yearType) {
      CalendarYearType.vikramSamvat =>
        CivilCalendarService.yearLabelForType('vikram', era),
      CalendarYearType.gujaratiSamvat =>
        CivilCalendarService.yearLabelForType('gujarati', era),
      CalendarYearType.sakaSamvat =>
        CivilCalendarService.yearLabelForType('saka', era),
      CalendarYearType.kaliSamvat =>
        CivilCalendarService.yearLabelForType('kali', era),
    };
  }

  Widget _navButton(IconData icon, VoidCallback onTap) => InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 26),
        ),
      );

  Widget _observanceCard(BuildContext context, Map<String, dynamic> item) {
    final date = DateTime.tryParse(item['date']?.toString() ?? '');
    final dateLabel = date == null
        ? (item['date']?.toString() ?? '')
        : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    final weekdayLabel = date == null
        ? ''
        : const [
            'Monday',
            'Tuesday',
            'Wednesday',
            'Thursday',
            'Friday',
            'Saturday',
            'Sunday',
          ][date.weekday - 1];

    final scheme = Theme.of(context).colorScheme;
    final visual = AstroSymbols.getObservanceVisual(
        context, item['name']?.toString() ?? '');

    final displayAliases = ((item['aliases'] as List?) ?? const [])
        .map((a) => a.toString().trim())
        .where((a) => a.isNotEmpty && !a.startsWith('shannavati.'))
        .toList();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: visual.backgroundColor,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              visual.icon,
              size: 28,
              color: visual.foregroundColor,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item['name']?.toString() ?? '',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: widget.accentColor,
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  dateLabel,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: scheme.secondary,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                if (displayAliases.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: displayAliases
                        .map((alias) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color:
                                    widget.accentColor.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: widget.accentColor
                                      .withValues(alpha: 0.15),
                                ),
                              ),
                              child: Text(
                                alias,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: widget.accentColor,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ))
                        .toList(),
                  ),
                ],
                if (item['description']?.toString().isNotEmpty ?? false)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      item['description'].toString(),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ),
              ],
            ),
          ),
          if (weekdayLabel.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Text(
                weekdayLabel,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: scheme.secondary,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
        ],
      ),
    );
  }
}

class YearEclipseView extends StatefulWidget {
  const YearEclipseView({
    required this.panchangService,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.yearType,
    super.key,
    this.jplKernelPath,
    this.initialEntries,
    this.initialYear,
  });

  final PanchangService panchangService;
  final double latitude;
  final double longitude;
  final String timezone;
  final CalendarYearType yearType;
  final String? jplKernelPath;

  /// Pre-sorted date→eclipse entries for screenshots.
  final List<MapEntry<String, dynamic>>? initialEntries;
  final int? initialYear;

  @override
  State<YearEclipseView> createState() => _YearEclipseViewState();
}

class _YearEclipseViewState extends State<YearEclipseView> {
  final Map<int, List<MapEntry<String, dynamic>>> _yearCache = {};
  late int _visibleYear;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _visibleYear = widget.initialYear ?? DateTime.now().year;
    final seed = widget.initialEntries;
    if (seed != null) {
      _yearCache[_visibleYear] = List<MapEntry<String, dynamic>>.from(seed);
    } else {
      unawaited(_primeYear(_visibleYear));
    }
  }

  Future<void> _primeYear(int year, {bool force = false}) async {
    if (force) {
      _yearCache.remove(year);
      await viewCacheStore.delete('eclipses', year.toString());
    } else if (_yearCache.containsKey(year)) {
      setState(() {});
      return;
    }

    final cached = await viewCacheStore.readMap('eclipses', year.toString());
    if (cached != null && mounted) {
      final entries = cached.entries.toList()
        ..sort((a, b) =>
            _parseDisplayDate(a.key).compareTo(_parseDisplayDate(b.key)));
      setState(() {
        _yearCache[year] = entries;
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final data = await PanchangService.computeTask<Map<String, dynamic>>(
        'eclipses',
        {
          'startYear': year,
          'endYear': year,
          'latitude': widget.latitude,
          'longitude': widget.longitude,
          'timezone': widget.timezone,
        },
        widget.jplKernelPath,
      );

      final entries = data.entries.toList()
        ..sort((a, b) =>
            _parseDisplayDate(a.key).compareTo(_parseDisplayDate(b.key)));

      await viewCacheStore.writeJson('eclipses', year.toString(), data);

      if (mounted) {
        setState(() {
          _yearCache[year] = entries;
          _isLoading = false;
        });
      }
    } on Object catch (e) {
      print('Error calculating eclipses: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final eclipses = _yearCache[_visibleYear] ?? [];
    final scheme = Theme.of(context).colorScheme;

    return ColoredBox(
      color: scheme.surfaceContainerLowest,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous year',
                      onPressed: () {
                        setState(() {
                          _visibleYear -= 1;
                        });
                        unawaited(_primeYear(_visibleYear));
                      },
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _visibleYear.toString(),
                            maxLines: 1,
                            softWrap: false,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: scheme.primary,
                                ),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next year',
                      onPressed: () {
                        setState(() {
                          _visibleYear += 1;
                        });
                        unawaited(_primeYear(_visibleYear));
                      },
                      icon: const Icon(Icons.arrow_forward_rounded),
                    ),
                    IconButton(
                      tooltip: 'Refresh',
                      onPressed: _isLoading
                          ? null
                          : () => _primeYear(_visibleYear, force: true),
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _sectionHero(
                  context,
                  title: 'Eclipses',
                  subtitle: _isLoading
                      ? 'Searching for eclipses...'
                      : '${eclipses.length} Eclipses in $_visibleYear',
                  icon: Icons.dark_mode_rounded,
                  color: scheme.onSurface,
                  yearLabel: _yearLabel(_visibleYear),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Calculating Eclipses...'),
                      ],
                    ),
                  )
                : eclipses.isEmpty
                    ? Center(
                        child: Text(
                          'No visible eclipses found',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                        itemCount: eclipses.length + 1,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          if (index == eclipses.length) {
                            return _buildEclipseGuidanceNote(context);
                          }
                          final item = eclipses[index];
                          return _eclipseCard(context, item.key,
                              item.value as Map<String, dynamic>);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEclipseGuidanceNote(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, color: scheme.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Eclipse Sutak and Ritual Boundaries',
                  softWrap: true,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'The timings shown on each eclipse card are event-specific. Sutak is derived from local prahara boundaries, not from a fixed 9-hour or 12-hour shortcut. Solar eclipses use a four-prahara strict Sutak rule and lunar eclipses use a three-prahara strict Sutak rule, both anchored to the actual local ritual visibility window.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.5,
                ),
          ),
          const SizedBox(height: 12),
          _bulletPoint(context,
              'Relaxed Sutak begins one prahara before the locally visible ritual start. The app shows both strict and relaxed windows when they are valid for that event.'),
          _bulletPoint(context,
              'Penumbral-only lunar events and very short visible windows are excluded from this screen, because they do not qualify for the stricter ritual visibility path.'),
          _bulletPoint(context,
              'Grast Uday means the eclipse is already in progress at sunrise. Grast Ast means it is still in progress at sunset. These cases carry special eating and post-eclipse instructions, which are shown on each eclipse card.'),
          const SizedBox(height: 12),
          Text(
            '1. Strict Eclipse Sutak',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 4),
          _bulletPoint(context,
              'Strict fasting follows the exact computed Sutak start shown for that eclipse. It is not always a simple 9-hour or 12-hour block.'),
          _bulletPoint(context,
              'Traditional practice avoids cooking and eating through the strict Sutak and eclipse interval.'),
          _bulletPoint(context,
              'People typically stay indoors, avoid sleeping, and spend the time in japa, prayer, or quiet observance.'),
          _bulletPoint(context,
              'After eclipse release, snana and fresh food preparation begin from the post-eclipse timing shown on the card.'),
          const SizedBox(height: 12),
          Text(
            '2. Relaxed Eclipse Sutak',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 4),
          _bulletPoint(context,
              'Relaxed observance follows the computed relaxed Sutak window shown on the card, mainly for health-first and household-practical use.'),
          _bulletPoint(context,
              'Light food, water, and essential cooking can continue where strict fasting is not practical.'),
          _bulletPoint(context,
              'Daily work and household routines may continue, while still avoiding unnecessary exposure and keeping the period prayerful.'),
          _bulletPoint(context,
              'Post-eclipse cleansing is still recommended, but the exact ritual response depends on whether the event is ordinary, Grast Uday, or Grast Ast.'),
        ],
      ),
    );
  }

  Widget _bulletPoint(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('• ',
                style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.bold)),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
          ],
        ),
      );

  String _yearLabel(int gregorianYear) {
    // Year-only navigator has no Amānta context. Use mid-year civil month so
    // labels track the post-Chaitra Chaitradi year that covers most of the
    // Gregorian year (not January's pre-Chaitra year via static April cutoff).
    final era = CivilCalendarService.eraYearsPreferringHinduCalendar(
      null,
      civilYear: gregorianYear,
      civilMonth: 6,
      // Mid-year is still pre-Kartika, so Gujarati is typically VS−1.
      amantaIndexFallback: 2,
    );
    return switch (widget.yearType) {
      CalendarYearType.vikramSamvat =>
        CivilCalendarService.yearLabelForType('vikram', era),
      CalendarYearType.gujaratiSamvat =>
        CivilCalendarService.yearLabelForType('gujarati', era),
      CalendarYearType.sakaSamvat =>
        CivilCalendarService.yearLabelForType('saka', era),
      CalendarYearType.kaliSamvat =>
        CivilCalendarService.yearLabelForType('kali', era),
    };
  }

  Widget _eclipseCard(
    BuildContext context,
    String dateKey,
    Map<String, dynamic> item,
  ) {
    final type = item['type']?.toString() ?? 'Eclipse';
    final visibility =
        item['visibility_window'] as Map<String, dynamic>? ?? const {};
    final sutak = item['sutak'] as Map<String, dynamic>? ?? const {};
    final literalVisibility =
        item['literally_visible'] as Map<String, dynamic>? ?? const {};
    final horizonEvents =
        item['horizon_events'] as Map<String, dynamic>? ?? const {};
    final ritual = item['ritual'] as Map<String, dynamic>? ?? const {};
    final punyaKaal = item['punya_kaal'] as Map<String, dynamic>? ?? const {};
    final ritualBoundary =
        item['ritual_boundary'] as Map<String, dynamic>? ?? const {};
    final postEclipseRitual =
        item['post_eclipse_ritual'] as Map<String, dynamic>? ?? const {};
    final weekdayLabel = _weekdayForDisplayDate(dateKey);
    final ritualDurationSeconds =
        (ritual['duration_seconds'] as num?)?.toDouble();

    final isSolar = type.toLowerCase().contains('solar');

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1A1A2E),
            Color(0xFF16213E),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            Positioned(
              right: -30,
              top: -30,
              child: Icon(
                isSolar ? Icons.wb_sunny_rounded : Icons.brightness_2_rounded,
                size: 140,
                color: Colors.white.withValues(alpha: 0.04),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isSolar
                              ? Icons.wb_sunny_rounded
                              : Icons.brightness_2_rounded,
                          color: isSolar
                              ? Colors.orangeAccent
                              : Colors.lightBlueAccent,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              type,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                  ),
                            ),
                            Text(
                              '$dateKey · $weekdayLabel',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _eclipseGridItem(context, 'Visibility',
                            '${_formatEclipseTime(visibility['start']?.toString())}\n- ${_formatEclipseTime(visibility['end']?.toString())}'),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _eclipseGridItem(context, 'Duration',
                            _formatDuration(item['durations']?.toString())),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _eclipseGridItem(
                            context,
                            'Sutak Period',
                            sutak['applicable'] == true
                                ? '${_formatEclipseTime(sutak['start']?.toString())} - ${_formatEclipseTime(sutak['end']?.toString())}'
                                : 'Not applicable'),
                      ),
                      IconButton(
                        icon: const Icon(Icons.info_outline_rounded,
                            color: Colors.white70),
                        onPressed: () => _showSutakGuidelines(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _eclipseSection(
                    context,
                    icon: Icons.spa_rounded,
                    title: 'Ritual Layer',
                    accent: Colors.amberAccent,
                    children: [
                      _eclipseTimelineGrid(context, [
                        _EclipseMetric(
                          'Sparsha',
                          _formatEclipseTime(
                            (ritual['sparsha']
                                    as Map<String, dynamic>?)?['time']
                                ?.toString(),
                          ),
                        ),
                        _EclipseMetric(
                          'Madhya',
                          _formatEclipseTime(
                            (ritual['madhya'] as Map<String, dynamic>?)?['time']
                                ?.toString(),
                          ),
                        ),
                        _EclipseMetric(
                          'Moksha',
                          _formatEclipseTime(
                            (ritual['moksha'] as Map<String, dynamic>?)?['time']
                                ?.toString(),
                          ),
                        ),
                        _EclipseMetric(
                          'Duration',
                          _formatSecondsDuration(ritualDurationSeconds),
                        ),
                        _EclipseMetric(
                          'Standard Sutak',
                          _formatTimeRange(
                            (ritual['sutak'] as Map<String, dynamic>?)?['start']
                                ?.toString(),
                            (ritual['sutak'] as Map<String, dynamic>?)?['end']
                                ?.toString(),
                          ),
                        ),
                        _EclipseMetric(
                          'Relaxed Sutak',
                          _formatTimeRange(
                            (ritual['relaxed_sutak']
                                    as Map<String, dynamic>?)?['start']
                                ?.toString(),
                            (ritual['relaxed_sutak']
                                    as Map<String, dynamic>?)?['end']
                                ?.toString(),
                          ),
                        ),
                      ]),
                      if (((ritual['sutak']
                                  as Map<String, dynamic>?)?['end_scope'] ??
                              '')
                          .toString()
                          .isNotEmpty)
                        _eclipseNote(
                          context,
                          (ritual['sutak'] as Map<String, dynamic>)['end_scope']
                              .toString(),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _eclipseSection(
                    context,
                    icon: Icons.visibility_rounded,
                    title: 'Literal Sky Visibility',
                    accent: Colors.lightBlueAccent,
                    children: [
                      _eclipseTimelineGrid(context, [
                        _EclipseMetric(
                          'Window',
                          _formatTimeRange(
                            (literalVisibility['window']
                                    as Map<String, dynamic>?)?['start']
                                ?.toString(),
                            (literalVisibility['window']
                                    as Map<String, dynamic>?)?['end']
                                ?.toString(),
                          ),
                        ),
                        _EclipseMetric(
                          'Duration',
                          _formatSecondsDuration(
                            literalVisibility['duration_seconds'],
                          ),
                        ),
                        _EclipseMetric(
                          'Above Horizon',
                          literalVisibility['above_local_horizon'] == true
                              ? 'Yes'
                              : 'No',
                        ),
                        _EclipseMetric(
                          'Unaided-eye Potential',
                          literalVisibility[
                                      'potentially_visible_to_unaided_eye'] ==
                                  true
                              ? 'Yes'
                              : 'No',
                        ),
                      ]),
                      if ((literalVisibility['meaning'] ?? '')
                          .toString()
                          .isNotEmpty)
                        _eclipseNote(
                            context, literalVisibility['meaning'].toString()),
                    ],
                  ),
                  if (horizonEvents.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    _eclipseSection(
                      context,
                      icon: Icons.landscape_rounded,
                      title: 'Rise and Set Events',
                      accent: Colors.orangeAccent,
                      children: [
                        _eclipseTimelineGrid(context, [
                          _EclipseMetric(
                            'Kind',
                            horizonEvents['eclipse_kind']?.toString() ?? type,
                          ),
                          _EclipseMetric(
                            'Rise/set Through Eclipse',
                            horizonEvents['has_rise_or_set_through_eclipse'] ==
                                    true
                                ? 'Yes'
                                : 'No',
                          ),
                          if ((horizonEvents['moonrise'] ?? '')
                              .toString()
                              .isNotEmpty)
                            _EclipseMetric(
                              'Moonrise',
                              _formatEclipseEventTime(
                                  horizonEvents['moonrise']),
                            ),
                          if ((horizonEvents['moonset'] ?? '')
                              .toString()
                              .isNotEmpty)
                            _EclipseMetric(
                              'Moonset',
                              _formatEclipseEventTime(horizonEvents['moonset']),
                            ),
                          if ((horizonEvents['sunrise'] ?? '')
                              .toString()
                              .isNotEmpty)
                            _EclipseMetric(
                              'Sunrise',
                              _formatEclipseEventTime(horizonEvents['sunrise']),
                            ),
                          if ((horizonEvents['sunset'] ?? '')
                              .toString()
                              .isNotEmpty)
                            _EclipseMetric(
                              'Sunset',
                              _formatEclipseEventTime(horizonEvents['sunset']),
                            ),
                        ]),
                        if (_hasAnySpecialEclipseFlag(
                            ritualBoundary, horizonEvents))
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              if (ritualBoundary['grast_uday'] == true ||
                                  horizonEvents['grast_uday'] == true)
                                _eclipseMiniBadge(
                                    context, 'Grast Uday', 'True'),
                              if (ritualBoundary['grast_ast'] == true ||
                                  horizonEvents['grast_ast'] == true)
                                _eclipseMiniBadge(context, 'Grast Ast', 'True'),
                              if (ritualBoundary['is_chudamani_yoga'] == true)
                                _eclipseMiniBadge(
                                    context, 'Chudamani Yoga', 'True'),
                            ],
                          ),
                        if ((ritualBoundary['scriptural_instructions'] ?? '')
                            .toString()
                            .isNotEmpty)
                          _eclipseNote(
                            context,
                            ritualBoundary['scriptural_instructions']
                                .toString(),
                          ),
                      ],
                    ),
                  ],
                  if (punyaKaal['applicable'] == true) ...[
                    const SizedBox(height: 20),
                    _eclipseSection(
                      context,
                      icon: Icons.auto_awesome_rounded,
                      title: 'Punya Kaal',
                      accent: Colors.greenAccent,
                      children: [
                        _eclipseTimelineGrid(context, [
                          _EclipseMetric(
                            'Window',
                            _formatTimeRange(
                              punyaKaal['start']?.toString(),
                              punyaKaal['end']?.toString(),
                            ),
                          ),
                          _EclipseMetric(
                            'Rule',
                            _humanizeEclipseKey(
                              punyaKaal['rule_key']?.toString() ??
                                  'punya_while_locally_visible',
                            ),
                          ),
                        ]),
                        if ((punyaKaal['note'] ?? '').toString().isNotEmpty)
                          _eclipseNote(context, punyaKaal['note'].toString()),
                      ],
                    ),
                  ],
                  if (postEclipseRitual['applicable'] == true) ...[
                    const SizedBox(height: 20),
                    _eclipseSection(
                      context,
                      icon: Icons.water_drop_rounded,
                      title: 'Post-Eclipse Ritual',
                      accent: Colors.cyanAccent,
                      children: [
                        _eclipseTimelineGrid(context, [
                          _EclipseMetric(
                            'Snana',
                            postEclipseRitual['snana_required'] == true
                                ? 'Required'
                                : 'Not required',
                          ),
                          _EclipseMetric(
                            'Fresh Food',
                            postEclipseRitual['fresh_food_after_eclipse'] ==
                                    true
                                ? 'After release'
                                : 'Not applicable',
                          ),
                          _EclipseMetric(
                            'Snana/Homa After',
                            _formatEclipseTime(
                              postEclipseRitual['snana_homa_after']?.toString(),
                            ),
                          ),
                          _EclipseMetric(
                            'Food Allowed After',
                            _formatEclipseTime(
                              postEclipseRitual['food_allowed_after']
                                  ?.toString(),
                            ),
                          ),
                        ]),
                        if ((postEclipseRitual[
                                    'ritual_completion_requirement'] ??
                                '')
                            .toString()
                            .isNotEmpty)
                          _eclipseNote(
                            context,
                            postEclipseRitual['ritual_completion_requirement']
                                .toString(),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatEclipseTime(String? raw) {
    if (raw == null || raw.isEmpty || raw == 'null') return 'N/A';
    try {
      final parts = raw.split(' ');
      if (parts.length >= 3) {
        final date = parts[0];
        final timeParts = parts[1].split(':');
        final ampm = parts[2];

        var cleanDate = date.substring(0, 5);
        final dateParts = date.split('/');
        if (dateParts.length >= 2) {
          final day = int.tryParse(dateParts[0]) ?? 1;
          final monthIdx = int.tryParse(dateParts[1]) ?? 1;
          const months = [
            'Jan',
            'Feb',
            'Mar',
            'Apr',
            'May',
            'Jun',
            'Jul',
            'Aug',
            'Sep',
            'Oct',
            'Nov',
            'Dec'
          ];
          if (monthIdx >= 1 && monthIdx <= 12) {
            cleanDate = '$day ${months[monthIdx - 1]}';
          }
        }

        final cleanTime = '${timeParts[0]}:${timeParts[1]} $ampm';
        return '$cleanDate, $cleanTime';
      }
    } on Object catch (_) {}
    return raw;
  }

  String _formatEclipseEventTime(Object? raw) {
    if (raw == null) return 'N/A';
    if (raw is Map) {
      final time = raw['time']?.toString();
      if (time != null && time.isNotEmpty) {
        return _formatEclipseTime(time);
      }
      final role = raw['role']?.toString();
      final type = raw['type']?.toString();
      if (role != null || type != null) {
        return _humanizeEclipseKey(role ?? type ?? '');
      }
      return 'N/A';
    }
    return _formatEclipseTime(raw.toString());
  }

  String _humanizeEclipseKey(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == 'null') return 'N/A';

    const known = {
      'punya_while_locally_visible': 'While locally visible',
      'punya_from_grast_udaya_to_visible_end':
          'From grast udaya to visible end',
      'punya_from_grastasta_visible_start_to_sunset':
          'From visible start to grast ast',
      'astronomical_moksha': 'Astronomical moksha',
      'snana_after_moksha_then_fresh_food':
          'Bathe after moksha, then take fresh food',
      'ordinary_visible_eclipse': 'Ordinary visible eclipse',
      'grast_uday': 'Grast Uday',
      'grast_ast': 'Grast Ast',
      'moonrise': 'Moonrise',
      'moonset': 'Moonset',
      'sunrise': 'Sunrise',
      'sunset': 'Sunset',
    };
    final exact = known[trimmed];
    if (exact != null) return exact;

    final words = trimmed
        .replaceAll(RegExp('[_-]+'), ' ')
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return trimmed;
    return words
        .map((word) => word.length == 1
            ? word.toUpperCase()
            : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}')
        .join(' ');
  }

  String _formatTimeRange(String? start, String? end) {
    final formattedStart = _formatEclipseTime(start);
    final formattedEnd = _formatEclipseTime(end);
    if (formattedStart == 'N/A' && formattedEnd == 'N/A') {
      return 'N/A';
    }
    return '$formattedStart → $formattedEnd';
  }

  String _formatSecondsDuration(Object? raw) {
    final seconds = raw is num ? raw.toDouble() : double.tryParse('$raw');
    if (seconds == null || seconds <= 0) {
      return 'N/A';
    }
    final totalMinutes = (seconds / 60).round();
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (hours > 0 && minutes > 0) {
      return '${hours}h ${minutes}m';
    }
    if (hours > 0) {
      return '${hours}h';
    }
    return '${minutes}m';
  }

  String _formatDuration(String? raw) {
    if (raw == null || raw.isEmpty || raw == 'null') return 'N/A';
    try {
      final parts = raw.split(' ');
      final cleanParts = parts.map((p) {
        if (p.endsWith('s')) {
          final sVal = double.tryParse(p.replaceAll('s', '')) ?? 0.0;
          return '${sVal.toInt()}s';
        }
        return p;
      }).toList();
      return cleanParts.join(' ');
    } on Object catch (_) {}
    return raw;
  }

  void _showSutakGuidelines(BuildContext context) {
    unawaited(showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Sutak Guidelines',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sutak on this screen is calculated from local prahara boundaries and local ritual visibility. Solar eclipses use a four-prahara strict Sutak rule, lunar eclipses use a three-prahara strict Sutak rule, and relaxed Sutak begins one prahara before the local ritual start.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    _sutakPoint(context, 'Dynamic by Location',
                        'The app does not assume a fixed 9-hour or 12-hour blanket rule. Each eclipse window is computed from its local visible start and the surrounding prahara boundaries.'),
                    _sutakPoint(context, 'Boundary Cases',
                        'Grast Uday and Grast Ast eclipses carry special instructions. The exact ritual note is shown on each eclipse card.'),
                    _sutakPoint(context, 'Filtered Events',
                        'Penumbral-only lunar events and very short locally visible windows are rejected from the ritual list.'),
                    const SizedBox(height: 24),
                    Text('1. Strict Eclipse Sutak',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Colors.orange)),
                    const SizedBox(height: 8),
                    _sutakPoint(context, 'Total Fasting',
                        'Observe the strict Sutak start and end exactly as shown for that eclipse.'),
                    _sutakPoint(context, 'No Cooking',
                        'Traditional observance avoids cooking and eating through the strict Sutak and eclipse interval.'),
                    _sutakPoint(context, 'Isolation',
                        'People stay indoors, avoid sleeping, and spend the time chanting, praying, or meditating.'),
                    _sutakPoint(context, 'Strict Post-Eclipse Cleaning',
                        'Snana and fresh food preparation begin from the post-eclipse timing shown for that event.'),
                    const SizedBox(height: 24),
                    Text('2. Relaxed Eclipse Sutak (Modern/Health-First)',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Colors.lightBlueAccent)),
                    const SizedBox(height: 8),
                    _sutakPoint(context, 'Exemptions for Vulnerable Groups',
                        'Children, the elderly, sick individuals, and pregnant women are not expected to follow the strict fasting version.'),
                    _sutakPoint(context, 'Tulsi Leaf Protection',
                        'Tulsi protection and simple household purification are common relaxed observance practices.'),
                    _sutakPoint(context, 'Indoor Routine',
                        'Essential work and household tasks can continue while keeping the period calm and restrained.'),
                    _sutakPoint(context, 'Mental Devotion',
                        'Mental prayer and quiet observance replace elaborate ritual handling during the eclipse.'),
                    const SizedBox(height: 24),
                    Text('Pregnancy Rules',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    _sutakPoint(context, 'Strict',
                        'Pregnant women must sit still, avoid sharp objects, and not look outside.'),
                    _sutakPoint(context, 'Relaxed',
                        'Pregnant women stay indoors out of direct sunlight but move around comfortably and eat/hydrate normally.'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ));
  }

  Widget _sutakPoint(BuildContext context, String title, String description) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: RichText(
          text: TextSpan(
            style: Theme.of(context).textTheme.bodyMedium,
            children: [
              TextSpan(
                  text: '• $title: ',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              TextSpan(text: description),
            ],
          ),
        ),
      );

  bool _hasAnySpecialEclipseFlag(
    Map<String, dynamic> ritualBoundary,
    Map<String, dynamic> horizonEvents,
  ) =>
      ritualBoundary['grast_uday'] == true ||
      ritualBoundary['grast_ast'] == true ||
      ritualBoundary['is_chudamani_yoga'] == true ||
      horizonEvents['grast_uday'] == true ||
      horizonEvents['grast_ast'] == true;

  Widget _eclipseSection(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Color accent,
    required List<Widget> children,
  }) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 17, color: accent.withValues(alpha: 0.9)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    softWrap: true,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      );

  Widget _eclipseTimelineGrid(
    BuildContext context,
    List<_EclipseMetric> metrics,
  ) {
    final visibleMetrics = metrics
        .where((metric) => metric.value.isNotEmpty && metric.value != 'N/A')
        .toList();
    if (visibleMetrics.isEmpty) {
      return Text(
        'Not applicable',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.white70,
              fontWeight: FontWeight.w600,
            ),
      );
    }
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: visibleMetrics
          .map(
            (metric) => _eclipseMiniBadge(
              context,
              metric.label,
              metric.value,
            ),
          )
          .toList(),
    );
  }

  Widget _eclipseNote(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.88),
                height: 1.42,
              ),
        ),
      );

  Widget _eclipseMiniBadge(BuildContext context, String label, String value) {
    final maxW = (MediaQuery.sizeOf(context).width - 80).clamp(120.0, 280.0);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxW),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              softWrap: true,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              softWrap: true,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _eclipseGridItem(BuildContext context, String label, String value) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.white54,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      );

  DateTime _parseDisplayDate(String dateKey) {
    final parts = dateKey.split('/');
    if (parts.length != 3) {
      return DateTime(_visibleYear);
    }
    return DateTime(
      int.parse(parts[2]),
      int.parse(parts[1]),
      int.parse(parts[0]),
    );
  }

  String _weekdayForDisplayDate(String dateKey) {
    final date = _parseDisplayDate(dateKey);
    return const [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ][date.weekday - 1];
  }
}

class MonthCalendarView extends StatefulWidget {
  const MonthCalendarView({
    required this.panchangService,
    required this.latitude,
    required this.longitude,
    required this.monthType,
    required this.yearType,
    super.key,
    this.jplKernelPath,
    this.initialMonthPayload,
    this.initialVisibleMonth,
  });

  final PanchangService panchangService;
  final double latitude;
  final double longitude;
  final CalendarMonthType monthType;
  final CalendarYearType yearType;
  final String? jplKernelPath;

  /// Precomputed month payload for screenshots / offline. Accepts either the
  /// live shape `{YYYY-MM: {YYYY-MM-DD: entry}}` or the tree fixture shape
  /// `{calendar: {YYYY-MM-DD: entry}, ...}`.
  final Map<String, dynamic>? initialMonthPayload;

  /// When seeding from [initialMonthPayload], which month to show.
  final DateTime? initialVisibleMonth;

  @override
  State<MonthCalendarView> createState() => _MonthCalendarViewState();
}

class _MonthCalendarViewState extends State<MonthCalendarView> {
  static const List<String> _weekdayLabels = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  final Map<String, Map<String, dynamic>> _monthCache = {};
  late DateTime _visibleMonth;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final seed = widget.initialVisibleMonth ?? DateTime.now();
    _visibleMonth = DateTime(seed.year, seed.month);
    final payload = widget.initialMonthPayload;
    if (payload != null) {
      _monthCache[_monthKey(_visibleMonth)] = _normalizeMonthPayload(
        payload,
        _monthKey(_visibleMonth),
      );
    } else {
      unawaited(_primeMonth(_visibleMonth));
    }
  }

  /// Live worker returns `{YYYY-MM: days}`; tree fixtures use `{calendar: days}`.
  static Map<String, dynamic> _normalizeMonthPayload(
    Map<String, dynamic> payload,
    String monthKey,
  ) {
    if (payload[monthKey] is Map) {
      return {monthKey: Map<String, dynamic>.from(payload[monthKey] as Map)};
    }
    if (payload['calendar'] is Map) {
      return {
        monthKey: Map<String, dynamic>.from(payload['calendar'] as Map),
      };
    }
    return Map<String, dynamic>.from(payload);
  }

  Future<void> _primeMonth(DateTime month, {bool force = false}) async {
    final key = _monthKey(month);
    if (force) {
      _monthCache.remove(key);
      await viewCacheStore.delete('calendar_months_v4', key);
    } else if (_monthCache.containsKey(key)) {
      setState(() {});
      return;
    }

    final cached = await viewCacheStore.readMap('calendar_months_v4', key);
    if (cached != null && mounted) {
      setState(() {
        _monthCache[key] = _normalizeMonthPayload(cached, key);
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final computed = await PanchangService.computeTask<Map<String, dynamic>>(
        'month',
        {
          'year': month.year,
          'month': month.month,
          'latitude': widget.latitude,
          'longitude': widget.longitude,
        },
        widget.jplKernelPath,
      );

      await viewCacheStore.writeJson('calendar_months_v4', key, computed);

      if (mounted) {
        setState(() {
          _monthCache[key] = _normalizeMonthPayload(computed, key);
          _isLoading = false;
        });
      }
    } on Object catch (e) {
      print('Error calculating month calendar: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _pickMonthYear() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _visibleMonth,
      firstDate: DateTime(1849),
      lastDate: DateTime(2150),
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Jump to Month & Year',
    );
    if (picked != null) {
      setState(() {
        _visibleMonth = DateTime(picked.year, picked.month);
      });
      unawaited(_primeMonth(_visibleMonth));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final monthTitle = DateFormat('MMMM yyyy').format(_visibleMonth);
    final monthKey = _monthKey(_visibleMonth);
    final monthPayload = _monthCache[monthKey] ?? {};
    final monthData = (monthPayload[monthKey] ?? monthPayload['calendar'])
            as Map<String, dynamic>? ??
        {};

    // Standard calendar grid logic
    final firstDayOfMonth =
        DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final lastDayOfMonth =
        DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0);
    final prefixDays = firstDayOfMonth.weekday % 7;
    final totalCells = prefixDays + lastDayOfMonth.day;
    final rows = (totalCells / 7).ceil();

    return ColoredBox(
      color: scheme.surfaceContainerLowest,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    _navButton(Icons.arrow_back_rounded, () {
                      setState(() {
                        _visibleMonth = DateTime(
                            _visibleMonth.year, _visibleMonth.month - 1);
                      });
                      unawaited(_primeMonth(_visibleMonth));
                    }),
                    Expanded(
                      child: InkWell(
                        onTap: _pickMonthYear,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    monthTitle,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: scheme.primary,
                                        ),
                                  ),
                                ),
                              ),
                              Icon(Icons.arrow_drop_down_rounded,
                                  color: scheme.primary),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh',
                      onPressed: _isLoading
                          ? null
                          : () => _primeMonth(_visibleMonth, force: true),
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                    _navButton(Icons.arrow_forward_rounded, () {
                      setState(() {
                        _visibleMonth = DateTime(
                            _visibleMonth.year, _visibleMonth.month + 1);
                      });
                      unawaited(_primeMonth(_visibleMonth));
                    }),
                  ],
                ),
                const SizedBox(height: 12),
                _sectionHero(
                  context,
                  title: monthTitle,
                  subtitle:
                      '${monthData.length} computed days cached for quick revisit',
                  icon: Icons.calendar_month_rounded,
                  color: scheme.primary,
                  yearLabel: _yearLabelForMonth(_visibleMonth, monthData),
                ),
              ],
            ),
          ),
          // Weekday Header Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: _weekdayLabels
                  .map((label) => Expanded(
                        child: Center(
                          child: Text(
                            label,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: scheme.outline,
                                  letterSpacing: 0.5,
                                ),
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
                    gridDelegate: (() {
                      final scale =
                          MediaQuery.textScalerOf(context).scale(14) / 14;
                      return SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        // Taller cells when text is enlarged so day+tithi fit.
                        childAspectRatio: (0.72 / scale).clamp(0.42, 0.72),
                      );
                    })(),
                    itemCount: rows * 7,
                    itemBuilder: (context, index) {
                      final dayNumber = index - prefixDays + 1;
                      if (dayNumber <= 0 || dayNumber > lastDayOfMonth.day) {
                        return const SizedBox.shrink();
                      }

                      final date = DateTime(
                          _visibleMonth.year, _visibleMonth.month, dayNumber);
                      final entry =
                          monthData[_isoDate(date)] as Map<String, dynamic>?;

                      return _calendarCell(context, date, entry);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _calendarCell(
      BuildContext context, DateTime date, Map<String, dynamic>? entry) {
    final scheme = Theme.of(context).colorScheme;
    final isToday = _isToday(date);
    final hasEntry = entry != null;

    return InkWell(
      onTap: !hasEntry ? null : () => _showDayDetails(context, date, entry),
      borderRadius: BorderRadius.circular(16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isToday ? scheme.primaryContainer : scheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isToday
                ? scheme.primary
                : scheme.outlineVariant.withValues(alpha: 0.4),
            width: isToday ? 2 : 1,
          ),
          boxShadow: isToday
              ? [
                  BoxShadow(
                      color: scheme.primary.withValues(alpha: 0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2))
                ]
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 4, 2, 4),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  date.day.toString(),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: isToday
                            ? scheme.onPrimaryContainer
                            : scheme.onSurface,
                      ),
                ),
              ),
              if (hasEntry)
                Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: _buildTithiBadge(context, entry),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTithiBadge(BuildContext context, Map<String, dynamic> entry) {
    final tithi = entry['tithi'] as Map<String, dynamic>? ?? {};
    return TithiBadge(
      name: tithi['name']?.toString() ?? '',
      paksha: tithi['paksha']?.toString() ?? 'Shukla',
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  void _showDayDetails(
      BuildContext context, DateTime date, Map<String, dynamic> entry) {
    _showDayDetailsSheet(context, date, entry);
  }

  Widget _navButton(IconData icon, VoidCallback onTap) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: scheme.primary,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: scheme.onPrimary, size: 26),
      ),
    );
  }

  String _monthKey(DateTime month) =>
      '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}';

  String _isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  void _showDayDetailsSheet(
    BuildContext context,
    DateTime date,
    Map<String, dynamic> entry,
  ) {
    unawaited(showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.88,
        minChildSize: 0.6,
        maxChildSize: 0.96,
        expand: false,
        builder: (context, scrollController) => DayDetailsSheet(
          date: date,
          entry: entry,
          scrollController: scrollController,
          monthType: widget.monthType,
          yearType: widget.yearType,
          latitude: widget.latitude,
          longitude: widget.longitude,
          jplKernelPath: widget.jplKernelPath,
        ),
      ),
    ));
  }

  String _yearLabelForMonth(DateTime month, Map<String, dynamic> monthData) {
    // Prefer Amānta-resolved era years from any day cell (panchang-core 11.0.0).
    // Mid-month sample tracks the dominant lunar month of the civil month.
    Map<String, dynamic>? hinduCalendar;
    final midKey =
        '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}-15';
    final midEntry = monthData[midKey] as Map<String, dynamic>?;
    if (midEntry != null) {
      hinduCalendar = midEntry['hindu_calendar'] as Map<String, dynamic>?;
    }
    if (hinduCalendar == null || hinduCalendar['Vikram_Samvat'] == null) {
      for (final value in monthData.values) {
        final data = value as Map<String, dynamic>;
        final hc = data['hindu_calendar'] as Map<String, dynamic>? ?? const {};
        if (hc['Vikram_Samvat'] != null) {
          hinduCalendar = hc;
          break;
        }
        if (hinduCalendar == null && hc.isNotEmpty) {
          hinduCalendar = hc;
        }
      }
    }
    final era = CivilCalendarService.eraYearsPreferringHinduCalendar(
      hinduCalendar,
      civilYear: month.year,
      civilMonth: month.month,
    );
    return switch (widget.yearType) {
      CalendarYearType.vikramSamvat =>
        CivilCalendarService.yearLabelForType('vikram', era),
      CalendarYearType.gujaratiSamvat =>
        CivilCalendarService.yearLabelForType('gujarati', era),
      CalendarYearType.sakaSamvat =>
        CivilCalendarService.yearLabelForType('saka', era),
      CalendarYearType.kaliSamvat =>
        CivilCalendarService.yearLabelForType('kali', era),
    };
  }
}

class DayDetailsSheet extends StatefulWidget {
  const DayDetailsSheet({
    required this.date,
    required this.entry,
    required this.scrollController,
    required this.monthType,
    required this.yearType,
    required this.latitude,
    required this.longitude,
    this.jplKernelPath,
    this.loadHighPrecision = true,
    super.key,
  });

  final DateTime date;
  final Map<String, dynamic> entry;
  final ScrollController scrollController;
  final CalendarMonthType monthType;
  final CalendarYearType yearType;
  final double latitude;
  final double longitude;
  final String? jplKernelPath;

  /// When false, skip the isolate refresh (fixture screenshots).
  final bool loadHighPrecision;

  @override
  State<DayDetailsSheet> createState() => DayDetailsSheetState();
}

class DayDetailsSheetState extends State<DayDetailsSheet> {
  late Map<String, dynamic> _currentEntry;
  bool _isHighPrecisionLoading = false;
  int _selectedTab = 0;
  final List<String> _tabs = [
    'Day',
    'Muhurt',
    'Choghadiya',
    'Hora',
    'Lagna',
    'Panchak'
  ];

  @override
  void initState() {
    super.initState();
    _currentEntry = widget.entry;
    if (widget.loadHighPrecision) {
      unawaited(_loadHighPrecisionData());
    }
  }

  static List<Map<String, dynamic>> _extractObservanceList(
    Map<String, dynamic>? source,
    String key,
  ) {
    if (source == null) return const <Map<String, dynamic>>[];
    final raw = source[key];
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().toList();
    }
    return const <Map<String, dynamic>>[];
  }

  static List<Map<String, dynamic>> _resolveObservances(
    String key,
    Map<String, dynamic> current,
    Map<String, dynamic> fullData,
    Map<String, dynamic> initial,
  ) {
    final cur = _extractObservanceList(current, key);
    if (cur.isNotEmpty) return cur;
    final init = _extractObservanceList(initial, key);
    if (init.isNotEmpty) return init;
    final full = _extractObservanceList(fullData, key);
    if (full.isNotEmpty) return full;
    return const <Map<String, dynamic>>[];
  }

  Future<Map<String, dynamic>> _reloadAlmanac() async {
    final fullData = await PanchangService.computeTask<Map<String, dynamic>>(
      'detail',
      {
        'date': _detailRequestDateTime(widget.date).toIso8601String(),
        'latitude': widget.latitude,
        'longitude': widget.longitude,
      },
      widget.jplKernelPath,
    );
    if (!mounted) return fullData;
    setState(() {
      final resolvedFestivals = _resolveObservances(
          'festivals', _currentEntry, fullData, widget.entry);
      final resolvedVrats =
          _resolveObservances('vrats', _currentEntry, fullData, widget.entry);
      final resolvedEclipses = _resolveObservances(
          'eclipses', _currentEntry, fullData, widget.entry);

      _currentEntry = {
        ..._currentEntry,
        ...fullData,
        'festivals': resolvedFestivals,
        'vrats': resolvedVrats,
        'eclipses': resolvedEclipses,
        'is_festival': resolvedFestivals.isNotEmpty,
        'is_vrat': resolvedVrats.isNotEmpty,
        'is_eclipse': resolvedEclipses.isNotEmpty,
      };
    });
    return _currentEntry;
  }

  Future<void> _loadHighPrecisionData() async {
    setState(() {
      _isHighPrecisionLoading = true;
    });

    try {
      final fullData = await PanchangService.computeTask<Map<String, dynamic>>(
        'detail',
        {
          'date': _detailRequestDateTime(widget.date).toIso8601String(),
          'latitude': widget.latitude,
          'longitude': widget.longitude,
        },
        widget.jplKernelPath,
      );

      if (mounted) {
        setState(() {
          final resolvedFestivals = _resolveObservances(
              'festivals', _currentEntry, fullData, widget.entry);
          final resolvedVrats = _resolveObservances(
              'vrats', _currentEntry, fullData, widget.entry);
          final resolvedEclipses = _resolveObservances(
              'eclipses', _currentEntry, fullData, widget.entry);

          // Merge full data with existing entry (to preserve festivals/vrats/eclipses from calendar)
          _currentEntry = {
            ..._currentEntry,
            ...fullData,
            'festivals': resolvedFestivals,
            'vrats': resolvedVrats,
            'eclipses': resolvedEclipses,
            'is_festival': resolvedFestivals.isNotEmpty,
            'is_vrat': resolvedVrats.isNotEmpty,
            'is_eclipse': resolvedEclipses.isNotEmpty,
            'sun_sign': fullData['sun_sign'] ?? fullData['Sun_Sign'],
            'moon_sign': fullData['moon_sign'] ?? fullData['Moon_Sign'],
            'moon_sign_display':
                fullData['moon_sign_display'] ?? fullData['Moon_Sign_Display'],
            'moon_sign_segments': fullData['moon_sign_segments'] ??
                fullData['Moon_Sign_Segments'],
            'sunrise': fullData['sunrise'],
            'sunrise_iso': fullData['sunrise_iso'] ??
                fullData['Resolution_Context']?['sunrise_iso'],
            'sunset': fullData['sunset'],
            'sunset_iso': fullData['sunset_iso'] ??
                fullData['Resolution_Context']?['sunset_iso'],
            'moonrise': fullData['moonrise'],
            'moonset': fullData['moonset'],
            'moonrise_iso':
                fullData['moonrise_iso'] ?? fullData['Moonrise_ISO'],
            'moonset_iso': fullData['moonset_iso'] ?? fullData['Moonset_ISO'],
            'tithi_windows': fullData['Tithi_Windows'],
            'nakshatra_windows': fullData['Nakshatra_Windows'],
            'nakshatra_padas': fullData['Nakshatra_Padas'],
            'yoga_windows': fullData['Yoga_Windows'],
            'karana_windows': fullData['Karana_Windows'],
            'panchak_table': fullData['panchak_table'] ??
                fullData['Panchak_Table'] ??
                fullData['Panchaka_Rahita_Full_Day'],
            'Panchaka_Rahita_Full_Day': fullData['Panchaka_Rahita_Full_Day'] ??
                fullData['panchak_table'] ??
                fullData['Panchak_Table'],
          };
          _isHighPrecisionLoading = false;
        });
      }
    } on Object catch (e) {
      print('Error loading high precision data: $e');
      if (mounted) {
        setState(() {
          _isHighPrecisionLoading = false;
        });
      }
    }
  }

  /// Day-detail always loads the civil panchang day (midnight local), so
  /// Moon_Sign is sunrise-based and moon_sign_display can show dual till/from
  /// when the Moon changes rashi mid-day. Stamping wall-clock "now" onto other
  /// days incorrectly flipped the Moon sign after a transit.
  DateTime _detailRequestDateTime(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  @override
  Widget build(BuildContext context) {
    final entry = _currentEntry;
    final hinduCalendar =
        entry['hindu_calendar'] as Map<String, dynamic>? ?? const {};
    final tithi = entry['tithi'] as Map<String, dynamic>? ??
        (entry['Tithi'] as Map<String, dynamic>? ?? const {});
    final vara = entry['vara'] as Map<String, dynamic>? ??
        (entry['Vara'] as Map<String, dynamic>? ?? const {});
    final tithiDisplay =
        (entry['tithi_display'] as Map<String, dynamic>?) ?? const {};
    final festivals =
        (entry['festivals'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final vrats =
        (entry['vrats'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final eclipses =
        (entry['eclipses'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final scheme = Theme.of(context).colorScheme;
    final moonPhaseBadge = AstroSymbols.buildMoonPhaseBadge(
      context,
      tithi['index'] as int? ?? 0,
      size: 34,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 52,
            height: 6,
            decoration: BoxDecoration(
              color: scheme.onSurface.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: List.generate(_tabs.length, (index) {
                final isSelected = _selectedTab == index;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(_tabs[index]),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          _selectedTab = index;
                        });
                      }
                    },
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: _buildSelectedTabContent(
              context: context,
              entry: entry,
              tithi: tithi,
              vara: vara,
              moonPhaseBadge: moonPhaseBadge,
              hinduCalendar: hinduCalendar,
              tithiDisplay: tithiDisplay,
              festivals: festivals,
              vrats: vrats,
              eclipses: eclipses,
              scheme: scheme,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedTabContent({
    required BuildContext context,
    required Map<String, dynamic> entry,
    required Map<String, dynamic> tithi,
    required Map<String, dynamic> vara,
    required Widget moonPhaseBadge,
    required Map<String, dynamic> hinduCalendar,
    required Map<String, dynamic> tithiDisplay,
    required List<Map<String, dynamic>> festivals,
    required List<Map<String, dynamic>> vrats,
    required List<Map<String, dynamic>> eclipses,
    required ColorScheme scheme,
  }) {
    if (_selectedTab == 1) {
      final items =
          (entry['muhurta_table'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      return MuhurtaTableTab(items: items, title: 'Muhurt');
    } else if (_selectedTab == 2) {
      final items =
          (entry['choghadiya_table'] as List?)?.cast<Map<String, dynamic>>() ??
              [];
      return MuhurtaTableTab(items: items, title: 'Choghadiya');
    } else if (_selectedTab == 3) {
      final items =
          (entry['hora_table'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      return MuhurtaTableTab(items: items, title: 'Hora');
    } else if (_selectedTab == 4) {
      final items =
          (entry['lagna_table'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      return MuhurtaTableTab(items: items, title: 'Lagna');
    } else if (_selectedTab == 5) {
      final items =
          (entry['panchak_table'] as List?)?.cast<Map<String, dynamic>>() ??
              (entry['Panchak_Table'] as List?)?.cast<Map<String, dynamic>>() ??
              (entry['Panchaka_Rahita_Full_Day'] as List?)
                  ?.cast<Map<String, dynamic>>() ??
              [];
      return MuhurtaTableTab(items: items, title: 'Panchak');
    }

    // Default Day tab
    return ListView(
      controller: widget.scrollController,
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
      children: [
        _heroCard(
          context,
          date: widget.date,
          varaName: vara['name']?.toString() ?? '',
          moonPhaseBadge: moonPhaseBadge,
          hinduCalendar: hinduCalendar,
          tithiName: tithi['name']?.toString() ?? '',
          tithiDisplay: tithiDisplay,
          monthType: widget.monthType,
          yearType: widget.yearType,
        ),
        if (_isHighPrecisionLoading)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Refining astronomical data...',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 14),
        _infoGrid(context, entry),
        const SizedBox(height: 14),
        if (entry['Ekadashi_Observance'] is Map)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _dayEkadashiNote(
              context,
              Map<String, dynamic>.from(entry['Ekadashi_Observance'] as Map),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _isHighPrecisionLoading
                ? null
                : () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => AlmanacScreen(
                          payload: _currentEntry,
                          civilDate: widget.date,
                          dateLabel: DateFormat('EEEE, d MMMM yyyy')
                              .format(widget.date),
                          onRefresh: _reloadAlmanac,
                        ),
                      ),
                    );
                  },
            icon: const Icon(Icons.menu_book_rounded),
            label: Text(_isHighPrecisionLoading
                ? 'Preparing the almanac'
                : 'Open the full almanac'),
          ),
        ),
        const SizedBox(height: 14),
        if (festivals.isNotEmpty)
          _observanceSection(
            context,
            title: 'Festivals',
            icon: Icons.celebration_rounded,
            color: AppTheme.primaryColor,
            items: festivals,
          ),
        if (festivals.isNotEmpty) const SizedBox(height: 12),
        if (vrats.isNotEmpty)
          _observanceSection(
            context,
            title: 'Vrats',
            icon: Icons.self_improvement_rounded,
            color: AppTheme.vratAccent,
            items: vrats,
          ),
        if (vrats.isNotEmpty) const SizedBox(height: 12),
        if (eclipses.isNotEmpty)
          _observanceSection(
            context,
            title: 'Eclipses',
            icon: Icons.dark_mode_rounded,
            color: scheme.onSurface,
            items: eclipses,
          ),
        if (eclipses.isNotEmpty) const SizedBox(height: 12),
        const SizedBox(height: 14),
        _windowSection(
          context,
          title: 'Tithi Windows',
          items:
              (entry['tithi_windows'] as List?)?.cast<Map<String, dynamic>>() ??
                  const [],
        ),
        const SizedBox(height: 12),
        _windowSection(
          context,
          title: 'Nakshatra Windows',
          items: (entry['nakshatra_windows'] as List?)
                  ?.cast<Map<String, dynamic>>() ??
              const [],
        ),
        const SizedBox(height: 12),
        _windowSection(
          context,
          title: 'Nakshatra Padas',
          items: (entry['nakshatra_padas'] as List?)
                  ?.cast<Map<String, dynamic>>() ??
              const [],
        ),
        const SizedBox(height: 12),
        _windowSection(
          context,
          title: 'Yoga Windows',
          items:
              (entry['yoga_windows'] as List?)?.cast<Map<String, dynamic>>() ??
                  const [],
        ),
        const SizedBox(height: 12),
        _windowSection(
          context,
          title: 'Karana Windows',
          items: (entry['karana_windows'] as List?)
                  ?.cast<Map<String, dynamic>>() ??
              const [],
        ),
      ],
    );
  }

  Widget _heroCard(
    BuildContext context, {
    required DateTime date,
    required String varaName,
    required Widget moonPhaseBadge,
    required Map<String, dynamic> hinduCalendar,
    required String tithiName,
    required Map<String, dynamic> tithiDisplay,
    required CalendarMonthType monthType,
    required CalendarYearType yearType,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final amanta = hinduCalendar['Month_Amanta']?.toString() ?? '';
    final purnimanta = hinduCalendar['Month_Purnimanta']?.toString() ?? '';
    final paksha = hinduCalendar['Paksha']?.toString() ?? '';
    final tithiDay = hinduCalendar['Tithi_Day_Number']?.toString() ?? '';
    final displayMonthRaw =
        monthType == CalendarMonthType.amanta ? amanta : purnimanta;
    final displayMonth = OutputFormatter.fullLunarMonthName(
      displayMonthRaw,
      useNijPrefix: hinduCalendar['Is_Nija'] == true,
    );
    final detailedTithiName = OutputFormatter.bareTithiName(tithiName);
    const monthOrder = [
      'Chaitra',
      'Vaishakha',
      'Jyeshtha',
      'Ashadha',
      'Shravana',
      'Bhadrapada',
      'Ashvina',
      'Kartika',
      'Margashirsha',
      'Pausha',
      'Magha',
      'Phalguna',
    ];
    final amantaIndex = monthOrder.indexOf(
      amanta.replaceAll(' (Intercalary)', '').replaceAll(' (Decayed)', ''),
    );
    final tithiIndexes = (tithiDisplay['indexes'] as List?)
            ?.whereType<int>()
            .toList(growable: false) ??
        const <int>[];
    final splitLabel = tithiDisplay['has_multiple_tithis'] == true
        ? tithiIndexes.map(_compactTithiIndex).join('/')
        : null;
    // Prefer engine Hindu_Calendar era years (Amānta/Chaitradi), never recompute
    // via civil April static cutoff when the day payload already has them.
    final era = CivilCalendarService.eraYearsPreferringHinduCalendar(
      hinduCalendar,
      civilYear: date.year,
      civilMonth: date.month,
      amantaIndexFallback: amantaIndex < 0 ? 0 : amantaIndex,
    );
    final yearLabel = switch (yearType) {
      CalendarYearType.vikramSamvat =>
        CivilCalendarService.yearLabelForType('vikram', era),
      CalendarYearType.gujaratiSamvat =>
        CivilCalendarService.yearLabelForType('gujarati', era),
      CalendarYearType.sakaSamvat =>
        CivilCalendarService.yearLabelForType('saka', era),
      CalendarYearType.kaliSamvat =>
        CivilCalendarService.yearLabelForType('kali', era),
    };

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            scheme.primary,
            Color.lerp(scheme.primary, scheme.tertiary, 0.32)!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      varaName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      yearLabel,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.88),
                          ),
                    ),
                  ],
                ),
              ),
              moonPhaseBadge,
            ],
          ),
          const SizedBox(height: 18),
          if (splitLabel != null)
            _heroLine(
              context,
              label: 'Tithi Transition',
              value: splitLabel,
            )
          else ...[
            _heroLine(
              context,
              label: monthType.label,
              value:
                  '$displayMonth ${paksha == 'Shukla' ? 'Shukla Paksh' : 'Krishna Paksh'} ${detailedTithiName.isNotEmpty ? detailedTithiName : tithiDay}',
            ),
          ],
        ],
      ),
    );
  }

  Widget _heroLine(
    BuildContext context, {
    required String label,
    required String value,
  }) =>
      Row(
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      );

  Widget _dayEkadashiNote(
      BuildContext context, Map<String, dynamic> observance) {
    final parana = observance['parana'] as Map<String, dynamic>? ?? const {};
    final smarta =
        observance['ekadashi_smarta'] as Map<String, dynamic>? ?? const {};
    final vaishnava =
        observance['ekadashi_vaishnava'] as Map<String, dynamic>? ?? const {};
    final scheme = Theme.of(context).colorScheme;
    final lines = [
      'Smarta: ${smarta['fasting_day_label'] ?? smarta['fasting_day'] ?? 'Not applicable'}',
      'Vaishnava: ${vaishnava['fasting_day_label'] ?? vaishnava['fasting_day'] ?? 'Not applicable'}',
      if (parana['parana_start'] != null)
        'Parana: ${parana['preferred_parana_start'] ?? parana['parana_start']} to ${parana['preferred_parana_end'] ?? parana['parana_end']}',
    ];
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
          Text('Ekadashi observance',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(line),
            ),
        ],
      ),
    );
  }

  Widget _infoGrid(BuildContext context, Map<String, dynamic> entry) {
    final tithi = entry['tithi'] as Map<String, dynamic>? ??
        (entry['Tithi'] as Map<String, dynamic>? ?? const {});

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _infoCard(context, 'Tithi', tithi['name']?.toString() ?? ''),
        _infoCard(
          context,
          'Paksha',
          tithi['paksha_name']?.toString() ?? '',
        ),
        _infoCard(context, 'Sun Sign', entry['sun_sign']?.toString() ?? ''),
        _infoCard(
          context,
          'Moon Sign',
          _moonSignDisplayValue(entry),
        ),
        _infoCard(
          context,
          'Sunrise',
          entry['sunrise']?.toString() ?? 'Not available',
        ),
        _infoCard(
          context,
          'Sunset',
          entry['sunset']?.toString() ?? 'Not available',
        ),
        _infoCard(
          context,
          'Moonrise',
          _formatAstroInfoValue(
            entry['moonrise_iso']?.toString(),
            entry['moonrise']?.toString(),
          ),
        ),
        _infoCard(
          context,
          'Moonset',
          _formatAstroInfoValue(
            entry['moonset_iso']?.toString(),
            entry['moonset']?.toString(),
          ),
        ),
        _flagCard(context, 'Festival', entry['is_festival'] == true),
        _flagCard(context, 'Vrat', entry['is_vrat'] == true),
        _flagCard(context, 'Eclipse', entry['is_eclipse'] == true),
        _flagCard(context, 'Ekadashi', entry['is_ekadashi'] == true),
        _flagCard(context, 'Purnima', entry['is_purnima'] == true),
        _flagCard(context, 'Amavasya', entry['is_amavasya'] == true),
      ],
    );
  }

  /// Prefer dual till/from moon-sign display when the Moon changes rashi mid-day.
  String _moonSignDisplayValue(Map<String, dynamic> entry) {
    final display = entry['moon_sign_display']?.toString().trim();
    if (display != null && display.isNotEmpty) {
      return display;
    }
    final segments = entry['moon_sign_segments'] as List? ??
        entry['Moon_Sign_Segments'] as List?;
    if (segments != null && segments.length >= 2) {
      final lines = <String>[];
      for (var i = 0; i < segments.length; i++) {
        final seg = segments[i];
        if (seg is! Map) continue;
        final name = seg['name']?.toString() ?? '';
        if (name.isEmpty) continue;
        if (i == 0) {
          final till = seg['till_time'] ?? seg['end_time'] ?? '';
          lines.add('$name till $till');
        } else {
          final from = seg['from_time'] ?? seg['start_time'] ?? '';
          lines.add('$name from $from');
        }
      }
      if (lines.isNotEmpty) return lines.join('\n');
    }
    return entry['moon_sign']?.toString() ??
        entry['Moon_Sign']?.toString() ??
        '';
  }

  Widget _infoCard(BuildContext context, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 56) / 2,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _flagCard(BuildContext context, String label, bool enabled) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 56) / 2,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: enabled ? scheme.primaryContainer : scheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: enabled
                ? scheme.primary.withValues(alpha: 0.5)
                : scheme.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            Icon(
              enabled
                  ? Icons.check_circle_rounded
                  : Icons.remove_circle_outline_rounded,
              color: enabled ? scheme.primary : scheme.onSurfaceVariant,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _observanceSection(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required List<Map<String, dynamic>> items,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: color,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...items.map((item) {
            final isLast = items.indexOf(item) == items.length - 1;
            return Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
              child: _observanceCard(context, item, color),
            );
          }),
        ],
      ),
    );
  }

  Widget _observanceCard(
      BuildContext context, Map<String, dynamic> item, Color accentColor) {
    final scheme = Theme.of(context).colorScheme;
    final name = item['name']?.toString() ?? '';
    final description = item['description']?.toString() ?? '';
    final note = item['observance_note']?.toString() ?? '';
    final aliases = (item['aliases'] as List?)?.cast<String>() ?? [];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentColor.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: scheme.onSurface,
                      ),
                ),
              ),
            ],
          ),
          if (aliases.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: aliases
                  .map((alias) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Text(
                          alias,
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: accentColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 9,
                                  ),
                        ),
                      ))
                  .toList(),
            ),
          ],
          if (description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              description,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ],
          if (note.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                note,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _windowSection(
    BuildContext context, {
    required String title,
    required List<Map<String, dynamic>> items,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: scheme.primary,
                ),
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'No data available',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            )
          else
            Column(
              children: List.generate(
                  items.length,
                  (index) => _windowRow(context, items[index],
                      isLast: index == items.length - 1)),
            ),
        ],
      ),
    );
  }

  Widget _windowRow(BuildContext context, Map<String, dynamic> item,
      {bool isLast = false}) {
    final scheme = Theme.of(context).colorScheme;
    var name = item['name']?.toString() ?? '';
    // REMOVE the #number suffix
    name = name.replaceAll(RegExp(r' #\d+'), '');

    var alias = item['alias']?.toString() ?? '';
    // Use Tradition-friendly aliases
    if (alias.isEmpty) {
      if (name.contains('Purnima')) alias = 'Poonam';
      if (name.contains('Amavasya')) alias = 'Amas';
    }

    final start = item['start_iso']?.toString() ?? '';
    final end = item['end_iso']?.toString() ?? '';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              const SizedBox(height: 4),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: scheme.outlineVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                      ),
                    ),
                    if (alias.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          alias,
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: scheme.onSecondaryContainer,
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    Icon(Icons.login_rounded,
                        size: 14, color: scheme.primary.withValues(alpha: 0.7)),
                    Text(
                      'From ${_formatPreciseDate(start)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontFamily: 'monospace',
                            fontSize: 11,
                          ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.logout_rounded, size: 14, color: scheme.outline),
                    Text(
                      'To ${_formatPreciseDate(end)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontFamily: 'monospace',
                            fontSize: 11,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatPreciseDate(String isoString) {
    final parsed = _tryParseAstroDateTime(isoString);
    if (parsed != null) {
      return DateFormat('dd/MM/yyyy hh:mm:ss a').format(parsed);
    }
    return isoString;
  }

  int _compactTithiIndex(int index) {
    if (index == 30) {
      return 30;
    }
    if (index > 15) {
      return index - 15;
    }
    return index;
  }
}

Widget _sectionHero(
  BuildContext context, {
  required String title,
  required String subtitle,
  required IconData icon,
  required Color color,
  required String yearLabel,
}) {
  final scheme = Theme.of(context).colorScheme;
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: scheme.outlineVariant),
    ),
    child: Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 3),
              Text(
                yearLabel,
                softWrap: true,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _EclipseMetric {
  const _EclipseMetric(this.label, this.value);

  final String label;
  final String value;
}

/// Placeholder while the yearly festival, vrat and eclipse searches finish.
class _PendingObservances extends StatelessWidget {
  const _PendingObservances();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Checking festivals, vrats and eclipses for today',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The tithi name in a month calendar cell. The whole name is always shown.
class TithiBadge extends StatelessWidget {
  const TithiBadge({required this.name, required this.paksha, super.key});

  final String name;
  final String paksha;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 2),
        decoration: BoxDecoration(
          color: paksha == 'Shukla'
              ? Colors.orange.withValues(alpha: 0.08)
              : Colors.indigo.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(6),
        ),
        // The whole name is always shown: long names (Chaturdashi,
        // Trayodashi) scale down to fit the cell instead of being cut off.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              name.split(' ').first,
              textAlign: TextAlign.center,
              softWrap: false,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: paksha == 'Shukla'
                    ? Colors.orange[900]
                    : Colors.indigo[900],
              ),
            ),
          ),
        ),
      );
}
