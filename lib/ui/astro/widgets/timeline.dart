import 'package:flutter/material.dart';

import 'cards.dart' show LeveledExpansion;
import 'humanize.dart';
import 'kundli_chart.dart' show bodyShort, signNames, signShort;

/// One period on a timeline. [start]/[end] are on any shared numeric scale
/// (decimal years or ages); [startText]/[endText] are what the user sees.
class Period {
  const Period({
    required this.label,
    required this.start,
    required this.end,
    this.startText = '',
    this.endText = '',
    this.children = const [],
    this.detail,
  });

  final String label;
  final double start;
  final double end;
  final String startText;
  final String endText;
  final List<Period> children;
  final String? detail;

  bool contains(double t) => t >= start && t < end;
}

const List<Color> timelinePalette = [
  Color(0xFFC96A1B),
  Color(0xFF406B64),
  Color(0xFF7E57C2),
  Color(0xFF1E88E5),
  Color(0xFFD81B60),
  Color(0xFF43A047),
  Color(0xFF8D5B2A),
  Color(0xFF00897B),
  Color(0xFF6D4C41),
  Color(0xFF5C6BC0),
  Color(0xFFF4511E),
  Color(0xFF7CB342),
];

Color _colorFor(String label) => timelinePalette[
    label.codeUnits.fold<int>(0, (a, b) => a + b) % timelinePalette.length];

const _stripStyle = TextStyle(color: Colors.white, fontSize: 10);

/// Segment text that fits [width]: the full label, else its standard
/// abbreviation, else nothing (never a clipped word).
String stripLabel(String label, double width, TextStyle style) {
  double w(String t) => (TextPainter(
          text: TextSpan(text: t, style: style),
          textDirection: TextDirection.ltr,
          maxLines: 1)
        ..layout())
      .width;
  final full = displayText(label);
  if (w(full) <= width) {
    return full;
  }
  final i = signNames.indexOf(full);
  final short = bodyShort[full] ??
      (i >= 0
          ? signShort[i]
          : full.length > 2
              ? full.substring(0, 2)
              : full);
  if (w(short) <= width) {
    return short;
  }
  // Prefer a single letter to a blank segment so the strip stays readable.
  final one = short.isNotEmpty ? short[0] : (full.isNotEmpty ? full[0] : '');
  return w(one) <= width ? one : '';
}

/// Proportional strip of periods with a "now" marker.
class TimelineStrip extends StatelessWidget {
  const TimelineStrip(
      {required this.periods, super.key, this.now, this.height = 34});

  final List<Period> periods;
  final double? now;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (periods.isEmpty) {
      return const SizedBox.shrink();
    }
    final s0 = periods.first.start;
    final s1 = periods.last.end;
    final span = (s1 - s0) <= 0 ? 1.0 : s1 - s0;
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      return SizedBox(
        height: height + 14,
        child: Stack(
          children: [
            Row(
              children: [
                for (final p in periods)
                  Container(
                    width: w * (p.end - p.start) / span,
                    height: height,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _colorFor(p.label).withValues(
                          alpha: now != null && p.contains(now!) ? 1 : 0.55),
                      border: Border.all(color: Colors.white, width: 0.5),
                    ),
                    child: Text(
                      stripLabel(p.label, w * (p.end - p.start) / span - 4,
                          _stripStyle),
                      maxLines: 1,
                      softWrap: false,
                      style: _stripStyle,
                    ),
                  ),
              ],
            ),
            if (now != null && now! >= s0 && now! <= s1)
              Positioned(
                left: (w * (now! - s0) / span - 1).clamp(0, w - 2),
                top: 0,
                child: Column(
                  children: [
                    // Ticks at the edges keep the segment label readable.
                    Container(width: 2, height: 7, color: Colors.black87),
                    SizedBox(height: height - 14),
                    Container(width: 2, height: 7, color: Colors.black87),
                    const Text('now', style: TextStyle(fontSize: 9)),
                  ],
                ),
              ),
          ],
        ),
      );
    });
  }
}

/// Strip plus a nested, expandable list of periods.
class TimelineView extends StatelessWidget {
  const TimelineView(
      {required this.periods, super.key, this.now, this.depth = 0});

  final List<Period> periods;
  final double? now;

  /// Dasha level of [periods] (0 = Mahadasha).
  final int depth;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TimelineStrip(periods: periods, now: now),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(dashaLevelName(depth),
                style: Theme.of(context).textTheme.labelLarge),
          ),
          for (final p in periods)
            _PeriodTile(period: p, now: now, depth: 0, level: depth),
        ],
      );
}

class _PeriodTile extends StatelessWidget {
  const _PeriodTile(
      {required this.period,
      required this.depth,
      required this.level,
      this.now});

  final Period period;
  final double? now;

  /// Nesting inside this view: one expandable level at most.
  final int depth;

  /// Dasha level of [period] (0 = Mahadasha).
  final int level;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = now != null && period.contains(now!);
    final progress = active
        ? ((now! - period.start) / (period.end - period.start)).clamp(0.0, 1.0)
        : null;
    final title = Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
              color: _colorFor(period.label), shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            displayText(period.label),
            style: active
                ? theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w700)
                : theme.textTheme.bodyMedium,
          ),
        ),
        if (active)
          Icon(Icons.play_arrow_rounded,
              size: 16, color: theme.colorScheme.primary),
      ],
    );
    final sub = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(displayText('${period.startText} – ${period.endText}'),
            style: theme.textTheme.bodySmall),
        if (period.detail != null)
          Text(displayText(period.detail!), style: theme.textTheme.bodySmall),
        if (progress != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: LinearProgressIndicator(value: progress, minHeight: 4),
          ),
      ],
    );
    if (period.children.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(left: 16.0 * depth),
        child: ListTile(dense: true, title: title, subtitle: sub),
      );
    }
    if (depth >= 1) {
      // Deeper levels open on their own page instead of nesting further.
      return Padding(
        padding: EdgeInsets.only(left: 16.0 * depth),
        child: ListTile(
          dense: true,
          title: title,
          subtitle: sub,
          trailing: Tooltip(
            message: dashaLevelName(level + 1),
            child: const Icon(Icons.chevron_right),
          ),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                appBar: AppBar(
                  title: Text('${displayText(period.label)} · '
                      '${dashaLevelName(level + 1)}'),
                ),
                body: ListView(
                  padding: const EdgeInsets.all(8),
                  children: [
                    TimelineView(
                        periods: period.children, now: now, depth: level + 1),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(left: 12.0 * depth),
      child: LeveledExpansion(
        dense: true,
        initiallyExpanded: active,
        title: title,
        subtitle: sub,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(dashaLevelName(level + 1),
                  style: theme.textTheme.labelMedium),
            ),
          ),
          for (final c in period.children)
            _PeriodTile(
                period: c, now: now, depth: depth + 1, level: level + 1),
        ],
      ),
    );
  }
}
