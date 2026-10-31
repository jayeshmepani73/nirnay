import 'package:flutter/material.dart';

/// Snapshot-time controls: ±1 min, 15 min, 30 min, 1 h, 6 h and 12 h,
/// a reset to now and a custom date and time.
class TimeStepper extends StatelessWidget {
  const TimeStepper({
    required this.time,
    required this.onChanged,
    super.key,
    this.busy = false,
    this.caption,
  });

  /// The snapshot; null means now.
  final DateTime? time;

  /// Called with the new snapshot, or null for now.
  final ValueChanged<DateTime?> onChanged;
  final bool busy;
  final String? caption;

  static const steps = [
    (Duration(minutes: 1), '1m'),
    (Duration(minutes: 15), '15m'),
    (Duration(minutes: 30), '30m'),
    (Duration(hours: 1), '1h'),
    (Duration(hours: 6), '6h'),
    (Duration(hours: 12), '12h'),
  ];

  static String label(DateTime t) {
    String two(int v) => '$v'.padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} '
        '${two(t.hour)}:${two(t.minute)}';
  }

  Future<void> _pick(BuildContext context) async {
    final base = time ?? DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(1800),
      lastDate: DateTime(2150),
    );
    if (d == null || !context.mounted) {
      return;
    }
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(base));
    if (t == null) {
      return;
    }
    onChanged(DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = time ?? DateTime.now();
    Widget step(Duration d, String text, int sign) => ActionChip(
          label: Text('${sign < 0 ? '−' : '+'}$text'),
          visualDensity: VisualDensity.compact,
          onPressed: () => onChanged(base.add(d * sign)),
        );
    return Card(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(Icons.schedule, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(time == null ? 'Now' : label(time!),
                        style: theme.textTheme.titleMedium),
                    if (caption != null)
                      Text(caption!, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              if (busy)
                const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2)),
              IconButton(
                tooltip: 'Pick date and time',
                icon: const Icon(Icons.edit_calendar),
                onPressed: () => _pick(context),
              ),
              IconButton(
                tooltip: 'Reset to now',
                icon: const Icon(Icons.restore),
                onPressed: time == null ? null : () => onChanged(null),
              ),
            ]),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final (d, t) in steps.reversed) step(d, t, -1),
                for (final (d, t) in steps) step(d, t, 1),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
