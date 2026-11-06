import 'package:flutter/material.dart';

import 'humanize.dart';

/// Titled card with optional icon, subtitle and trailing action.
class InfoCard extends StatelessWidget {
  const InfoCard({
    required this.title,
    required this.child,
    super.key,
    this.icon,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 16),
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(displayText(title),
                          style: theme.textTheme.titleMedium),
                      if (subtitle != null)
                        Text(displayText(subtitle!),
                            style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 10),
            // Nothing collapses inside a card: sections show inline.
            AccordionLevel(level: AccordionLevel.max, child: child),
          ],
        ),
      ),
    );
  }
}

/// One headline number or value with a label.
class StatTile extends StatelessWidget {
  const StatTile({
    required this.label,
    required this.value,
    super.key,
    this.caption,
    this.color,
    this.icon,
  });

  final String label;
  final String value;
  final String? caption;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: c),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  displayText(label),
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            displayText(value),
            softWrap: true,
            style: theme.textTheme.titleMedium
                ?.copyWith(color: c, fontWeight: FontWeight.w700),
          ),
          if (caption != null)
            Text(
              displayText(caption!),
              softWrap: true,
              style: theme.textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}

/// Columns for a row of cards: one to three, fewer on a narrow screen or
/// with large text, so labels wrap instead of being cut.
int cardColumns(BuildContext context, double width, {double minWidth = 150}) {
  final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
  return (width / (minWidth * scale)).floor().clamp(1, 3);
}

/// Cards in rows of one to three (see [cardColumns]); the cards in a row
/// share the tallest card's height.
class CardRows extends StatelessWidget {
  const CardRows({
    required this.children,
    super.key,
    this.minWidth = 150,
    this.spacing = 8,
  });

  final List<Widget> children;
  final double minWidth;
  final double spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) {
          final cols = cardColumns(context, c.maxWidth, minWidth: minWidth);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i += cols) ...[
                if (i > 0) SizedBox(height: spacing),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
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
        },
      );
}

/// Responsive grid of [StatTile]s (one to three per row).
class StatGrid extends StatelessWidget {
  const StatGrid({required this.tiles, super.key, this.minTileWidth = 150});

  final List<Widget> tiles;
  final double minTileWidth;

  @override
  Widget build(BuildContext context) =>
      CardRows(minWidth: minTileWidth, children: tiles);
}

/// Expandable section.
class SectionAccordion extends StatelessWidget {
  const SectionAccordion({
    required this.title,
    required this.children,
    super.key,
    this.subtitle,
    this.icon,
    this.initiallyExpanded = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool initiallyExpanded;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tile = LeveledExpansion(
      leading: icon == null ? null : Icon(icon),
      title: Text(displayText(title)),
      subtitle: subtitle == null ? null : Text(displayText(subtitle!)),
      initiallyExpanded: initiallyExpanded,
      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      children: children,
    );
    return AccordionLevel.of(context) >= AccordionLevel.max
        ? tile
        : Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            clipBehavior: Clip.antiAlias,
            child: tile,
          );
  }
}

/// How many collapsible levels enclose a widget. Screens open at most
/// [max] levels; anything deeper is shown inline under a heading.
class AccordionLevel extends InheritedWidget {
  const AccordionLevel({required this.level, required super.child, super.key});

  final int level;

  /// Most nested collapsible levels on a screen.
  static const max = 1;

  static int of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AccordionLevel>()?.level ?? 0;

  @override
  bool updateShouldNotify(AccordionLevel old) => old.level != level;
}

/// An [ExpansionTile] that counts toward [AccordionLevel]: inside
/// [AccordionLevel.max] open levels it becomes a titled, always-open block.
class LeveledExpansion extends StatelessWidget {
  const LeveledExpansion({
    required this.title,
    required this.children,
    super.key,
    this.leading,
    this.subtitle,
    this.initiallyExpanded = false,
    this.dense,
    this.tilePadding,
    this.childrenPadding,
  });

