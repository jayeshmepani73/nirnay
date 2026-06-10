import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:nirnay_flutter/src/engine/civil_calendar.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/src/services/output_formatter.dart';
import 'package:nirnay_flutter/src/settings/app_settings.dart';
import 'package:nirnay_flutter/src/services/view_cache_store.dart';
import 'package:nirnay_flutter/ui/theme/app_theme.dart';
import 'package:nirnay_flutter/ui/widgets/astro_symbols.dart';

class PanchangCard extends StatelessWidget {
  final Map<String, dynamic> todayData;

  const PanchangCard({super.key, required this.todayData});

  @override
  Widget build(BuildContext context) {
    final sunrise = todayData['sunrise_panchang'];
    final tithi = sunrise['tithi'];
    final moonrise = sunrise['moonrise_time'] ?? 'Not available';
    final moonset = sunrise['moonset_time'] ?? 'Not available';

    // We are mocking sun/moon sign because the API payload in UI may need slight adaptation
    final moonPhase =
        AstroSymbols.buildMoonPhaseBadge(context, tithi, size: 28);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Sunrise Panchang',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                moonPhase,
              ],
            ),
            const Divider(height: 30),
            _buildRow(context, 'Vara (Day)', sunrise['vara_name'] ?? ''),
            _buildRow(context, 'Tithi', sunrise['tithi_name']),
            _buildRow(context, 'Nakshatra', sunrise['nakshatra_name']),
            _buildRow(context, 'Yoga', sunrise['yoga_name']),
            _buildRow(context, 'Karana', sunrise['karana_name']),
            const SizedBox(height: 16),
            _buildRow(context, 'Moonrise', moonrise),
            _buildRow(context, 'Moonset', moonset),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSunMoonIcon(context, Icons.wb_twilight, 'Sunrise',
                    sunrise['sunrise_time']),
                _buildSunMoonIcon(context, Icons.nights_stay, 'Sunset',
                    sunrise['sunset_time']),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(fontWeight: FontWeight.bold)),
          Text(value, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }

  Widget _buildSunMoonIcon(
      BuildContext context, IconData icon, String label, String time) {
    return Column(
      children: [
        Icon(icon, size: 32, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 8),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Text(time,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(fontWeight: FontWeight.bold)),
      ],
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
    super.key,
    required this.title,
    required this.emptyTitle,
    required this.accentColor,
    required this.leadingIcon,
    required this.panchangService,
    required this.latitude,
    required this.longitude,
    required this.yearType,
    required this.loader,
    this.jplKernelPath,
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

  @override
  State<YearObservanceView> createState() => _YearObservanceViewState();
}

class _YearObservanceViewState extends State<YearObservanceView> {
  final Map<int, Map<String, dynamic>> _yearCache = {};
  late int _visibleYear;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _visibleYear = DateTime.now().year;
    _primeYear(_visibleYear);
  }

  Future<void> _primeYear(int year) async {
    if (_yearCache.containsKey(year)) {
      setState(() {});
      return;
    }

    final cached = await viewCacheStore.readMap(
      'observances_${widget.title.toLowerCase()}_v6',
      year.toString(),
    );
    if (cached != null && mounted) {
      setState(() {
        _yearCache[year] = cached as Map<String, dynamic>;
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final String taskType =
          widget.title.toLowerCase() == 'festivals' ? 'festivals' : 'vrats';

      final Map<String, dynamic> computed =
          await PanchangService.computeTask<Map<String, dynamic>>(
        taskType,
        {
          'year': year,
          'latitude': widget.latitude,
          'longitude': widget.longitude,
        },
        widget.jplKernelPath,
      );

      await viewCacheStore.writeJson(
        'observances_${widget.title.toLowerCase()}_v6',
        year.toString(),
        computed,
      );

      if (mounted) {
        setState(() {
          _yearCache[year] = computed;
          _isLoading = false;
        });
      }
    } catch (e) {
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
    final observances = (data['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final metadata = data['metadata'] as Map<String, dynamic>? ?? {};
    final totalCount = metadata['total_festivals'] ?? observances.length;

    final scheme = Theme.of(context).colorScheme;
    return Container(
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
                      });
                      _primeYear(_visibleYear);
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
                      });
                      _primeYear(_visibleYear);
                    }),
                  ],
                ),
                const SizedBox(height: 12),
                _sectionHero(
                  context,
                  title: widget.title,
                  subtitle: _isLoading
                      ? 'Calculating...'
                      : '$totalCount Unique ${widget.title} in $_visibleYear',
                  icon: widget.leadingIcon,
                  color: widget.accentColor,
                  yearLabel: _yearLabel
(_visibleYear),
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
                        Text('Calculating Astronomical Data...'),
                      ],
                    ),
                  )
                : observances.isEmpty
                    ? Center(
                        child: Text(
                          widget.emptyTitle,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                        itemCount: observances.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = observances[index];
                          return _observanceCard(context, item);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  String _yearLabel(int gregorianYear) {
    final base = CivilCalendarService.getSamvat(gregorianYear, 1);
    final vikram = base['Vikram_Samvat'] as int;
    return switch (widget.yearType) {
      CalendarYearType.vikramSamvat => 'Vikram Samvat $vikram',
      CalendarYearType.gujaratiSamvat =>
        'Gujarati Samvat ${CivilCalendarService.getGujaratiSamvat(vikram, 8)}',
      CalendarYearType.sakaSamvat =>
        'Saka Samvat ${base['Saka_Samvat'] as int}',
      CalendarYearType.kaliSamvat =>
        'Kali Samvat ${CivilCalendarService.getKaliSamvat(vikram)}',
    };
  }

  Widget _navButton(IconData icon, VoidCallback onTap) {
    return InkWell(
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
  }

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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: Offset(0, 4),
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
                Text(
                  item['name']?.toString() ?? '',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: widget.accentColor,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  dateLabel,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: scheme.secondary,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                if ((item['description']?.toString().isNotEmpty ?? false))
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      item['description'].toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
    super.key,
    required this.panchangService,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.yearType,
    this.jplKernelPath,
  });

  final PanchangService panchangService;
  final double latitude;
  final double longitude;
  final String timezone;
  final CalendarYearType yearType;
  final String? jplKernelPath;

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
    _visibleYear = DateTime.now().year;
    _primeYear(_visibleYear);
  }

  Future<void> _primeYear(int year) async {
    if (_yearCache.containsKey(year)) {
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
      final Map<String, dynamic> data =
          await PanchangService.computeTask<Map<String, dynamic>>(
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
    } catch (e) {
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

    return Container(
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
                        _visibleYear -= 1;
                      });
                      _primeYear(_visibleYear);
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
                                color: scheme.primary,
                              ),
                        ),
                      ),
                    ),
                    _navButton(Icons.arrow_forward_rounded, () {
                      setState(() {
                        _visibleYear += 1;
                      });
                      _primeYear(_visibleYear);
                    }),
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
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                        itemCount: eclipses.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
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

  String _yearLabel(int gregorianYear) {
    final base = CivilCalendarService.getSamvat(gregorianYear, 1);
    final vikram = base['Vikram_Samvat'] as int;
    return switch (widget.yearType) {
      CalendarYearType.vikramSamvat => 'Vikram Samvat $vikram',
      CalendarYearType.gujaratiSamvat =>
        'Gujarati Samvat ${CivilCalendarService.getGujaratiSamvat(vikram, 8)}',
      CalendarYearType.sakaSamvat =>
        'Saka Samvat ${base['Saka_Samvat'] as int}',
      CalendarYearType.kaliSamvat =>
        'Kali Samvat ${CivilCalendarService.getKaliSamvat(vikram)}',
    };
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

  Widget _eclipseCard(
    BuildContext context,
    String dateKey,
    Map<String, dynamic> item,
  ) {
    final type = item['type']?.toString() ?? 'Eclipse';
    final visibility =
        item['visibility_window'] as Map<String, dynamic>? ?? const {};
    final sutak = item['sutak'] as Map<String, dynamic>? ?? const {};
    final weekdayLabel = _weekdayForDisplayDate(dateKey);

    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: scheme.onSurface.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.dark_mode_rounded,
                  size: 28,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      type,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateKey,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: scheme.secondary,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    if (weekdayLabel.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          weekdayLabel,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _eclipseInfoRow(
            context,
            'Visible',
            '${visibility['start'] ?? 'N/A'}  →  ${visibility['end'] ?? 'N/A'}',
          ),
          const SizedBox(height: 6),
          _eclipseInfoRow(
            context,
            'Duration',
            item['durations']?.toString() ?? 'N/A',
          ),
          const SizedBox(height: 6),
          _eclipseInfoRow(
            context,
            'Sutak',
            '${sutak['start'] ?? 'N/A'}  →  ${sutak['end'] ?? 'N/A'}',
          ),
          if (sutak['relaxed_start'] != null) ...[
            const SizedBox(height: 6),
            _eclipseInfoRow(
              context,
              'Relaxed Sutak',
              '${sutak['relaxed_start']}  →  ${sutak['relaxed_end']}',
            ),
          ],
        ],
      ),
    );
  }

  Widget _eclipseInfoRow(BuildContext context, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 64,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurface,
                ),
          ),
        ),
      ],
    );
  }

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
    super.key,
    required this.panchangService,
    required this.latitude,
    required this.longitude,
    required this.monthType,
    required this.yearType,
    this.jplKernelPath,
  });

  final PanchangService panchangService;
  final double latitude;
  final double longitude;
  final CalendarMonthType monthType;
  final CalendarYearType yearType;
  final String? jplKernelPath;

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
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _primeMonth(_visibleMonth);
  }

  Future<void> _primeMonth(DateTime month) async {
    final key = _monthKey(month);
    if (_monthCache.containsKey(key)) {
      setState(() {});
      return;
    }

    final cached = await viewCacheStore.readMap('calendar_months', key);
    if (cached != null && mounted) {
      setState(() {
        _monthCache[key] = cached;
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final Map<String, dynamic> computed =
          await PanchangService.computeTask<Map<String, dynamic>>(
        'month',
        {
          'year': month.year,
          'month': month.month,
          'latitude': widget.latitude,
          'longitude': widget.longitude,
        },
        widget.jplKernelPath,
      );

      await viewCacheStore.writeJson('calendar_months', key, computed);

      if (mounted) {
        setState(() {
          _monthCache[key] = computed;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error calculating month calendar: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final monthTitle = DateFormat('MMMM yyyy').format(_visibleMonth);
    final monthKey = _monthKey(_visibleMonth);
    final monthPayload = _monthCache[monthKey] ?? {};
    final monthData = monthPayload[monthKey] as Map<String, dynamic>? ?? {};

    // Standard calendar grid logic
    final firstDayOfMonth = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final lastDayOfMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0);
    final int prefixDays = firstDayOfMonth.weekday % 7; 
    final int totalCells = prefixDays + lastDayOfMonth.day;
    final int rows = (totalCells / 7).ceil();

    return Container(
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
                        _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month - 1);
                      });
                      _primeMonth(_visibleMonth);
                    }),
                    Expanded(
                      child: Center(
                        child: Text(
                          monthTitle,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                              ),
                        ),
                      ),
                    ),
                    _navButton(Icons.arrow_forward_rounded, () {
                      setState(() {
                        _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1);
                      });
                      _primeMonth(_visibleMonth);
                    }),
                  ],
                ),
                const SizedBox(height: 12),
                _sectionHero(
                  context,
                  title: monthTitle,
                  subtitle: '${monthData.length} computed days cached for quick revisit',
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
              children: _weekdayLabels.map((label) {
                return Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: scheme.outline,
                            letterSpacing: 0.5,
                          ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.72,
                    ),
                    itemCount: rows * 7,
                    itemBuilder: (context, index) {
                      final int dayNumber = index - prefixDays + 1;
                      if (dayNumber <= 0 || dayNumber > lastDayOfMonth.day) {
                        return const SizedBox.shrink();
                      }

                      final date = DateTime(_visibleMonth.year, _visibleMonth.month, dayNumber);
                      final entry = monthData[_isoDate(date)] as Map<String, dynamic>?;

                      return _calendarCell(context, date, entry);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _calendarCell(BuildContext context, DateTime date, Map<String, dynamic>? entry) {
    final scheme = Theme.of(context).colorScheme;
    final isToday = _isToday(date);
    final hasEntry = entry != null;

    return InkWell(
      onTap: !hasEntry ? null : () => _showDayDetails(context, date, entry),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: isToday ? scheme.primaryContainer : scheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isToday ? scheme.primary : scheme.outlineVariant.withValues(alpha: 0.4),
            width: isToday ? 2 : 1,
          ),
          boxShadow: isToday 
              ? [BoxShadow(color: scheme.primary.withValues(alpha: 0.2), blurRadius: 4, offset: const Offset(0, 2))]
              : null,
        ),
        child: Column(
          children: [
            const SizedBox(height: 6),
            Text(
              date.day.toString(),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: isToday ? scheme.onPrimaryContainer : scheme.onSurface,
                  ),
            ),
            if (hasEntry) ...[
              const Spacer(),
              _buildTithiBadge(context, entry),
              const SizedBox(height: 6),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTithiBadge(BuildContext context, Map<String, dynamic> entry) {
    final tithi = entry['tithi'] as Map<String, dynamic>? ?? {};
    final name = tithi['name']?.toString() ?? '';
    final paksha = tithi['paksha']?.toString() ?? 'Shukla';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: paksha == 'Shukla' ? Colors.orange.withOpacity(0.08) : Colors.indigo.withOpacity(0.08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        name.split(' ').first,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
          color: paksha == 'Shukla' ? Colors.orange[900] : Colors.indigo[900],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  void _showDayDetails(BuildContext context, DateTime date, Map<String, dynamic> entry) {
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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.88,
          minChildSize: 0.6,
          maxChildSize: 0.96,
          expand: false,
          builder: (context, scrollController) {
            return _DayDetailsSheet(
              date: date,
              entry: entry,
              scrollController: scrollController,
              monthType: widget.monthType,
              yearType: widget.yearType,
              latitude: widget.latitude,
              longitude: widget.longitude,
              jplKernelPath: widget.jplKernelPath,
            );
          },
        );
      },
    );
  }

  String _yearLabelForMonth(DateTime month, Map<String, dynamic> monthData) {
    int amantaIndex = 0;
    for (final value in monthData.values) {
      final data = value as Map<String, dynamic>;
      final hinduCalendar =
          data['hindu_calendar'] as Map<String, dynamic>? ?? const {};
      final rawMonthName = hinduCalendar['Month_Amanta'] as String? ?? '';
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
      final cleaned = rawMonthName
          .replaceAll(' (Intercalary)', '')
          .replaceAll(' (Decayed)', '');
      final idx = monthOrder.indexOf(cleaned);
      if (idx >= 0) {
        amantaIndex = idx;
        break;
      }
    }
    final base = CivilCalendarService.getSamvat(month.year, month.month);
    final vikram = base['Vikram_Samvat'] as int;
    return switch (widget.yearType) {
      CalendarYearType.vikramSamvat => 'Vikram Samvat $vikram',
      CalendarYearType.gujaratiSamvat =>
        'Gujarati Samvat ${CivilCalendarService.getGujaratiSamvat(vikram, amantaIndex)}',
      CalendarYearType.sakaSamvat =>
        'Saka Samvat ${base['Saka_Samvat'] as int}',
      CalendarYearType.kaliSamvat =>
        'Kali Samvat ${CivilCalendarService.getKaliSamvat(vikram)}',
    };
  }
}

class _DayDetailsSheet extends StatefulWidget {
  const _DayDetailsSheet({
    required this.date,
    required this.entry,
    required this.scrollController,
    required this.monthType,
    required this.yearType,
    required this.latitude,
    required this.longitude,
    this.jplKernelPath,
  });

  final DateTime date;
  final Map<String, dynamic> entry;
  final ScrollController scrollController;
  final CalendarMonthType monthType;
  final CalendarYearType yearType;
  final double latitude;
  final double longitude;
  final String? jplKernelPath;

  @override
  State<_DayDetailsSheet> createState() => _DayDetailsSheetState();
}

class _DayDetailsSheetState extends State<_DayDetailsSheet> {
  late Map<String, dynamic> _currentEntry;
  bool _isHighPrecisionLoading = false;

  @override
  void initState() {
    super.initState();
    _currentEntry = widget.entry;
    _loadHighPrecisionData();
  }

  Future<void> _loadHighPrecisionData() async {
    setState(() {
      _isHighPrecisionLoading = true;
    });

    try {
      final fullData = await PanchangService.computeTask<Map<String, dynamic>>(
        'detail',
        {
          'date': widget.date.toIso8601String(),
          'latitude': widget.latitude,
          'longitude': widget.longitude,
        },
        widget.jplKernelPath,
      );

      if (mounted) {
        setState(() {
          // Merge full data with existing entry (to preserve festivals/vrats/eclipses from calendar)
          _currentEntry = {
            ..._currentEntry,
            ...fullData,
            'sunrise': fullData['sunrise'],
            'sunset': fullData['sunset'],
            'moonrise': fullData['moonrise'],
            'moonset': fullData['moonset'],
            'tithi_windows': fullData['Tithi_Windows'],
            'nakshatra_windows': fullData['Nakshatra_Windows'],
            'nakshatra_padas': fullData['Nakshatra_Padas'],
            'yoga_windows': fullData['Yoga_Windows'],
            'karana_windows': fullData['Karana_Windows'],
          };
          _isHighPrecisionLoading = false;
        });
      }
    } catch (e) {
      print('Error loading high precision data: $e');
      if (mounted) {
        setState(() {
          _isHighPrecisionLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = _currentEntry;
    final hinduCalendar =
        entry['hindu_calendar'] as Map<String, dynamic>? ?? const {};
    final tithi = entry['tithi'] as Map<String, dynamic>? ?? (entry['Tithi'] as Map<String, dynamic>? ?? const {});
    final vara = entry['vara'] as Map<String, dynamic>? ?? (entry['Vara'] as Map<String, dynamic>? ?? const {});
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

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
          Expanded(
            child: ListView(
              controller: widget.scrollController,
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
              children: [
                _heroCard(
                  context,
                  date: widget.date,
                  varaName: vara['name']?.toString() ?? '',
                  moonPhaseBadge: moonPhaseBadge,
                  hinduCalendar: hinduCalendar,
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
                  items: (entry['tithi_windows'] as List?)
                          ?.cast<Map<String, dynamic>>() ??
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
                  items: (entry['yoga_windows'] as List?)
                          ?.cast<Map<String, dynamic>>() ??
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
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroCard(
    BuildContext context, {
    required DateTime date,
    required String varaName,
    required Widget moonPhaseBadge,
    required Map<String, dynamic> hinduCalendar,
    required Map<String, dynamic> tithiDisplay,
    required CalendarMonthType monthType,
    required CalendarYearType yearType,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final amanta = hinduCalendar['Month_Amanta']?.toString() ?? '';
    final purnimanta = hinduCalendar['Month_Purnimanta']?.toString() ?? '';
    final paksha = hinduCalendar['Paksha']?.toString() ?? '';
    final tithiDay = hinduCalendar['Tithi_Day_Number']?.toString() ?? '';
    final displayMonth =
        monthType == CalendarMonthType.amanta ? amanta : purnimanta;
    final monthOrder = const [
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
    final base = CivilCalendarService.getSamvat(date.year, date.month);
    final vikram = base['Vikram_Samvat'] as int;
    final yearLabel = switch (yearType) {
      CalendarYearType.vikramSamvat => 'Vikram Samvat $vikram',
      CalendarYearType.gujaratiSamvat =>
        'Gujarati Samvat ${CivilCalendarService.getGujaratiSamvat(vikram, amantaIndex < 0 ? 0 : amantaIndex)}',
      CalendarYearType.sakaSamvat =>
        'Saka Samvat ${base['Saka_Samvat'] as int}',
      CalendarYearType.kaliSamvat =>
        'Kali Samvat ${CivilCalendarService.getKaliSamvat(vikram)}',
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
                  '${OutputFormatter.compactLunarMonthName(displayMonth)} ${paksha == 'Shukla' ? 'Sud' : 'Vad'} $tithiDay',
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
  }) {
    return Row(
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
  }

  Widget _infoGrid(BuildContext context, Map<String, dynamic> entry) {
    final tithi = entry['tithi'] as Map<String, dynamic>? ?? (entry['Tithi'] as Map<String, dynamic>? ?? const {});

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
        _infoCard(context, 'Moon Sign', entry['moon_sign']?.toString() ?? ''),
        _infoCard(context, 'Sunrise', entry['sunrise']?.toString() ?? ''),
        _infoCard(context, 'Sunset', entry['sunset']?.toString() ?? ''),
        _infoCard(
          context,
          'Moonrise',
          entry['moonrise']?.toString() ?? 'Not available',
        ),
        _infoCard(
          context,
          'Moonset',
          entry['moonset']?.toString() ?? 'Not available',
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
            color: enabled ? scheme.primary.withValues(alpha: 0.5) : scheme.outlineVariant,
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

  Widget _windowSection(
    BuildContext context, {
    required String title,
    required List<Map<String, dynamic>> items,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
          ),
          const SizedBox(height: 8),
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
            ...items.map((item) => _windowRow(context, item)),
        ],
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
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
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
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 10, top: 2),
                        child: Icon(
                          AstroSymbols.getObservanceVisual(
                                  context, item['name']?.toString() ?? '')
                              .icon,
                          size: 18,
                          color: color,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['name']?.toString() ?? '',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSurface,
                                  ),
                            ),
                            if ((item['description']?.toString().isNotEmpty ??
                                false))
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  item['description'].toString(),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }

  Widget _windowRow(BuildContext context, Map<String, dynamic> item) {
    final scheme = Theme.of(context).colorScheme;
    final title = item['name']?.toString() ?? '';
    final index = item['index'];
    final start = item['start_iso']?.toString() ?? '';
    final end = item['end_iso']?.toString() ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              index == null ? title : '$title  ·  #$index',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              start,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              end,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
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
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 3),
              Text(
                yearLabel,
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
