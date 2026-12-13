import 'package:flutter/material.dart';

import 'humanize.dart';

/// Shared building blocks for record-style cards: one data row (a planet,
/// a house, a lagna …) shown as a header with an identity badge, status
/// pills for yes/no fields and a two- or three-column grid for the rest.
///
/// Replaces the old single-column "label over value" stack, which left most
/// of each card empty and showed barely two records per screen.

/// Labels that name the record a row describes; the first one found becomes
/// the card header.
const Set<String> recordIdentityLabels = {
  '',
  'planet',
  'body',
  'graha',
  'house',
  'bhava',
  'sign',
  'rashi',
  'name',
  'title',
  'yoga',
  'dasha',
  'period',
  'factor',
  'lagna',
  'point',
  'sphuta',
  'saham',
  'nakshatra',
  'varga',
  'chart',
  'lord',
  'item',
  'karaka',
  'aspect',
  'pair',
  'date',
};

/// Graha tints, chosen to read on the dark charcoal surface.
const Map<String, Color> bodyTints = {
  'Sun': Color(0xFFF2A33A),
  'Moon': Color(0xFFB9C8D8),
  'Mars': Color(0xFFE5674F),
  'Mercury': Color(0xFF5DBB7A),
  'Jupiter': Color(0xFFF3C94B),
  'Venus': Color(0xFFE79BC3),
  'Saturn': Color(0xFF7F8FD6),
  'Rahu': Color(0xFF8FA3A0),
  'Ketu': Color(0xFFB08968),
  'Uranus': Color(0xFF5FC3D1),
  'Neptune': Color(0xFF6D9EEB),
  'Pluto': Color(0xFFA77BCA),
  'Asc': Color(0xFF6CC18A),
  'Ascendant': Color(0xFF6CC18A),
  'Lagna': Color(0xFF6CC18A),
};

/// Short monogram for a body or other record name (`Sun` → `Su`,
/// `Bhava Lagna` → `BL`, `House 7` → `7`).
String recordMonogram(String name) {
  const short = {
    'Asc': 'As',
    'Ascendant': 'As',
    'Lagna': 'La',
    'Sun': 'Su',
    'Moon': 'Mo',
    'Mars': 'Ma',
    'Mercury': 'Me',
    'Jupiter': 'Ju',
    'Venus': 'Ve',
    'Saturn': 'Sa',
    'Rahu': 'Ra',
    'Ketu': 'Ke',
    'Uranus': 'Ur',
    'Neptune': 'Ne',
    'Pluto': 'Pl',
  };
  final t = name.trim();
  final s = short[t];
  if (s != null) return s;
  final digits = RegExp(r'\d+').firstMatch(t);
  if (digits != null && t.length <= 10) return digits[0]!;
  final words = t.split(RegExp(r'[\s/·\-]+')).where((w) => w.isNotEmpty);
  if (words.length >= 2) {
    return words.take(3).map((w) => w[0].toUpperCase()).join();
  }
  if (t.isEmpty) return '•';
  return t.length == 1 ? t.toUpperCase() : t.substring(0, 2);
}

/// Tint for a record badge: graha colour when known, otherwise primary.
Color recordTint(BuildContext context, String name) =>
    bodyTints[name.trim()] ?? Theme.of(context).colorScheme.primary;

/// `Pushkara · Bhaga` → `Pushkara Bhaga`, `Graha Samaya · Name` →
/// `Graha Samaya`: column labels built from nested keys read naturally.
String cleanRecordLabel(String label) {
  final l = displayText(label).trim();
  if (!l.contains(' · ')) return l;
  final parts = l.split(' · ').map((p) => p.trim()).toList();
  const generic = {'name', 'value', 'label', 'is active', 'active', 'status'};
  if (parts.length == 2 && generic.contains(parts.last.toLowerCase())) {
    return parts.first;
  }
  return parts.where((p) => p.isNotEmpty).join(' ');
}

/// Value kinds that get their own styling.
enum RecordValueKind { yes, no, empty, number, text }

final RegExp _numberish = RegExp(r'^[\-+−]?\d');

RecordValueKind recordValueKind(String v) {
  final t = v.trim();
  final l = t.toLowerCase();
  if (l == 'yes' || l == 'true') return RecordValueKind.yes;
  if (l == 'no' || l == 'false') return RecordValueKind.no;
  if (t.isEmpty || t == '—' || t == '-' || l == 'null') {
    return RecordValueKind.empty;
  }
  if (_numberish.hasMatch(t)) return RecordValueKind.number;
  return RecordValueKind.text;
}

