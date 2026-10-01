import 'dart:async';

import 'package:flutter/material.dart';
import 'package:nirnay_flutter/src/engine/almanac/day_context.dart';
import 'package:nirnay_flutter/ui/theme/app_theme.dart';

/// Ghati : Pala : Vipala elapsed since local sunrise.
/// When [liveFrom] is set, the dials advance with the device clock.
class IshtkaalClock extends StatefulWidget {
  const IshtkaalClock({
    required this.parts,
    this.embedded = false,
    this.liveFrom,
    super.key,
  });

  final Map<String, dynamic> parts;
  final bool embedded;
  final DateTime? liveFrom;

  @override
  State<IshtkaalClock> createState() => _IshtkaalClockState();
}

class _IshtkaalClockState extends State<IshtkaalClock> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.liveFrom != null) {
      _timer = Timer.periodic(const Duration(milliseconds: 400), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void didUpdateWidget(IshtkaalClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.liveFrom == null) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(const Duration(milliseconds: 400), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Map<String, dynamic> get _parts {
    final sunrise = widget.liveFrom;
    if (sunrise == null) return widget.parts;
    final elapsed = DateTime.now().difference(sunrise);
    if (elapsed.isNegative || elapsed.inHours >= 26) return widget.parts;
    return DayContextEngine.ishtkaalParts(sunrise, DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final parts = _parts;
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
    if (widget.embedded) return column;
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
