import 'package:flutter/material.dart';

class TwilightPhasesCard extends StatelessWidget {
  final Map<String, dynamic> twilightData;

  const TwilightPhasesCard({super.key, required this.twilightData});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.wb_twilight_rounded, color: scheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Twilight Phases',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: scheme.primary,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildPhaseRow(context, 'Civil Twilight', twilightData['civil']),
            const Divider(),
            _buildPhaseRow(context, 'Nautical Twilight', twilightData['nautical']),
            const Divider(),
            _buildPhaseRow(context, 'Astronomical Twilight', twilightData['astronomical']),
          ],
        ),
      ),
    );
  }

  Widget _buildPhaseRow(BuildContext context, String name, dynamic data) {
    final scheme = Theme.of(context).colorScheme;
    final dawn = data?['dawn'] ?? 'N/A';
    final dusk = data?['dusk'] ?? 'N/A';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            name,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('Dawn: $dawn', style: Theme.of(context).textTheme.bodySmall),
              Text('Dusk: $dusk', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}