/// Tone for an active flag or a named state.
enum StatusTone { good, caution, neutral, muted }

const _cautionWords = [
  'mrityu',
  'combust',
  'debilit',
  'enemy',
  'neecha',
  'dosha',
  'gandanta',
  'badhak',
  'malefic',
  'war',
  'defeat',
  'eclipse',
  'afflict',
  'weak',
  'maraka',
  'dusthana',
  'peeda',
  'dukha',
  'death',
  'fall',
  'bad',
  'inauspicious',
];

const _goodWords = [
  'pushkara',
  'exalt',
  'uccha',
  'own',
  'moolatrikona',
  'vargottama',
  'friend',
  'benefic',
  'strong',
  'yogakaraka',
  'auspicious',
  'good',
  'digbala',
  'kendra',
  'trikona',
];

/// Caution words beat good ones ("inauspicious" contains "auspicious").
StatusTone toneFor(String text) {
  final l = text.toLowerCase();
  for (final w in _cautionWords) {
    if (l.contains(w)) return StatusTone.caution;
  }
  for (final w in _goodWords) {
    if (l.contains(w)) return StatusTone.good;
  }
  return StatusTone.neutral;
}

/// Foreground colour for a tone on the current theme.
Color toneColor(BuildContext context, StatusTone tone) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  final scheme = Theme.of(context).colorScheme;
  return switch (tone) {
    StatusTone.good => dark ? const Color(0xFF6FCF97) : const Color(0xFF2E7D4F),
    StatusTone.caution =>
      dark ? const Color(0xFFF08A6C) : const Color(0xFFC4472B),
    StatusTone.neutral =>
      dark ? const Color(0xFFF2B35B) : const Color(0xFFB0660F),
    StatusTone.muted => scheme.onSurfaceVariant,
  };
}

/// Round identity badge with a monogram in the body's tint.
class RecordBadge extends StatelessWidget {
  const RecordBadge({required this.name, super.key, this.size = 34});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = recordTint(context, name);
    final mono = recordMonogram(name);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c.withValues(alpha: 0.18),
        border: Border.all(color: c.withValues(alpha: 0.65), width: 1.2),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            mono,
            maxLines: 1,
            softWrap: false,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              color: c,
              fontWeight: FontWeight.w800,
              fontSize: mono.length > 2 ? size * 0.3 : size * 0.38,
              letterSpacing: -0.2,
            ),
          ),
        ),
      ),
    );
  }
}

/// Small tinted pill: a flag, a dignity or a house number.
class TonePill extends StatelessWidget {
  const TonePill({
    required this.label,
    super.key,
    this.tone = StatusTone.neutral,
    this.icon,
    this.filled = true,
    this.trailing,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;
  final bool filled;

  /// Optional second word, shown bolder (the `Yes` / `No` of a flag).
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = toneColor(context, tone);
    final muted = tone == StatusTone.muted;
    final fg = muted ? theme.colorScheme.onSurfaceVariant : c;
    final style = theme.textTheme.labelMedium?.copyWith(
      color: muted ? fg.withValues(alpha: 0.85) : fg,
      fontWeight: muted ? FontWeight.w500 : FontWeight.w700,
      height: 1.2,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: filled && !muted
            ? c.withValues(alpha: 0.16)
            : theme.colorScheme.surface.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: muted
              ? theme.colorScheme.outlineVariant.withValues(alpha: 0.7)
              : c.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: label),
                if (trailing != null)
                  TextSpan(
                    text: '  $trailing',
                    style: TextStyle(
                      fontWeight: muted ? FontWeight.w600 : FontWeight.w800,
                    ),
                  ),
              ]),
              softWrap: true,
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}

/// A yes/no field as a pill: active flags are tinted with a check, inactive
/// ones stay muted with a cross, and both keep their `Yes` / `No` word.
class FlagPill extends StatelessWidget {
  const FlagPill({required this.label, required this.active, super.key});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final tone = active ? toneFor(label) : StatusTone.muted;
    return TonePill(
      label: label,
      trailing: active ? 'Yes' : 'No',
      tone: tone,
      icon: active ? Icons.check_circle_rounded : Icons.remove_circle_outline,
    );
  }
}

/// Yes/no fields of one record: every active flag as a tinted pill; the
/// inactive ones as muted pills, or, when there are many, one muted
/// "No  A · B · C" line so the card stays short. Every field is listed.
class FlagSet extends StatelessWidget {
  const FlagSet({required this.active, required this.inactive, super.key});

