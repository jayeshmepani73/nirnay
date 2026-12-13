import 'dart:async';

import 'package:flutter/material.dart';
import 'package:nirnay_flutter/src/engine/almanac/day_context.dart';
import 'package:nirnay_flutter/ui/theme/app_theme.dart';

/// Ghati : Pala : Vipala elapsed using dynamic 30-Ghati and 60-Ghati Vedic timekeeping.
/// When [liveFrom] is set, the dials advance in real-time with astronomical sunrise/sunset.
class IshtkaalClock extends StatefulWidget {
  const IshtkaalClock({
    required this.parts,
    this.parts60,
    this.embedded = false,
    this.liveFrom,
    this.sunset,
    this.nextSunrise,
    super.key,
  });

  final Map<String, dynamic> parts;
  final Map<String, dynamic>? parts60;
  final bool embedded;
  final DateTime? liveFrom;
  final DateTime? sunset;
  final DateTime? nextSunrise;

  @override
  State<IshtkaalClock> createState() => _IshtkaalClockState();
}

class _IshtkaalClockState extends State<IshtkaalClock> {
  Timer? _timer;
  int _selectedClockIndex = 0; // 0 = Both, 1 = 30-Ghati, 2 = 60-Ghati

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

  (Map<String, dynamic>, Map<String, dynamic>) get _currentParts {
    final sunrise = widget.liveFrom;
    if (sunrise == null) {
      final p30 = widget.parts;
      final p60 = widget.parts60 ??
          (widget.parts.containsKey('Ishtkaal_60_Parts')
              ? widget.parts['Ishtkaal_60_Parts'] as Map<String, dynamic>
              : widget.parts);
      return (p30, p60);
    }

    final now = DateTime.now();
    final elapsed = now.difference(sunrise);
    if (elapsed.isNegative || elapsed.inHours >= 26) {
      return (widget.parts, widget.parts60 ?? widget.parts);
    }

    final p30 = DayContextEngine.ishtkaal30Parts(
      sunrise: sunrise,
      moment: now,
      sunset: widget.sunset,
      nextSunrise: widget.nextSunrise,
    );
    final p60 = DayContextEngine.ishtkaal60Parts(
      sunrise: sunrise,
      moment: now,
      nextSunrise: widget.nextSunrise,
    );
    return (p30, p60);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (parts30, parts60) = _currentParts;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vedic Time (Dynamic Ishtakala)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Astronomical dynamic ghati · no static 24-minute approximation',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ],
            )),
          ],
        ),
        const SizedBox(height: 12),
        // Segmented Switcher
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 0, label: Text('Both Clocks')),
            ButtonSegment(value: 1, label: Text('30-Ghati (Ritual)')),
            ButtonSegment(value: 2, label: Text('60-Ghati (Kundali)')),
          ],
          selected: {_selectedClockIndex},
          onSelectionChanged: (set) {
            setState(() {
              _selectedClockIndex = set.first;
            });
          },
        ),
        const SizedBox(height: 14),
        if (_selectedClockIndex == 0 || _selectedClockIndex == 1) ...[
          _clockCard(
            context,
            title: '30-Ghati Dynamic Clock',
            badge: 'Rituals & Muhurta',
            badgeColor: AppTheme.primaryColor,
            subtitle:
                'Dinamana (Sunrise to Sunset) = 30 Ghati · Ratrimana = 30 Ghati (Sunset is 30:00:00)',
            parts: parts30,
          ),
        ],
        if (_selectedClockIndex == 0) const SizedBox(height: 12),
        if (_selectedClockIndex == 0 || _selectedClockIndex == 2) ...[
          _clockCard(
            context,
            title: '60-Ghati Dynamic Clock',
            badge: 'Kundali & Astrology',
            badgeColor: AppTheme.secondaryColor,
            subtitle:
                'Full Ahoratri (Sunrise to next Sunrise) = 60 Ghati (Kundali birth time reckoning)',
            parts: parts60,
          ),
        ],
      ],
    );

    if (widget.embedded) return content;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: content,
    );
  }

  Widget _clockCard(
    BuildContext context, {
    required String title,
    required String badge,
    required Color badgeColor,
    required String subtitle,
    required Map<String, dynamic> parts,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final ghati = _unit(parts['ghati']);
    final pala = _unit(parts['pala']);
    final vipala = _unit(parts['vipala']);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badge,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: badgeColor,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _dial(context, ghati, 'Ghati', badgeColor),
              _colon(context),
              _dial(context, pala, 'Pala', badgeColor),
              _colon(context),
              _dial(context, vipala, 'Vipala', badgeColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dial(
    BuildContext context,
    String value,
    String label,
    Color color,
  ) =>
      Expanded(
        child: Column(
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
      );

  Widget _colon(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Text(
          ':',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Theme.of(context).colorScheme.outline,
                fontWeight: FontWeight.w700,
              ),
        ),
      );

  static String _unit(Object? value) {
    final number = value is num ? value.toInt() : int.tryParse('$value') ?? 0;
    return number.toString().padLeft(2, '0');
  }
}