  final Widget title;
  final Widget? leading;
  final Widget? subtitle;
  final bool initiallyExpanded;
  final bool? dense;
  final EdgeInsetsGeometry? tilePadding;
  final EdgeInsetsGeometry? childrenPadding;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final level = AccordionLevel.of(context);
    final inner = AccordionLevel(
      level: level + 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
    if (level >= AccordionLevel.max) {
      final theme = Theme.of(context);
      return Container(
        margin: const EdgeInsets.only(top: 8, bottom: 4),
        padding: const EdgeInsets.only(left: 10),
        decoration: BoxDecoration(
          border:
              Border(left: BorderSide(color: theme.colorScheme.outlineVariant)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              if (leading != null) ...[leading!, const SizedBox(width: 8)],
              Expanded(
                child: DefaultTextStyle.merge(
                  style: theme.textTheme.titleSmall,
                  child: title,
                ),
              ),
            ]),
            if (subtitle != null)
              DefaultTextStyle.merge(
                  style: theme.textTheme.bodySmall, child: subtitle!),
            const SizedBox(height: 4),
            AccordionLevel(level: level, child: inner.child),
          ],
        ),
      );
    }
    return ExpansionTile(
      leading: leading,
      title: title,
      subtitle: subtitle,
      dense: dense,
      tilePadding: tilePadding,
      initiallyExpanded: initiallyExpanded,
      childrenPadding: childrenPadding,
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: [inner],
    );
  }
}

/// Two-column label/value table.
class KeyValueTable extends StatelessWidget {
  const KeyValueTable({required this.rows, super.key});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(1.1),
        1: FlexColumnWidth(1.9),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.top,
      children: [
        for (final (k, v) in rows)
          TableRow(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                    color: theme.dividerColor.withValues(alpha: 0.4)),
              ),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Text(displayText(k), style: theme.textTheme.labelMedium),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: SelectableText(displayText(v),
                    style: theme.textTheme.bodyMedium),
              ),
            ],
          ),
      ],
    );
  }
}

/// Scrollable data table with a header row; optional per-cell colouring.
class DataTableCard extends StatelessWidget {
  const DataTableCard({
    required this.columns,
    required this.rows,
    super.key,
    this.cellColor,
  });

  final List<String> columns;
  final List<List<String>> rows;
  final Color? Function(int row, int col, String value)? cellColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowHeight: 36,
        dataRowMinHeight: 30,
        dataRowMaxHeight: 96,
        columnSpacing: 16,
        headingTextStyle:
            theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
        columns: [
          for (final c in columns) DataColumn(label: Text(displayText(c)))
        ],
        rows: [
          for (var r = 0; r < rows.length; r++)
            DataRow(
              cells: [
                for (var c = 0; c < columns.length; c++)
                  DataCell(
                    Container(
                      color: cellColor?.call(r, c, _at(rows[r], c)),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.centerLeft,
                      constraints:
                          const BoxConstraints(maxWidth: 160, minHeight: 30),
                      child: Text(
                        displayText(_at(rows[r], c)),
                        softWrap: true,
                        overflow: TextOverflow.visible,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  static String _at(List<String> row, int c) => c < row.length ? row[c] : '';
}

/// Wrap of chips.
class ChipWrap extends StatelessWidget {
  const ChipWrap(
      {required this.labels,
      super.key,
      this.color,
      this.selected,
      this.onSelected});

  final List<String> labels;
  final Color? color;
  final String? selected;
  final ValueChanged<String>? onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final l in labels)
            if (onSelected == null)
              Chip(
                label: Text(displayText(l)),
                visualDensity: VisualDensity.compact,
                backgroundColor: color?.withValues(alpha: 0.12),
              )
            else
              ChoiceChip(
                label: Text(displayText(l)),
                selected: l == selected,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => onSelected!(l),
              ),
        ],
      );
}

/// Bulleted list.
class BulletList extends StatelessWidget {
  const BulletList({required this.items, super.key});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final i in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('•  ', style: style),
                Expanded(child: Text(displayText(i), style: style)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Centered message for empty or failed sections.
class EmptyState extends StatelessWidget {
  const EmptyState(
      {required this.message, super.key, this.icon = Icons.info_outline});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 8),
            Text(displayText(message), textAlign: TextAlign.center),
          ],
        ),
      );
}

/// Placeholder blocks shown while a section loads. Static on purpose:
/// sections usually load within a frame or two, and a running animation
/// would keep the frame pipeline busy.
class SkeletonList extends StatelessWidget {
  const SkeletonList(
      {super.key, this.message, this.heights = const [180, 120, 120]});

  final String? message;
  final List<double> heights;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerHighest;
    return RepaintBoundary(
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Center(
                  child: Text(message!,
                      style: Theme.of(context).textTheme.titleSmall)),
            ),
          for (final h in heights)
            Container(
              height: h,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                  color: base.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(16)),
            ),
        ],
      ),
    );
  }
}