  final List<String> active;
  final List<String> inactive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final compact = inactive.length >= 4;
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (active.isNotEmpty || (!compact && inactive.isNotEmpty))
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final l in active) FlagPill(label: l, active: true),
              if (!compact)
                for (final l in inactive) FlagPill(label: l, active: false),
            ],
          ),
        if (compact) ...[
          if (active.isNotEmpty) const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(Icons.remove_circle_outline,
                    size: 14, color: muted.withValues(alpha: 0.8)),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text.rich(
                  TextSpan(children: [
                    const TextSpan(
                        text: 'No  ',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                    TextSpan(text: inactive.join(' · ')),
                  ]),
                  softWrap: true,
                  style: theme.textTheme.bodySmall?.copyWith(
                      color: muted.withValues(alpha: 0.9), height: 1.35),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Compact label/value grid: two or three cells per row (one at very large
/// text), long values take a full row. Values wrap; nothing is cut.
class MetaGrid extends StatelessWidget {
  const MetaGrid({
    required this.items,
    super.key,
    this.colors = const {},
    this.minCellWidth = 118,
  });

  final List<(String, String)> items;

  /// Optional background tint per item index (from a table's cellColor).
  final Map<int, Color> colors;
  final double minCellWidth;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    // Short values (numbers, single words) fit three to a row on a phone.
    final short = items.every((i) => i.$2.length <= 10 && i.$1.length <= 14);
    final minW = short ? minCellWidth * 0.8 : minCellWidth;
    return LayoutBuilder(builder: (context, c) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final cols = (c.maxWidth / (minW * scale)).floor().clamp(1, 3);
      const gap = 8.0;
      final cell = (c.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: 8,
        children: [
          for (var i = 0; i < items.length; i++)
            SizedBox(
              width: _wide(items[i].$2, cols) ? c.maxWidth : cell,
              child: _MetaCell(
                label: items[i].$1,
                value: items[i].$2,
                tint: colors[i],
              ),
            ),
        ],
      );
    });
  }

  static bool _wide(String v, int cols) =>
      cols > 1 && (v.contains('\n') || v.length > (cols == 3 ? 22 : 30));
}

/// `own` → `Own`: a lone lower-case word reads as a raw value otherwise.
String _capitalised(String v) => RegExp(r'^[a-z][a-z]*$').hasMatch(v)
    ? v[0].toUpperCase() + v.substring(1)
    : v;

class _MetaCell extends StatelessWidget {
  const _MetaCell({required this.label, required this.value, this.tint});

  final String label;
  final String value;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kind = recordValueKind(value);
    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.85),
      letterSpacing: 0.6,
      fontWeight: FontWeight.w600,
      height: 1.2,
    );
    final valueStyle = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
      height: 1.3,
      color: kind == RecordValueKind.empty
          ? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6)
          : null,
      fontFeatures: kind == RecordValueKind.number
          ? const [FontFeature.tabularFigures()]
          : null,
    );
    final lines = value.split('\n').map((l) => l.trimRight()).toList();
    while (lines.length > 1 && lines.last.isEmpty) {
      lines.removeLast();
    }
    Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label.toUpperCase(), softWrap: true, style: labelStyle),
        const SizedBox(height: 2),
        if (kind == RecordValueKind.yes || kind == RecordValueKind.no)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: TonePill(
              label: value.trim(),
              tone: kind == RecordValueKind.yes
                  ? toneFor(label)
                  : StatusTone.muted,
              icon: kind == RecordValueKind.yes
                  ? Icons.check_circle_rounded
                  : Icons.remove_circle_outline,
            ),
          )
        else
          for (final l in lines)
            Text(l.isEmpty ? '—' : _capitalised(displayText(l)),
                softWrap: true, style: valueStyle),
      ],
    );
    if (tint != null) {
      body = Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: tint!.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(8),
        ),
        child: body,
      );
    }
    return body;
  }
}

/// Card shell shared by every record card: tinted header strip, divider,
/// body.
class RecordCardShell extends StatelessWidget {
  const RecordCardShell({
    required this.header,
    required this.children,
    super.key,
    this.accent,
  });

