import 'package:flutter/material.dart';

import '../widgets/cards.dart';
import 'activity_inputs.dart' show readableDate;
import 'activity_detail_screen.dart' show ActivityDetailScreen;
import 'activity_labels.dart';
import 'activity_widgets.dart';
import 'muhurta_activities_controller.dart';
import 'unified_view.dart';
import 'verdict_summary.dart';

/// Verdicts on the next days at the same local time: one row per day for a
/// single activity, or one card per day listing several activities.
class DaysCard extends StatefulWidget {
  const DaysCard({
    required this.controller,
    required this.activities,
    this.onPickDay,
    this.inline = false,
    super.key,
  });

  final MuhurtaActivitiesController controller;
  final List<String> activities;
  final ValueChanged<DateTime>? onPickDay;

  /// Without the surrounding card (the Activities tab's days mode).
  final bool inline;

  static const spans = [7, 14, 31];

  @override
  State<DaysCard> createState() => _DaysCardState();
}

class _DaysCardState extends State<DaysCard> {
  int _span = 7;
  bool _busy = false;
  String? _error;
  String? _key;
  List<Map<String, Object?>>? _days;

  String get _wantKey =>
      '${widget.controller.stateKey}|$_span|${widget.activities.join(',')}';

  Future<void> _load() async {
    final day = widget.controller.day;
    if (day == null) {
      return;
    }
    final key = _wantKey;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final start = DateTime.parse('${day['civil_date']}');
      final out = await widget.controller.evaluateDays(
          start: start, count: _span, activities: widget.activities);
      if (mounted) {
        setState(() {
          _days = out;
          _key = key;
        });
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() => _error = '$e');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final day = widget.controller.day;
    final b = jmap(day?['birth']);
    String two(Object? v) => '$v'.padLeft(2, '0');
    final fresh = _key == _wantKey ? _days : null;
    final single = widget.activities.length == 1;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'From ${readableDate('${day?['civil_date'] ?? ''}')}: the exact '
          'windows of each day (tithi and nakshatra at '
          '${two(b['hour'])}:${two(b['minute'])} local time)',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final s in DaysCard.spans)
              ChoiceChip(
                label: ChipLabel('$s days'),
                selected: _span == s,
                onSelected: (_) => setState(() => _span = s),
              ),
            FilledButton.tonalIcon(
              icon: _busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.date_range),
              label: Text(fresh == null ? 'Show days' : 'Refresh'),
              onPressed: _busy || day == null ? null : _load,
            ),
          ],
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child:
                Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ),
        if (fresh != null) ...[
          const SizedBox(height: 8),
          if (single)
            for (final d in fresh) _dayRow(context, d, widget.activities.first)
          else
            CardRows(
              minWidth: 260,
              children: [for (final d in fresh) _dayCard(context, d)],
            ),
        ],
      ],
    );
    return widget.inline
        ? Padding(padding: const EdgeInsets.all(12), child: content)
        : InfoCard(
            title: 'Next days',
            icon: Icons.calendar_view_week,
            subtitle: 'The same activity and details on the following days',
            child: content,
          );
  }

  String _factsLine(Map<String, Object?> d) {
    final f = jmap(d['facts']);
    final date = DateTime.parse('${d['date']}');
    const wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${wd[date.weekday - 1]} · ${tithiText(f)} · '
        '${valueLabel(f['nakshatra.name'])}';
  }

  Widget _dayRow(BuildContext context, Map<String, Object?> d, String a) {
    final theme = Theme.of(context);
    final v = jmap(jmap(d['verdicts'])[a]);
    final verdict = verdictOf(v['status'] as String?, v['reason'] as String?);
    return InkWell(
      onTap: widget.onPickDay == null
          ? null
          : () => widget.onPickDay!(DateTime.parse('${d['date']}')),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(readableDate('${d['date']}'),
                      style: theme.textTheme.titleSmall),
                  Text(_factsLine(d), style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(child: _status(context, '${d['date']}', a, verdict)),
          ],
        ),
      ),
    );
  }

  Widget _dayCard(BuildContext context, Map<String, Object?> d) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: widget.onPickDay == null
            ? null
            : () => widget.onPickDay!(DateTime.parse('${d['date']}')),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(readableDate('${d['date']}'),
                  style: theme.textTheme.titleSmall),
              Text(_factsLine(d), style: theme.textTheme.bodySmall),
              const SizedBox(height: 8),
              for (final a in widget.activities)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(activityLabel(a).name,
                            style: theme.textTheme.bodyMedium),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: _status(
                            context,
                            '${d['date']}',
                            a,
                            verdictOf(
                              jmap(jmap(d['verdicts'])[a])['status'] as String?,
                              jmap(jmap(d['verdicts'])[a])['reason'] as String?,
                            )),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The unified windows of [act] on [date] (local), or the per-text
  /// verdict while the scan is not in (only with the legacy sections on).
  Widget _status(BuildContext context, String date, String act, Verdict old) {
    final theme = Theme.of(context);
    final scan = widget.controller.unified;
    final a = jmap(jmap(scan?['activities'])[act]);
    final start = DateTime.tryParse('${scan?['start_date']}');
    final at = DateTime.tryParse(date);
    if (scan != null && a.isNotEmpty && start != null && at != null) {
      final i = DateTime.utc(at.year, at.month, at.day)
          .difference(DateTime.utc(start.year, start.month, start.day))
          .inDays;
      if (i >= 0 && i < (scan['days']! as int)) {
        final today = placeToday(scan);
        final ws = joinTouchingDay(a, scan, i);
        if (ws.isEmpty) {
          return const UStatusPill(UStatus.notNow, label: 'No window');
        }
        final st = ws
            .map(ustatusOfWindow)
            .reduce((x, y) => x.index <= y.index ? x : y);
        final times = ws
            .take(2)
            .map((w) => spanText(w, today, withDay: false))
            .join(', ');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            UStatusPill(st),
            Text(ws.length > 2 ? '$times +${ws.length - 2}' : times,
                textAlign: TextAlign.end, style: theme.textTheme.bodySmall),
          ],
        );
      }
    }
    if (!ActivityDetailScreen.showLegacySections) {
      return Text('…', style: theme.textTheme.bodySmall);
    }
    return VerdictPill(old);
  }
}
