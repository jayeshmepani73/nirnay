import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

bool _containsNow(Map<String, dynamic> item) {
  final start = item['start'];
  final end = item['end'];
  if (start is! DateTime || end is! DateTime) return false;
  final now = DateTime.now();
  return !now.isBefore(start) && now.isBefore(end);
}

class MuhurtaTableTab extends StatelessWidget {
  const MuhurtaTableTab({required this.items, required this.title, super.key});
  final List<Map<String, dynamic>> items;
  final String title;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const Center(child: Text('Data not available'));
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = items[index];
        final active = _containsNow(item);
        final name =
            item['name'] ?? item['sign_name'] ?? item['sign'] ?? 'Unknown';
        final type = (item['nature'] ?? item['type'] ?? 'neutral')
            .toString()
            .toLowerCase();

        var startTime = '--:--';
        if (item['start'] is DateTime) {
          startTime =
              DateFormat('dd MMM, hh:mm a').format(item['start'] as DateTime);
        } else if (item['start'] is String) {
          startTime = DateFormat('dd MMM, hh:mm a')
              .format(DateTime.parse(item['start'] as String));
        } else {
          startTime =
              (item['start_time'] ?? item['start_iso'] ?? '--:--').toString();
        }

        var endTime = '--:--';
        if (item['end'] is DateTime) {
          endTime =
              DateFormat('dd MMM, hh:mm a').format(item['end'] as DateTime);
        } else if (item['end'] is String) {
          endTime = DateFormat('dd MMM, hh:mm a')
              .format(DateTime.parse(item['end'] as String));
        } else {
          endTime = (item['end_time'] ?? item['end_iso'] ?? '--:--').toString();
        }

        var cardColor = Theme.of(context).colorScheme.surfaceContainerHighest;
        var textColor = Theme.of(context).colorScheme.onSurface;

        if (type == 'auspicious' || type == 'very auspicious') {
          cardColor = Colors.green.withValues(alpha: 0.1);
          textColor = Colors.green.shade700;
        } else if (type == 'inauspicious') {
          cardColor = Colors.red.withValues(alpha: 0.1);
          textColor = Colors.red.shade700;
        }

        return Container(
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? const Color(0xFFC96A1B) : Colors.transparent,
              width: active ? 2 : 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (active)
                      Text(
                        'Now',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: const Color(0xFFC96A1B),
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    Text(
                      name.toString(),
                      softWrap: true,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '$startTime – $endTime',
                  softWrap: true,
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
