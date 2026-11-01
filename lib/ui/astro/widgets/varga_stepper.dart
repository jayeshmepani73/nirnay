import 'package:flutter/material.dart';

import '../kundli_controller.dart';
import 'time_stepper.dart';

/// Order of a varga name such as `D9` or `D60` (unknown names last).
int vargaOrder(String v) =>
    int.tryParse(v.replaceAll(RegExp('[^0-9]'), '')) ?? 999;

/// Previous / next through the divisional charts (D1 … D60), with the
/// current one and its position, plus a menu to jump to any of them.
class VargaStepper extends StatelessWidget {
  const VargaStepper({
    required this.vargas,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<String> vargas;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final list = [...vargas]
      ..sort((a, b) => vargaOrder(a).compareTo(vargaOrder(b)));
    final i = list.indexOf(selected);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          children: [
            IconButton.filledTonal(
              tooltip: i > 0 ? 'Previous: ${list[i - 1]}' : null,
              onPressed: i > 0 ? () => onSelected(list[i - 1]) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: PopupMenuButton<String>(
                tooltip: 'Choose a divisional chart',
                onSelected: onSelected,
                itemBuilder: (_) => [
                  for (final v in list) PopupMenuItem(value: v, child: Text(v)),
                ],
                child: Column(
                  children: [
                    Text(selected,
                        style: theme.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    Text('${i + 1} of ${list.length} · tap to choose',
                        style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            IconButton.filledTonal(
              tooltip:
                  i >= 0 && i < list.length - 1 ? 'Next: ${list[i + 1]}' : null,
              onPressed: i >= 0 && i < list.length - 1
                  ? () => onSelected(list[i + 1])
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }
}

/// Birth-time fine tuner, as in the web UI: steps of 1, 5 and 15 minutes
/// and 1 and 3 hours either way, the offset, the adjusted time and a reset.
/// The charts recompute for the adjusted time; the saved report is kept.
class BirthTimeTuner extends StatelessWidget {
  const BirthTimeTuner({required this.controller, super.key});

  final KundliController controller;

  static const steps = [
    (Duration(minutes: 1), '1m'),
    (Duration(minutes: 5), '5m'),
    (Duration(minutes: 15), '15m'),
    (Duration(hours: 1), '1h'),
    (Duration(hours: 3), '3h'),
  ];

  static String offsetText(Duration d) {
    if (d == Duration.zero) return '0m';
    final sign = d.isNegative ? '−' : '+';
    final m = d.inMinutes.abs();
    return m >= 60 ? '$sign${m ~/ 60}h ${m % 60}m' : '$sign${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final theme = Theme.of(context);
    final t = c.adjustedBirth;
    String two(int v) => '$v'.padLeft(2, '0');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.tune, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Birth time fine tuner',
                      style: theme.textTheme.titleSmall),
                ),
                if (c.rectifyBusy)
                  const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2)),
              ],
            ),
            const SizedBox(height: 4),
            Text(
                'Offset ${offsetText(c.birthOffset)} · '
                '${TimeStepper.label(t)}:${two(t.second)}',
                style: theme.textTheme.bodyMedium),
            if (c.rectifyError != null)
              Text(c.rectifyError!,
                  style: TextStyle(color: theme.colorScheme.error)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (d, l) in steps.reversed)
                  OutlinedButton(
                      onPressed: () => c.stepBirth(-d), child: Text('−$l')),
                for (final (d, l) in steps)
                  OutlinedButton(
                      onPressed: () => c.stepBirth(d), child: Text('+$l')),
                TextButton.icon(
                  onPressed: c.birthOffset == Duration.zero
                      ? null
                      : () => c.setBirthOffset(Duration.zero),
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Reset to birth time'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
