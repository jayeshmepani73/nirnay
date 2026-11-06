import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/src/settings/app_settings.dart';

class ClassicalKarmakalaScreen extends StatefulWidget {
  const ClassicalKarmakalaScreen({
    super.key,
    this.karmakalaData,
    this.baseDate,
    this.latitude,
    this.longitude,
    this.jplKernelPath,
  });
  final dynamic karmakalaData; // accepts List or legacy Map
  final DateTime? baseDate;
  final double? latitude;
  final double? longitude;
  final String? jplKernelPath;

  @override
  State<ClassicalKarmakalaScreen> createState() =>
      _ClassicalKarmakalaScreenState();
}

class _ClassicalKarmakalaScreenState extends State<ClassicalKarmakalaScreen> {
  static final _timeFmt = DateFormat('hh:mm a');
  String _selectedFilter = 'all';
  late DateTime _currentDate;
  late List<Map<String, dynamic>> _currentItems;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _currentItems = _normalizeToList(widget.karmakalaData);
    _currentDate = widget.baseDate ??
        _getInferredBaseDate(_currentItems) ??
        DateTime.now();

    if (_currentItems.isEmpty) {
      _isLoading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_loadDate(_currentDate));
        }
      });
    }
  }

  Future<void> _loadDate(DateTime date) async {
    final lat = widget.latitude ?? AppSettings.defaultLatitude;
    final lon = widget.longitude ?? AppSettings.defaultLongitude;
    setState(() {
      _isLoading = true;
    });
    try {
      final computed = await PanchangService.computeTask<Map<String, dynamic>>(
        'today',
        {
          'latitude': lat,
          'longitude': lon,
          'time': date.toIso8601String(),
        },
        widget.jplKernelPath,
      );
      if (mounted) {
        setState(() {
          _currentDate = date;
          _currentItems = _normalizeToList(computed['classical_karmakala']);
          _isLoading = false;
        });
      }
    } on Object catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _currentDate,
      firstDate: DateTime(1849),
      lastDate: DateTime(2150),
      helpText: 'Jump to Date',
    );
    if (picked != null) {
      await _loadDate(picked);
    }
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

  Widget _buildSwitcherRow(BuildContext context, ColorScheme scheme) {
    final dateTitle = DateFormat('d MMMM yyyy').format(_currentDate);
    return Container(
      color: scheme.surfaceContainerLowest,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        children: [
          Row(
            children: [
              _navButton(Icons.arrow_back_rounded, () {
                unawaited(
                    _loadDate(_currentDate.subtract(const Duration(days: 1))));
              }),
              Expanded(
                child: InkWell(
                  onTap: _pickDate,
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
                              dateTitle,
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
                            color: scheme.primary, size: 30),
                      ],
                    ),
                  ),
                ),
              ),
              _navButton(Icons.arrow_forward_rounded, () {
                unawaited(_loadDate(_currentDate.add(const Duration(days: 1))));
              }),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  final today = DateTime.now();
                  unawaited(
                      _loadDate(DateTime(today.year, today.month, today.day)));
                },
                icon: const Icon(Icons.today_rounded, size: 18),
                label: const Text('Today'),
              ),
              FilledButton.tonalIcon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_month_rounded, size: 18),
                label: const Text('Jump to Date'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  bool _isAuspiciousPeriod(String name, dynamic isAuspiciousField) {
    final n = name.toLowerCase();
    if (n.contains('rahu') ||
        n.contains('gulika') ||
        n.contains('yamaganda') ||
        n.contains('dur muhurta') ||
        n.contains('varjyam') ||
        n.contains('tyajya')) {
      return false;
    }
    if (n.contains('abhijit') ||
        n.contains('brahma') ||
        n.contains('nishita') ||
        n.contains('vijaya') ||
        n.contains('godhuli') ||
        n.contains('amrita') ||
        n.contains('pradosha')) {
      return true;
    }
    return isAuspiciousField == true;
  }

  DateTime? _getInferredBaseDate(List<Map<String, dynamic>> items) {
    if (widget.baseDate != null) {
      return widget.baseDate;
    }
    if (items.isEmpty) return null;

    DateTime? earliest;
    for (final item in items) {
      final start = item['start'];
      DateTime? parsed;
      if (start is DateTime) {
        parsed = start;
      } else if (start is String) {
        parsed = DateTime.tryParse(start);
        if (parsed == null) {
          try {
            parsed = DateFormat('dd/MM/yyyy hh:mm:ss a').parse(start);
          } on Object catch (_) {}
        }
      }
      if (parsed != null) {
        if (earliest == null || parsed.isBefore(earliest)) {
          earliest = parsed;
        }
      }
    }

    if (earliest != null) {
      if (earliest.hour < 6) {
        return earliest.subtract(const Duration(days: 1));
      } else {
        return earliest;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    // Filter items based on selection
    final filteredItems = _currentItems.where((item) {
      final name = item['name']?.toString() ?? '';
      final isAusp = _isAuspiciousPeriod(name, item['is_auspicious']);

      switch (_selectedFilter) {
        case 'auspicious':
          return isAusp;
        case 'inauspicious':
          return !isAusp;
        case 'daily_periods':
          return _isDailyInauspicious(name);
        case 'muhurta':
          return _isMuhurta(name);
        case 'nakshatra':
          return _isNakshatraPeriod(name);
        default:
          return true;
      }
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('Classical Karmakala'),
        ),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _isLoading ? null : () => _loadDate(_currentDate),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSwitcherRow(context, scheme),
          if (_isLoading)
            const Expanded(
              child: Center(
                child: CircularProgressIndicator(),
              ),
            )
          else if (_currentItems.isEmpty)
            const Expanded(
              child: Center(
                child: Text('No classical periods available for this day.'),
              ),
            )
          else ...[
            _buildSummaryHeader(context, _currentItems, scheme, _currentDate),
            _buildFilterChips(scheme),
            Expanded(
              child: filteredItems.isEmpty
                  ? const Center(
                      child: Text('No periods match the selected filter.'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      itemCount: filteredItems.length + 1,
                      itemBuilder: (context, index) {
                        if (index == filteredItems.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 16, bottom: 32),
                            child: _buildNote(context),
                          );
                        }
                        return _buildWindowCard(context, filteredItems[index],
                            scheme, _currentDate);
                      },
                    ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryHeader(BuildContext context,
      List<Map<String, dynamic>> items, ColorScheme scheme, DateTime? baseDt) {
    final auspCount = items
        .where((e) => _isAuspiciousPeriod(
            e['name']?.toString() ?? '', e['is_auspicious']))
        .length;
    final inauspCount = items.length - auspCount;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            scheme.primaryContainer.withValues(alpha: 0.4),
            scheme.secondaryContainer.withValues(alpha: 0.2),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: scheme.primaryContainer.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.hourglass_empty_rounded,
                  color: scheme.primary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ahorātra Periods Summary',
                  softWrap: true,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: scheme.onPrimaryContainer,
                      ),
                ),
              ),
            ],
          ),
          if (baseDt != null) ...[
            const SizedBox(height: 4),
            Text(
              'Date: ${DateFormat('EEEE, d MMMM yyyy').format(baseDt)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onPrimaryContainer.withValues(alpha: 0.8),
                  ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _buildSummaryIndicator(
                context,
                icon: Icons.check_circle_rounded,
                label: 'Auspicious',
                count: auspCount,
                color: Colors.green.shade700,
              ),
              _buildSummaryIndicator(
                context,
                icon: Icons.remove_circle_rounded,
                label: 'Inauspicious',
                count: inauspCount,
                color: Colors.red.shade700,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryIndicator(
    BuildContext context, {
    required IconData icon,
    required String label,
    required int count,
    required Color color,
  }) =>
      Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '$count $label',
              softWrap: true,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
            ),
          ),
        ],
      );

  Widget _buildFilterChips(ColorScheme scheme) {
    final filters = [
      {'id': 'all', 'label': 'All Windows'},
      {'id': 'auspicious', 'label': 'Auspicious'},
      {'id': 'inauspicious', 'label': 'Inauspicious'},
      {'id': 'muhurta', 'label': 'Muhūrtas'},
      {'id': 'nakshatra', 'label': 'Nakshatra Kaal'},
      {'id': 'daily_periods', 'label': 'Daily R/G/Y'},
    ];

    return SizedBox(
      height: 48,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: filters.length,
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = _selectedFilter == filter['id'];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter['label']!),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedFilter = filter['id']!;
                  });
                }
              },
              selectedColor: scheme.primaryContainer,
              labelStyle: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color:
                    isSelected ? scheme.onPrimaryContainer : scheme.onSurface,
              ),
            ),
          );
        },
      ),
    );
  }

  List<Map<String, dynamic>> _normalizeToList(dynamic data) {
    if (data == null) return [];
    if (data is List) {
      return data
          .whereType<Map<dynamic, dynamic>>()
          .map(Map<String, dynamic>.from)
          .where((m) => m.isNotEmpty)
          .toList();
    }
    if (data is Map) {
      final out = <Map<String, dynamic>>[];
      data.forEach((k, v) {
        if (v is List) {
          for (final p in v) {
            if (p is Map) {
              final m = Map<String, dynamic>.from(p);
              m['group'] ??= _humanizeName(k.toString());
              if (m['name'] != null) {
                m['name'] = _humanizeName(m['name'].toString());
              } else {
                m['name'] = _humanizeName(k.toString());
              }
              out.add(m);
            }
          }
        } else if (v is Map) {
          final m = Map<String, dynamic>.from(v);
          m['group'] ??= _humanizeName(k.toString());
          if (m['name'] != null) {
            m['name'] = _humanizeName(m['name'].toString());
          } else {
            m['name'] = _humanizeName(k.toString());
          }
          out.add(m);
        }
      });
      return out;
    }
    return [];
  }

  bool _isDailyInauspicious(String name) {
    final n = name.toLowerCase();
    return n.contains('rahu') ||
        n.contains('gulika') ||
        n.contains('yamaganda');
  }

  bool _isMuhurta(String name) {
    final n = name.toLowerCase();
    return n.contains('abhijit') ||
        n.contains('brahma') ||
        n.contains('nishita') ||
        n.contains('vijaya') ||
        n.contains('godhuli') ||
        n.contains('pradosha') ||
        n.contains('dur muhurta');
  }

  bool _isNakshatraPeriod(String name) {
    final n = name.toLowerCase();
    return n.contains('varjyam') ||
        n.contains('amrita') ||
        n.contains('tyajya');
  }

  IconData _getIcon(String name, bool isAuspicious) {
    final n = name.toLowerCase();
    if (n.contains('rahu')) return Icons.gavel_rounded;
    if (n.contains('gulika')) return Icons.hourglass_bottom_rounded;
    if (n.contains('yamaganda')) return Icons.dangerous_rounded;
    if (n.contains('dur muhurta')) return Icons.cancel_rounded;
    if (n.contains('varjyam') || n.contains('tyajya')) {
      return Icons.warning_amber_rounded;
    }
    if (n.contains('amrita')) return Icons.spa_rounded;
    if (n.contains('brahma')) return Icons.wb_sunny_rounded;
    if (n.contains('abhijit')) return Icons.star_rounded;
    if (n.contains('vijaya')) return Icons.emoji_events_rounded;
    if (n.contains('godhuli')) return Icons.wb_twilight_rounded;
    if (n.contains('pradosha')) return Icons.nightlight_round;
    if (n.contains('nishita') || n.contains('nishitha')) {
      return Icons.nights_stay_rounded;
    }

    return isAuspicious
        ? Icons.check_circle_outline
        : Icons.warning_amber_rounded;
  }

  Color _getColor(String name, bool isAuspicious, ColorScheme scheme) {
    final n = name.toLowerCase();
    if (n.contains('rahu')) return Colors.blueGrey;
    if (n.contains('gulika')) return Colors.brown;
    if (n.contains('yamaganda')) return Colors.deepOrange;
    if (n.contains('dur muhurta') ||
        n.contains('varjyam') ||
        n.contains('tyajya')) {
      return Colors.red.shade700;
    }
    if (n.contains('amrita')) return Colors.teal;
    if (n.contains('brahma')) return Colors.amber.shade800;
    if (n.contains('abhijit')) return Colors.amber;
    if (n.contains('vijaya')) return Colors.indigo;
    if (n.contains('godhuli')) return Colors.orange;
    if (n.contains('pradosha')) return Colors.purple;
    if (n.contains('nishita') || n.contains('nishitha')) {
      return Colors.blue.shade900;
    }

    return isAuspicious ? Colors.green : Colors.red;
  }

  String _getDescription(String name) {
    final n = name.toLowerCase();
    if (n.contains('rahu')) return 'Inauspicious daily window (ruled by Rahu)';
    if (n.contains('gulika')) {
      return 'Inauspicious daily window (ruled by Gulika)';
    }
    if (n.contains('yamaganda')) {
      return 'Inauspicious daily window (ruled by Ketu)';
    }
    if (n.contains('varjyam') || n.contains('tyajya')) {
      return 'Inauspicious portion of the Nakshatra';
    }
    if (n.contains('amrita')) {
      return 'Highly auspicious portion of the Nakshatra';
    }
    if (n.contains('brahma')) {
      return 'Highly auspicious early morning period for spiritual practices';
    }
    if (n.contains('abhijit')) {
      return 'Auspicious midday window that removes obstacles';
    }
    if (n.contains('vijaya')) {
      return 'Auspicious afternoon period for victory/undertakings';
    }
    if (n.contains('godhuli')) return 'Auspicious sunset twilight period';
    if (n.contains('pradosha')) {
      return 'Auspicious evening twilight period dedicated to Lord Shiva';
    }
    if (n.contains('nishita') || n.contains('nishitha')) {
      return 'Midnight window for sadhana/deity worship';
    }
    if (n.contains('dur muhurta')) {
      return 'Inauspicious window occurring on specific weekdays';
    }
    return '';
  }

  Widget _buildWindowCard(BuildContext context, Map<String, dynamic> item,
      ColorScheme scheme, DateTime? baseDt) {
    final rawName = _humanizeName((item['name'] ?? 'Period').toString());
    final isVarjyam = rawName.contains('Varjyam');
    final isAmrita = rawName.contains('Amrita');
    final displayName =
        isVarjyam ? 'Varjyam' : (isAmrita ? 'Amrita Kaal' : rawName);

    final start = _formatTime(item['start'], baseDt);
    final end = _formatTime(item['end'], baseDt);
    final isAusp = _isAuspiciousPeriod(rawName, item['is_auspicious']);
    final durationMin = item['duration_minutes'] != null
        ? (item['duration_minutes'] as num).round()
        : null;

    final isBrahma = rawName.toLowerCase().contains('brahma');
    final fixedConvention = item['fixed_48_minute_convention'] is Map
        ? Map<String, dynamic>.from(item['fixed_48_minute_convention'] as Map)
        : null;

    final accentColor = _getColor(rawName, isAusp, scheme);
    final iconData = _getIcon(rawName, isAusp);
    final description = _getDescription(rawName);

    final nakshatraName = item['nakshatra_name']?.toString();
    final isPartialStart = item['is_partial_start'] == true;
    final isPartialEnd = item['is_partial_end'] == true;

    final badgesList = <Widget>[];
    if (nakshatraName != null) {
      badgesList.add(Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: scheme.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: scheme.primary.withValues(alpha: 0.2)),
        ),
        child: Text(
          'Nakshatra: $nakshatraName',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: scheme.primary,
          ),
        ),
      ));
    }
    if (isPartialStart) {
      badgesList.add(Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
        ),
        child: const Text(
          'Started before sunrise',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Colors.orange,
          ),
        ),
      ));
    }
    if (isPartialEnd) {
      badgesList.add(Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
        ),
        child: const Text(
          'Continues after sunrise',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Colors.orange,
          ),
        ),
      ));
    }

    // Check if period starts or ends on the next calendar day
    var startsNextDay = false;
    var endsNextDay = false;
    if (baseDt != null) {
      final baseDateOnly = DateTime(baseDt.year, baseDt.month, baseDt.day);

      DateTime? sDt;
      if (item['start'] is DateTime) {
        sDt = item['start'] as DateTime;
      } else if (item['start'] is String) {
        final startStr = item['start'] as String;
        sDt = DateTime.tryParse(startStr);
        if (sDt == null) {
          try {
            sDt = DateFormat('dd/MM/yyyy hh:mm:ss a').parse(startStr);
          } on Object catch (_) {}
        }
      }

      DateTime? eDt;
      if (item['end'] is DateTime) {
        eDt = item['end'] as DateTime;
      } else if (item['end'] is String) {
        final endStr = item['end'] as String;
        eDt = DateTime.tryParse(endStr);
        if (eDt == null) {
          try {
            eDt = DateFormat('dd/MM/yyyy hh:mm:ss a').parse(endStr);
          } on Object catch (_) {}
        }
      }

      if (sDt != null) {
        final sDateOnly = DateTime(sDt.year, sDt.month, sDt.day);
        if (sDateOnly.isAfter(baseDateOnly)) {
          startsNextDay = true;
        }
      }

      if (eDt != null) {
        final eDateOnly = DateTime(eDt.year, eDt.month, eDt.day);
        if (eDateOnly.isAfter(baseDateOnly)) {
          endsNextDay = true;
        }
      }
    }

    if (startsNextDay && endsNextDay) {
      badgesList.add(Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.blue.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.next_plan_outlined,
                size: 12, color: Colors.blue.shade700),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                'Next Calendar Day (Before Sunrise)',
                softWrap: true,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade700,
                ),
              ),
            ),
          ],
        ),
      ));
    } else if (endsNextDay) {
      badgesList.add(Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.blue.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.next_plan_outlined,
                size: 12, color: Colors.blue.shade700),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                'Ends Next Calendar Day',
                softWrap: true,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade700,
                ),
              ),
            ),
          ],
        ),
      ));
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              accentColor.withValues(alpha: 0.04),
              Colors.transparent,
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  iconData,
                  color: accentColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Text(
                          displayName,
                          softWrap: true,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: scheme.onSurface,
                                  ),
                        ),
                        _buildStatusBadge(isAusp, accentColor),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (isBrahma && fixedConvention != null) ...[
                      _buildBrahmaConventions(
                        context,
                        scheme: scheme,
                        accentColor: accentColor,
                        dynStart: start,
                        dynEnd: end,
                        dynDurationMin: durationMin ?? 48,
                        fixedStart: _formatTime(
                            fixedConvention['start'] ??
                                fixedConvention['brahma_muhurta_start'],
                            baseDt),
                        fixedEnd: _formatTime(
                            fixedConvention['end'] ??
                                fixedConvention['brahma_muhurta_end'],
                            baseDt),
                      ),
                    ] else ...[
                      Text(
                        '$start to $end',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.1,
                            ),
                      ),
                      if (durationMin != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Duration: $durationMin minutes',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                        ),
                      ],
                    ],
                    if (badgesList.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: badgesList,
                      ),
                    ],
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        description,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant
                                  .withValues(alpha: 0.8),
                              fontStyle: FontStyle.italic,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(bool isAuspicious, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          isAuspicious ? 'Auspicious' : 'Inauspicious',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      );

  static String _humanizeName(String name) => !name.contains('_')
      ? name
      : name
          .split('_')
          .where((s) => s.isNotEmpty)
          .map((s) => s[0].toUpperCase() + s.substring(1).toLowerCase())
          .join(' ');

  Widget _buildBrahmaConventions(
    BuildContext context, {
    required ColorScheme scheme,
    required Color accentColor,
    required String dynStart,
    required String dynEnd,
    required int dynDurationMin,
    required String fixedStart,
    required String fixedEnd,
  }) =>
      Container(
        margin: const EdgeInsets.only(top: 8, bottom: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: scheme.outlineVariant.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.tune_rounded, size: 14, color: accentColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Two Classical Calculation Traditions',
                    softWrap: true,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: scheme.primary,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // 1. Dynamic (Location-based)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Dynamic',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$dynStart – $dynEnd',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'Duration: $dynDurationMin min (penultimate 14th Muhurta; 1/15th of Ratrimana / 2 Ghaṭīs)',
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(height: 1),
            ),
            // 2. Fixed 48-minute
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: scheme.secondary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Fixed 48m',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: scheme.secondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$fixedStart – $fixedEnd',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'Duration: 48 min (standard 96 min to 48 min before sunrise)',
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  String _formatTime(dynamic val, DateTime? baseDt) {
    if (val == null) return 'N/A';
    DateTime? dt;
    if (val is DateTime) {
      dt = val;
    } else if (val is String) {
      try {
        dt = DateTime.parse(val);
      } on Object catch (_) {
        try {
          dt = DateFormat('dd/MM/yyyy hh:mm:ss a').parse(val);
        } on Object catch (_) {}
      }
    }
    if (dt == null) return val.toString();

    final timeStr = _timeFmt.format(dt);
    if (baseDt != null) {
      final baseDateOnly = DateTime(baseDt.year, baseDt.month, baseDt.day);
      final dtDateOnly = DateTime(dt.year, dt.month, dt.day);
      if (!dtDateOnly.isAtSameMomentAs(baseDateOnly)) {
        final dateStr = DateFormat('MMM dd').format(dt);
        return '$timeStr, $dateStr';
      }
    }
    return timeStr;
  }

  Widget _buildNote(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest
              .withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Theme.of(context)
                .colorScheme
                .outlineVariant
                .withValues(alpha: 0.5),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: Theme.of(context).colorScheme.primary,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Calculation Details',
                    softWrap: true,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Note: Rahu, Gulika, and Yamaganda are daily inauspicious periods. Abhijit, Brahma, Nishita, Vijaya, Godhuli, and Pradosha are classical auspicious/special windows. Varjyam is the inauspicious portion of a Nakshatra; Amrita Kaal is the highly auspicious portion. Most timings here are derived dynamically from local sunrise, sunset, and actual day/night spans. A few windows may still use traditional fixed-ghaṭī offsets where that specific classical rule is prescribed.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
            ),
          ],
        ),
      );
}
