import 'package:flutter/material.dart';

class SolarTransitsCard extends StatelessWidget {
  const SolarTransitsCard({required this.transitsData, super.key});
  final Map<String, dynamic> transitsData;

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
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.light_mode_rounded, color: Colors.orange),
                const SizedBox(width: 8),
                Text(
                  'Solar Transits',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.orange.shade800,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildTransitRow(context, 'Noon (Meridian)', transitsData['noon']),
            const Divider(),
            _buildTransitRow(
                context, 'Midnight (Nadir)', transitsData['midnight']),
          ],
        ),
      ),
    );
  }

  Widget _buildTransitRow(BuildContext context, String name, dynamic time) {
    final scheme = Theme.of(context).colorScheme;
    final timeStr =
        (time == null || time.toString().isEmpty) ? 'N/A' : time.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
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
          Text(
            timeStr,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }
}
