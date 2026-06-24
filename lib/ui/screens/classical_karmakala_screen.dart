import 'package:flutter/material.dart';

class ClassicalKarmakalaScreen extends StatelessWidget {
  final Map<String, dynamic> karmakalaData;

  const ClassicalKarmakalaScreen({super.key, required this.karmakalaData});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final keys = karmakalaData.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Classical Karmakala'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: keys.length,
        itemBuilder: (context, index) {
          final key = keys[index];
          final periods = karmakalaData[key] as List;

          if (periods.isEmpty) {
            return const SizedBox.shrink();
          }

          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _formatKey(key),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scheme.primary,
                        ),
                  ),
                  const SizedBox(height: 12),
                  ...periods.map((period) {
                    final start = period['start_time'] ?? 'N/A';
                    final end = period['end_time'] ?? 'N/A';
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Row(
                        children: [
                          Icon(Icons.access_time_rounded,
                              size: 16, color: scheme.onSurfaceVariant),
                          const SizedBox(width: 8),
                          Text(
                            '$start - $end',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurface,
                                ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatKey(String key) {
    final words = key.split('_');
    return words.map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '').join(' ');
  }
}
