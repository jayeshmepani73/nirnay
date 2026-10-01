import 'package:flutter/material.dart';
import 'package:nirnay_flutter/ui/theme/app_theme.dart';

/// Ayana, ritu, lunar month, and samvatsara spans for one month.
class CalendarSpansScreen extends StatefulWidget {
  const CalendarSpansScreen({
    required this.windows,
    required this.dateLabel,
    super.key,
    this.onRefresh,
  });

  final Map<String, dynamic> windows;
  final String dateLabel;
  final Future<Map<String, dynamic>> Function()? onRefresh;

  @override
  State<CalendarSpansScreen> createState() => _CalendarSpansScreenState();
}

class _CalendarSpansScreenState extends State<CalendarSpansScreen> {
  late Map<String, dynamic> _windows;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _windows = widget.windows;
  }

  Future<void> _refresh() async {
    final reload = widget.onRefresh;
    if (reload == null || _refreshing) return;
    setState(() => _refreshing = true);
    try {
      final next = await reload();
      if (mounted) setState(() => _windows = next);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  static const _titles = {
    'ayana_windows': 'Ayana',
    'ritu_windows': 'Ritu',
    'amanta_month_windows': 'Amanta month',
    'purnimanta_month_windows': 'Purnimanta month',
    'vikram_samvat_windows': 'Vikram Samvat',
    'saka_samvat_windows': 'Saka Samvat',
    'kali_samvat_windows': 'Kali Samvat',
    'gujarati_samvat_windows': 'Gujarati Samvat',
    'samvatsara_windows': 'South Indian Samvatsara',
    'samvatsara_south_windows': 'South Indian Samvatsara',
    'samvatsara_north_windows': 'North Indian Samvatsara',
    'samvatsara_gujarati_windows': 'Gujarati Samvatsara',
    'samvatsara_brihaspati_windows': 'Brihaspati Samvatsara',
  };

  @override
  Widget build(BuildContext context) {
    final groups = _groups();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar spans'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed:
                widget.onRefresh == null || _refreshing ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: groups.isEmpty
          ? const Center(child: Text('No spans were found for this month.'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                Text(
                  widget.dateLabel,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                for (final group in groups) ...[
                  Text(
                    group.$1,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: AppTheme.secondaryColor,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  for (final span in group.$2) ...[
                    _SpanCard(span: span),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 8),
                ],
              ],
            ),
    );
  }

  List<(String, List<_Span>)> _groups() {
    final groups = <(String, List<_Span>)>[];
    _windows.forEach((key, value) {
      if (key == 'samvatsara_windows') return;
      if (value is! List) return;
      final spans = <_Span>[];
      for (final raw in value.whereType<Map<dynamic, dynamic>>()) {
        final item = Map<String, dynamic>.from(raw);
        final name = _clean(item['name']) ??
            _clean(item['value']) ??
            _clean(item['era_year']);
        final start = _clean(item['start_iso']) ?? _clean(item['start']);
        final end = _clean(item['end_iso']) ?? _clean(item['end']);
        if (name == null && start == null && end == null) continue;
        spans.add(_Span(name: name ?? 'Span', start: start, end: end));
      }
      if (spans.isEmpty) return;
      groups.add((_titles[key] ?? _title(key), spans));
    });
    return groups;
  }

  static String? _clean(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    if (text.isEmpty || text == 'null') return null;
    return text;
  }

  static String _title(String key) => key
      .replaceAll('_', ' ')
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1))
      .join(' ');
}

class _Span {
  const _Span({required this.name, this.start, this.end});
  final String name;
  final String? start;
  final String? end;
}

class _SpanCard extends StatelessWidget {
  const _SpanCard({required this.span});
  final _Span span;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  span.name,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                if (span.start != null || span.end != null)
                  Text(
                    '${span.start ?? '—'}  →  ${span.end ?? '—'}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