  final Widget header;
  final List<Widget> children;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = accent ?? theme.colorScheme.primary;
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                a.withValues(alpha: 0.13),
                a.withValues(alpha: 0.02),
              ]),
              border: Border(
                bottom: BorderSide(
                    color: theme.colorScheme.outlineVariant
                        .withValues(alpha: 0.35)),
              ),
            ),
            child: header,
          ),
          if (children.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    children[i],
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Header row: badge, bold title, optional subtitle and trailing pill.
class RecordHeader extends StatelessWidget {
  const RecordHeader({
    required this.title,
    super.key,
    this.subtitle,
    this.trailing,
    this.badge = true,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        if (badge) ...[
          RecordBadge(name: title),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(displayText(title),
                  softWrap: true,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800, height: 1.2)),
              if (subtitle != null && subtitle!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(displayText(subtitle!),
                      softWrap: true,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      )),
                ),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}

/// `H7` pill for a house number.
class HousePill extends StatelessWidget {
  const HousePill({required this.house, super.key});

  final String house;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme.primary;
    final n = int.tryParse(house.trim());
    return Tooltip(
      message: 'House $house',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: c.withValues(alpha: 0.5)),
        ),
        child: Text(
          n == null ? 'House $house' : 'H$n',
          style: theme.textTheme.labelLarge?.copyWith(
            color: c,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

/// Lays record cards out one to three across (by available width). Rows
/// are top-aligned: no intrinsic-height pass, so long lists stay fast.
class RecordCardGrid extends StatelessWidget {
  const RecordCardGrid({
    required this.children,
    super.key,
    this.minCardWidth = 330,
    this.spacing = 8,
    this.equalHeight = false,
  });

  final List<Widget> children;
  final double minCardWidth;
  final double spacing;

  /// Stretch cards in a row to the tallest one. Only for children without
  /// a LayoutBuilder (which cannot report intrinsic sizes).
  final bool equalHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final cols = (c.maxWidth / (minCardWidth * scale)).floor().clamp(1, 3);
        if (cols == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(height: spacing),
                children[i],
              ],
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i += cols) ...[
              if (i > 0) SizedBox(height: spacing),
              _row(
                Row(
                  crossAxisAlignment: equalHeight
                      ? CrossAxisAlignment.stretch
                      : CrossAxisAlignment.start,
                  children: [
                    for (var j = 0; j < cols; j++) ...[
                      if (j > 0) SizedBox(width: spacing),
                      Expanded(
                        child: i + j < children.length
                            ? children[i + j]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      });

  Widget _row(Widget row) => equalHeight ? IntrinsicHeight(child: row) : row;
}

/// One table row as a record card. The identity column becomes the header
/// (with sign / degree as subtitle and a house pill), yes/no columns become
/// flag pills, and every other column goes into a [MetaGrid]. Every column
/// is shown; none is dropped.
class RecordCard extends StatelessWidget {
  const RecordCard({
    required this.columns,
    required this.row,
    super.key,
    this.cellColor,
    this.identityColumn,
  });

  final List<String> columns;
  final List<String> row;
  final Color? Function(int col, String value)? cellColor;

  /// Column that names the record, picked across all rows by
  /// [pickIdentityColumn]; null picks from this row alone.
  final int? identityColumn;

  /// The column that best names each row of a table: the first identity-like
  /// column whose values differ from row to row (a "Planet" column that says
  /// "Sun" on every row of Sun's varga table names nothing), else the first
  /// short column with distinct values, else the per-row choice.
  static int? pickIdentityColumn(
      List<String> columns, List<List<String>> rows) {
    if (rows.length < 2) return null;
    final labels = [for (final c in columns) cleanRecordLabel(c).toLowerCase()];
    bool usable(int c) {
      final vals = [for (final r in rows) r.elementAtOrNull(c)?.trim() ?? ''];
      if (vals.any((v) => v.isEmpty || v.length > 48 || v.contains('\n'))) {
        return false;
      }
      return vals.toSet().length == vals.length;
    }

    for (var c = 0; c < columns.length; c++) {
      if (recordIdentityLabels.contains(labels[c]) && usable(c)) return c;
    }
    for (var c = 0; c < columns.length && c < 3; c++) {
      final kinds = {
        for (final r in rows) recordValueKind(c < r.length ? r[c] : '')
      };
      if (kinds.length == 1 &&
          kinds.first == RecordValueKind.text &&
          usable(c)) {
        return c;
      }
    }
    return null;
  }

  String _at(int c) => c < row.length ? row[c] : '';

  static int? _identity(List<String> labels, List<String> row) {
    for (var c = 0; c < labels.length; c++) {
      final l = labels[c].trim().toLowerCase();
      final v = c < row.length ? row[c].trim() : '';
      if (recordIdentityLabels.contains(l) &&
          v.isNotEmpty &&
          v.length <= 48 &&
          !v.contains('\n')) {
        return c;
      }
    }
    final v0 = row.isEmpty ? '' : row.first.trim();
    if (v0.isNotEmpty && v0.length <= 32 && !v0.contains('\n')) return 0;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final labels = [for (final c in columns) cleanRecordLabel(c)];
    final lower = [for (final l in labels) l.toLowerCase()];
    final id = identityColumn ?? _identity(labels, row);
    final used = <int>{if (id != null) id};

    int? find(bool Function(String l) test) {
      for (var c = 0; c < labels.length; c++) {
        if (!used.contains(c) && test(lower[c])) return c;
      }
      return null;
    }

    bool shortValue(int? c) {
      if (c == null) return false;
      final v = _at(c).trim();
      return v.isNotEmpty && v != '—' && v.length <= 28 && !v.contains('\n');
    }

    // Subtitle: sign and degree when present and short.
    final signCol = find((l) => l == 'sign' || l == 'rashi');
    final sign =
        shortValue(signCol) && cellColor?.call(signCol!, _at(signCol)) == null
            ? signCol
            : null;
    if (sign != null) used.add(sign);
    final degCol = find((l) =>
        l == 'degree' ||
        l == 'degree (dms)' ||
        l == 'longitude' ||
        l == 'dms' ||
        l == 'position');
    final deg =
        shortValue(degCol) && cellColor?.call(degCol!, _at(degCol)) == null
            ? degCol
            : null;
    if (deg != null) used.add(deg);
    final houseCol = find((l) => l == 'house' || l == 'bhava');
    final house = houseCol != null &&
            int.tryParse(_at(houseCol).trim()) != null &&
            cellColor?.call(houseCol, _at(houseCol)) == null
        ? houseCol
        : null;
    if (house != null) used.add(house);

    final flags = <int>[];
    final meta = <int>[];
    for (var c = 0; c < columns.length; c++) {
      if (used.contains(c)) continue;
      final k = recordValueKind(_at(c));
      // Yes/no cells are flags even when the table tints them: the pill
      // carries the highlight.
      if ((k == RecordValueKind.yes || k == RecordValueKind.no) &&
          labels[c].isNotEmpty) {
        flags.add(c);
      } else {
        meta.add(c);
      }
    }

    // A record of flags plus one short named state ("Graha Samaya:
    // Santosha") carries that state in its header instead of a grid row.
    int? named;
    if (flags.isNotEmpty &&
        meta.length == 1 &&
        sign == null &&
        deg == null &&
        recordValueKind(_at(meta.first)) == RecordValueKind.text &&
        shortValue(meta.first) &&
        labels[meta.first].isNotEmpty &&
        cellColor?.call(meta.first, _at(meta.first)) == null) {
      named = meta.removeAt(0);
    }
    final title = id == null ? '' : _at(id).trim();
    final subtitle = [
      if (sign != null) _at(sign).trim(),
      if (deg != null) _at(deg).trim(),
      if (named != null) '${labels[named]}: ${_at(named).trim()}',
    ].join(' · ');
    final colors = <int, Color>{};
    final items = <(String, String)>[];
    for (final c in meta) {
      final color = cellColor?.call(c, _at(c));
      if (color != null) colors[items.length] = color;
      items.add((labels[c].isEmpty ? 'Value' : labels[c], _at(c)));
    }
    // Active flags first so they stand out; inactive ones follow, muted.
    final activeFlags = [
      for (final c in flags)
        if (recordValueKind(_at(c)) == RecordValueKind.yes) c
    ];
    final idleFlags = [
      for (final c in flags)
        if (recordValueKind(_at(c)) != RecordValueKind.yes) c
    ];
    return RecordCardShell(
      accent: title.isEmpty ? null : bodyTints[title],
      header: title.isEmpty
          ? Text(labels.isEmpty ? '' : labels.first,
              style: Theme.of(context).textTheme.titleSmall)
          : RecordHeader(
              title: title,
              subtitle: subtitle.isEmpty ? null : subtitle,
              trailing: house == null ? null : HousePill(house: _at(house)),
            ),
      children: [
        if (flags.isNotEmpty)
          FlagSet(
            active: [for (final c in activeFlags) labels[c]],
            inactive: [for (final c in idleFlags) labels[c]],
          ),
        if (items.isNotEmpty) MetaGrid(items: items, colors: colors),
      ],
    );
  }
}
