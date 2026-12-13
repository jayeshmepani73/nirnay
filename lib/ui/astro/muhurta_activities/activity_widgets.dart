import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'activity_labels.dart';
import 'verdict_summary.dart';
import 'plain_source.dart';

/// A verdict label with its colour and icon.
class VerdictPill extends StatelessWidget {
  const VerdictPill(this.verdict, {super.key, this.label, this.large = false});

  final Verdict verdict;

  /// Text instead of the verdict's own label.
  final String? label;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = verdict.color(theme.colorScheme);
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: large ? 12 : 8, vertical: large ? 6 : 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(verdict.icon, size: large ? 18 : 14, color: c),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label ?? verdict.label,
              softWrap: true,
              style: (large
                      ? theme.textTheme.titleSmall
                      : theme.textTheme.labelMedium)
                  ?.copyWith(color: c, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pill for an engine status (a source or a reading).
class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key, this.reason});
  final String status;
  final String? reason;

  @override
  Widget build(BuildContext context) =>
      VerdictPill(verdictOf(status, reason), label: statusLabel(status));
}

/// Label above a value, both wrapping.
class LabeledValue extends StatelessWidget {
  const LabeledValue(this.label, this.value, {super.key, this.dense = false});
  final String label;
  final String value;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: dense ? 2 : 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelMedium),
          const SizedBox(height: 2),
          SelectableText(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

/// Citation, verbatim quotation and reading of one record.
Future<void> showEvidenceSheet(
  BuildContext context, {
  required String title,
  required String subtitle,
  required J? evidence,
  String? citation,
  Map<String, Object?>? groups,
  Map<String, Object?>? records,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        builder: (context, scroll) => _EvidenceBody(
          scroll: scroll,
          title: title,
          subtitle: subtitle,
          evidence: evidence ?? const {},
          citation: citation,
          groups: groups ?? const {},
          records: records ?? const {},
        ),
      ),
    );

class _EvidenceBody extends StatelessWidget {
  const _EvidenceBody({
    required this.scroll,
    required this.title,
    required this.subtitle,
    required this.evidence,
    required this.citation,
    required this.groups,
    required this.records,
  });

  final ScrollController scroll;
  final Map<String, Object?> records;
  final String title;
  final String subtitle;
  final J evidence;
  final String? citation;
  final Map<String, Object?> groups;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quote = evidence['quote_verbatim'] as String?;
    final interp = plainSource(evidence['interpretation_verbatim'] as String?);
    final url = evidence['url'] as String?;
    final kind = evidence['quote_kind'] as String?;
    final claim = evidence['source_status_claim'] as String?;
    final verified = evidence['independently_primary_verified'] == true;
    final cite = plainSource((evidence['citation'] as String?) ?? citation);
    final groupTitles = [
      for (final g in jlist(evidence['variant_group_ids']))
        if (groups[g] != null) groupTitle(jmap(groups[g]), records),
    ];
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        Text(title, style: theme.textTheme.titleLarge),
        if (subtitle.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(subtitle, style: theme.textTheme.bodyMedium),
          ),
        const SizedBox(height: 12),
        if (cite.isNotEmpty) LabeledValue('Citation', cite),
        if (quote != null && quote.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
              kind == null ? 'Quotation' : quoteKindLabels[kind] ?? 'Quotation',
              style: theme.textTheme.labelMedium),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
              border: Border(
                  left: BorderSide(color: theme.colorScheme.primary, width: 3)),
            ),
            child: SelectableText(
              quote,
              style: theme.textTheme.titleMedium?.copyWith(height: 1.5),
            ),
          ),
        ],
        if (interp.isNotEmpty) ...[
          const SizedBox(height: 10),
          LabeledValue('What the passage says', interp),
        ],
        if (groupTitles.isNotEmpty)
          LabeledValue(
              'Tradition variants it belongs to', groupTitles.join('\n')),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (claim != null)
              Tag('Source: ${sourceStatusLabels[claim] ?? claim}',
                  icon: Icons.fact_check_outlined),
            Tag(
              verified
                  ? 'Checked against the primary source'
                  : 'Not independently checked against the primary source',
              icon: verified ? Icons.verified_outlined : Icons.info_outline,
            ),
          ],
        ),
        if (url != null && url.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: LabeledValue('Where to read it', url)),
              IconButton(
                tooltip: 'Copy link',
                icon: const Icon(Icons.copy),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: url));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Link copied')));
                  }
                },
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// One rule of a source as a tappable row (opens its evidence).
class RuleRow extends StatelessWidget {
  const RuleRow({
    required this.outcome,
    required this.recordId,
    required this.catalogActivity,
    super.key,
    this.citation,
    this.evidence,
    this.work,
    this.extra,
  });

  final String outcome;
  final String recordId;
  final Map<String, Object?>? catalogActivity;
  final String? citation;
  final J? evidence;
  final String? work;

