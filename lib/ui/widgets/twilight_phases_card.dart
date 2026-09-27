import 'package:flutter/material.dart';

class TwilightPhasesCard extends StatelessWidget {
  const TwilightPhasesCard({required this.twilightData, super.key});
  final Map<String, dynamic> twilightData;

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
            _buildPhaseRow(
                context, 'Civil Twilight (Dawn & Dusk)', twilightData['civil']),
            const Divider(),
            _buildPhaseRow(context, 'Nautical Twilight (Dawn & Dusk)',
                twilightData['nautical']),
            const Divider(),
            _buildPhaseRow(context, 'Astronomical Twilight (Dawn & Dusk)',
                twilightData['astronomical']),
          ],
        ),
      ),
    );
  }

  Widget _buildPhaseRow(BuildContext context, String name, dynamic data) {
    final scheme = Theme.of(context).colorScheme;
    final rawDawn = data is Map ? data['dawn'] : null;
    final rawDusk = data is Map ? data['dusk'] : null;
    final dawn = (rawDawn == null || rawDawn.toString().isEmpty)
        ? 'N/A'
        : rawDawn.toString();
    final dusk = (rawDusk == null || rawDusk.toString().isEmpty)
        ? 'N/A'
        : rawDusk.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                  child: Text('☀️ Dawn: $dawn',
                      style: Theme.of(context).textTheme.bodySmall)),
              const SizedBox(width: 12),
              Expanded(
                  child: Text('🌙 Dusk: $dusk',
                      style: Theme.of(context).textTheme.bodySmall)),
            ],
          ),
        ],
      ),
    );
  }
}
