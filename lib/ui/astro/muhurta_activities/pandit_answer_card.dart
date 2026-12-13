/// The panditji answer: verdict, the next three IST windows, and Why.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/cards.dart';
import 'activity_labels.dart';
import 'muhurta_activities_controller.dart';
import 'plain_source.dart';

class PanditAnswerCard extends StatefulWidget {
  const PanditAnswerCard({
    required this.controller,
    required this.activity,
    super.key,
  });

  final MuhurtaActivitiesController controller;
  final String activity;

  @override
  State<PanditAnswerCard> createState() => _PanditAnswerCardState();
}

class _PanditAnswerCardState extends State<PanditAnswerCard> {
  String? _lastSig;

  String _sig() {
    final c = widget.controller;
    return [
      widget.activity,
      '${c.almanacChecks}',
      '${c.people[widget.activity]}',
      '${c.lifeFacts[widget.activity]}',
      '${c.latitude}',
      '${c.longitude}',
      c.timezone,
      '${c.moment}',
      '${c.includeExtended}',
    ].join('|');
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_maybeScan);
    _maybeScan();
  }

  @override
  void didUpdateWidget(PanditAnswerCard old) {
    super.didUpdateWidget(old);
    if (old.activity != widget.activity) _maybeScan();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_maybeScan);
    super.dispose();
  }

  void _maybeScan() {
    final c = widget.controller;
    if (c.kernelPath == null || c.masaSystem == null) return;
    if (c.panditBusy) return;
    final sig = _sig();
    if (c.pandit != null &&
        c.panditActivity == widget.activity &&
        _lastSig == sig) {
      return;
    }
    _lastSig = sig;
    unawaited(c.runPanditScan(widget.activity));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = widget.controller;
    final r = c.panditActivity == widget.activity ? c.pandit : null;
    if (c.panditBusy && r == null) {
      return const _FirstAnswerProgress();
    }
    if (c.panditError != null && r == null) {
      return InfoCard(
        title: activityLabel(widget.activity).name,
        icon: Icons.error_outline,
        child: Text(c.panditError!),
      );
    }
    if (r == null) {
      return const SizedBox.shrink();
    }
    final v = Map<String, Object?>.from(r['verdict'] as Map? ?? const {});
    final status = '${v['status'] ?? ''}';
    final title = switch (status) {
      'doable' => 'Doable',
      'doable_with_caution' => 'Doable with a caution',
      _ => 'Not doable',
    };
    final windows = [
      for (final w in (r['windows'] as List? ?? const []))
        Map<String, Object?>.from(w as Map)
    ];
    final why = [
      for (final i in (v['why'] as List? ?? const []))
        Map<String, Object?>.from(i as Map)
    ];
    final rites = Map<String, Object?>.from(r['rites'] as Map? ?? const {});
    final addBirth = r['add_birth_details'] == true;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InfoCard(
            title: title,
            icon: status == 'doable'
                ? Icons.check_circle_outline
                : status == 'doable_with_caution'
                    ? Icons.warning_amber_outlined
                    : Icons.cancel_outlined,
            subtitle: activityLabel(widget.activity).name,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (v['ist'] != null)
                  Text('At ${_shortIst('${v['ist']}')} IST',
                      style: theme.textTheme.bodyMedium),
                if (addBirth)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('Add birth details for a personal answer.'),
                  ),
              ],
            ),
          ),
          if (windows.isNotEmpty)
            InfoCard(
              title: 'Next good windows',
              icon: Icons.schedule,
              subtitle: 'Exact start and end in IST',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < windows.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${i + 1}. ${_shortIst('${windows[i]['start_ist']}')}'
                        ' to ${_shortIst('${windows[i]['end_ist']}')}'
                        '${_pref(windows[i])}',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                ],
              ),
            ),
          if (why.isNotEmpty)
            InfoCard(
              title: 'Why',
              icon: Icons.menu_book_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final i in why.take(16))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '${i['caution'] == true ? '⚠' : (i['ok'] == true ? '✓' : '✗')} '
                        '${i['dimension']}: ${plainSource('${i['detail']}')}'
                        '${_work(i)}',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  if (why.length > 16)
                    Text('And ${why.length - 16} more conditions.',
                        style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          if (rites.length > 1)
            for (final e in rites.entries)
              _riteCard(
                  theme, e.key, Map<String, Object?>.from(e.value! as Map)),
        ],
      ),
    );
  }

  Widget _riteCard(ThemeData theme, String id, Map<String, Object?> rite) {
    final v = Map<String, Object?>.from(rite['verdict'] as Map? ?? const {});
    final wins = [
      for (final w in (rite['windows'] as List? ?? const []))
        Map<String, Object?>.from(w as Map)
    ];
    final status = '${v['status'] ?? ''}';
    final label = '${rite['label'] ?? id}';
    final title = switch (status) {
      'doable' => 'Doable',
      'doable_with_caution' => 'Doable with a caution',
      _ => 'Not doable',
    };
    return InfoCard(
      title: label,
      icon: Icons.account_tree_outlined,
      subtitle: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < wins.length && i < 3; i++)
            Text(
              '${_shortIst('${wins[i]['start_ist']}')} to '
              '${_shortIst('${wins[i]['end_ist']}')}',
              style: theme.textTheme.bodyMedium,
            ),
        ],
      ),
    );
  }
}

String _work(Map<String, Object?> i) {
  final t = plainSource('${i['text'] ?? ''}');
  if (t.isEmpty) return '';
  return ' ($t)';
}

String _pref(Map<String, Object?> w) {
  final p = w['preferred'];
  if (p is! List || p.isEmpty) return '';
  return ' — ${p.join(', ')}';
}

/// 2026-12-04T12:41:21+05:30 → 4 Dec 2026, 12:41
String _shortIst(String iso) {
  final m = RegExp(r'(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})').firstMatch(iso);
  if (m == null) return iso;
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
    'Dec',
  ];
  final month = months[int.parse(m.group(2)!) - 1];
  final day = int.parse(m.group(3)!);
  return '$day $month ${m.group(1)}, ${m.group(4)}:${m.group(5)}';
}

/// What the first answer for a place is doing, in plain words, with the time
/// it has taken so far. The same answer opens at once the next time.
class _FirstAnswerProgress extends StatefulWidget {
  const _FirstAnswerProgress();

  @override
  State<_FirstAnswerProgress> createState() => _FirstAnswerProgressState();
}

class _FirstAnswerProgressState extends State<_FirstAnswerProgress> {
  final _watch = Stopwatch()..start();
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  String get _stage {
    final s = _watch.elapsed.inSeconds;
    if (s < 10) return 'Looking for a good time in the next year';
    if (s < 40) return 'Working out the sky for every day of the year';
    return 'Checking every day against the rules';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_stage),
                const SizedBox(height: 4),
                Text(
                  '${_watch.elapsed.inSeconds} seconds so far. This takes '
                  'longest the first time for a place; after that it opens '
                  'at once.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
