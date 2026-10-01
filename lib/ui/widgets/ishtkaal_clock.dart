import 'package:flutter/material.dart';
import 'package:nirnay_flutter/ui/theme/app_theme.dart';

/// Ghati : Pala : Vipala elapsed since local sunrise.
class IshtkaalClock extends StatelessWidget {
  const IshtkaalClock({
    required this.parts,
    this.embedded = false,
    super.key,
  });

  final Map<String, dynamic> parts;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ghati = _unit(parts['ghati']);
    final pala = _unit(parts['pala']);
    final vipala = _unit(parts['vipala']);
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ishtkaal',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          'Elapsed since sunrise. 1 ghati = 24 min, 1 pala = 24 sec.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _dial(context, ghati, 'Ghati'),
            _colon(context),
            _dial(context, pala, 'Pala'),
            _colon(context),
            _dial(context, vipala, 'Vipala'),
          ],
        ),
      ],
    );
    if (embedded) return column;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: column,
    );
  }

  Widget _dial(BuildContext context, String value, String label) => Expanded(
        child: Column(
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                color: AppTheme.primaryColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
      );

  Widget _colon(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: Text(
          ':',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppTheme.secondaryColor,
              ),
        ),
      );

  static String _unit(Object? value) {
    final number = value is num ? value.toInt() : int.tryParse('$value') ?? 0;
    return number.toString().padLeft(2, '0');
  }
}