  /// A further line (missing details, the reading).
  final String? extra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rec = jmap(jmap(jmap(catalogActivity)['records'])[recordId]);
    final factor = rec['factor'] as String?;
    final w = outcomeWeight(outcome);
    final color = switch (w) {
      0 => theme.colorScheme.error,
      1 => const Color(0xFFB26A00),
      2 => const Color(0xFF2E7D32),
      _ => theme.colorScheme.outline,
    };
    final title = factor == null
        ? outcomeLabel(outcome)
        : '${factorLabel(factor)}: ${outcomeLabel(outcome)}';
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => showEvidenceSheet(
        context,
        title: title,
        subtitle: work ?? '',
        evidence: evidence,
        citation: citation,
        groups: jmap(jmap(catalogActivity)['groups']),
        records: jmap(jmap(catalogActivity)['records']),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Icon(Icons.circle, size: 10, color: color),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  if (citation != null)
                    Text(plainSource(citation),
                        style: theme.textTheme.bodySmall),
                  if (extra != null)
                    Text(extra!,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: const Color(0xFFB26A00))),
                ],
              ),
            ),
            Icon(Icons.format_quote,
                size: 18, color: theme.colorScheme.primary),
          ],
        ),
      ),
    );
  }
}

final _idTitle = RegExp(r'^P\d[A-Z]?-C\d+$');

/// Title of a variant group; a group the spec titles only by its id is
/// named by the works its readings come from.
String groupTitle(Map<String, Object?> group, Map<String, Object?> records) {
  final t = '${group['title_verbatim'] ?? ''}';
  if (t.isNotEmpty && !_idTitle.hasMatch(t)) {
    return specText(t);
  }
  final works = <String>{
    for (final o in jlist(group['options']))
      for (final r in jlist(jmap(o)['member_record_ids']))
        if (jmap(records['$r'])['work'] != null)
          '${jmap(records['$r'])['work']}',
  };
  return works.isEmpty
      ? 'Sources read this rule differently'
      : 'Readings differ: ${works.join(' and ')}';
}

/// Label of one option of a variant group: the spec's label in words,
/// with the citation of its first record when the label alone says little.
String groupOptionLabel(
    Map<String, Object?> option, Map<String, Object?> records) {
  final label = '${option['label'] ?? option['id']}';
  final members = jlist(option['member_record_ids']);
  final cite = members.isEmpty
      ? null
      : plainSource(jmap(records['${members.first}'])['citation'] as String?);
  final more = members.length > 1 ? ' and ${members.length - 1} more' : '';
  final bare = label.length <= 2 || RegExp(r'^[A-Z0-9_-]+$').hasMatch(label);
  if (!bare || cite == null) {
    return specText(label);
  }
  return label.length <= 2
      ? 'Reading $label: $cite$more'
      : '${specText(label)}: $cite$more';
}

/// Label of a tradition option (or counting-origin reading) [value].
String optionLabel(Map<String, Object?> groups, String gid, String value,
    [Map<String, Object?> records = const {}]) {
  if (value == 'ALL_UNRESOLVED') {
    return 'Every reading';
  }
  for (final o in jlist(jmap(groups[gid])['options'])) {
    if (jmap(o)['id'] == value) {
      return gid == 'DAY_COUNT_ORIGIN'
          ? '${jmap(o)['label']}'
          : groupOptionLabel(jmap(o), records);
    }
  }
  return tokenLabel(value);
}

/// A "Show more" button that reveals [children] inside a card (cards keep
/// their content open, so this is a reveal, not another accordion level).
class ShowMore extends StatefulWidget {
  const ShowMore({
    required this.label,
    required this.children,
    super.key,
    this.subtitle,
  });

  final String label;
  final String? subtitle;
  final List<Widget> children;

  @override
  State<ShowMore> createState() => _ShowMoreState();
}

class _ShowMoreState extends State<ShowMore> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            icon: Icon(_open ? Icons.expand_less : Icons.expand_more),
            label: Text(
                _open ? 'Hide ${widget.label.toLowerCase()}' : widget.label),
            onPressed: () => setState(() => _open = !_open),
          ),
        ),
        if (widget.subtitle != null && !_open)
          Text(widget.subtitle!, style: theme.textTheme.bodySmall),
        if (_open) ...widget.children,
      ],
    );
  }
}

/// A chip label that wraps onto more lines instead of fading out.
class ChipLabel extends StatelessWidget {
  const ChipLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final d = DefaultTextStyle.of(context);
    // Chips set one faded line; replace that with wrapping text.
    return DefaultTextStyle(
      style: d.style,
      textAlign: d.textAlign,
      child: Text(text, softWrap: true, overflow: TextOverflow.visible),
    );
  }
}

/// A small bordered label that wraps long text (Material chips keep one
/// line and fade the rest).
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => ChoiceTag(label: text, icon: icon);
}

/// A selectable chip-like control whose label wraps onto more lines.
class ChoiceTag extends StatelessWidget {
  const ChoiceTag({
    required this.label,
    super.key,
    this.selected,
    this.onSelected,
    this.icon,
  });

  final String label;

  /// Null for a plain label.
  final bool? selected;
  final ValueChanged<bool>? onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final on = selected ?? false;
    final lead = on ? Icons.check : icon;
    final fg = on ? cs.onSecondaryContainer : cs.onSurfaceVariant;
    final select = onSelected;
    return Semantics(
      selected: selected,
      button: select != null,
      child: Material(
        color: on ? cs.secondaryContainer : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: on ? Colors.transparent : cs.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: select == null ? null : () => select(!on),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (lead != null) ...[
                  Icon(lead, size: 16, color: fg),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    softWrap: true,
                    style: theme.textTheme.labelLarge?.copyWith(color: fg),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
