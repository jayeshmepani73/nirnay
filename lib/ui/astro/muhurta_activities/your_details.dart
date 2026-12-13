/// "Your details" for the supplement unified classifier, and the texts behind an
/// activity. Every detail is optional: a window that needs one left out
/// stays "Doable if your details fit".
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/cards.dart';
import 'activity_inputs.dart' show readableDate;
import 'activity_widgets.dart';
import 'muhurta_activities_controller.dart';
import 'unified_view.dart';
import 'verdict_summary.dart' show J, jmap;
import 'plain_source.dart';

const _groupOrder = ['occasion', 'person', 'dates', 'family', 'day', 'planets'];

/// How many details show before "More details".
const _shown = 4;

/// The optional details an activity's texts read, labelled in words, with
/// the extended-list switch.
class YourDetailsCard extends StatelessWidget {
  const YourDetailsCard({
    required this.controller,
    required this.activity,
    required this.clauses,
    super.key,
  });

  final MuhurtaActivitiesController controller;
  final String activity;
  final UnifiedClauses clauses;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = controller;
    final fields = [
      for (final f in clauses.fieldsOf(activity, extended: c.includeExtended))
        if (clauses.fieldInfo(f).isNotEmpty) f,
    ];
    int rank(String f) {
      final g = _groupOrder.indexOf('${clauses.fieldInfo(f)['group']}');
      return g < 0 ? _groupOrder.length : g;
    }

    // Filled ones first, then by group; stable within a group.
    final order = [...fields]..sort((a, b) {
        final fa = c.details.containsKey(a) ? 0 : 1;
        final fb = c.details.containsKey(b) ? 0 : 1;
        return fa != fb ? fa - fb : rank(a) - rank(b);
      });
    final first = order.take(_shown).toList();
    final more = order.skip(_shown).toList();
    final filled = [
      for (final f in fields)
        if (c.details.containsKey(f)) f
    ];
    Widget editor(String f) => DetailEditor(
          field: f,
          info: clauses.fieldInfo(f),
          value: c.details[f],
          onChanged: (v) => unawaited(c.setDetail(f, v)),
        );
    return InfoCard(
      title: 'Your details',
      icon: Icons.edit_note,
      subtitle: fields.isEmpty
          ? 'The texts on this activity need nothing from you'
          : 'Optional. Fill only what you know; a window that needs a '
              'detail you left out reads "Doable if your details fit".',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final f in first) editor(f),
          if (more.isNotEmpty)
            ShowMore(
              label: 'More details (${more.length})',
              children: [for (final f in more) editor(f)],
            ),
          const Divider(height: 24),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: c.includeExtended,
            onChanged: (v) => unawaited(c.setIncludeExtended(v)),
            title: const Text('Also read the extended list of texts'),
            subtitle: Text(
              'Later digests and regional works beyond the core 29; on by '
              'default. Turn off to read the core 29 only.',
              style: theme.textTheme.bodySmall,
            ),
          ),
          if (filled.isNotEmpty)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(Icons.clear_all),
                label: Text('Clear my details (${c.details.length})'),
                onPressed: () => unawaited(c.clearDetails()),
              ),
            ),
        ],
      ),
    );
  }
}

/// One detail: Yes/No chips, a choice, a number or a date. Tapping the
/// chosen value again clears it.
class DetailEditor extends StatelessWidget {
  const DetailEditor({
    required this.field,
    required this.info,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String field;
  final J info;
  final Object? value;
  final ValueChanged<Object?> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = '${info['label'] ?? field}';
    final kind = '${info['kind']}';
    final input = switch (kind) {
      'bool' => Wrap(spacing: 8, children: [
          for (final (v, t) in const [(true, 'Yes'), (false, 'No')])
            ChoiceChip(
              label: Text(t),
              selected: value == v,
              onSelected: (on) => onChanged(on ? v : null),
            ),
        ]),
      'choice' => _choice(context),
      'int' => _int(context),
      'date' => _date(context),
      _ => const SizedBox.shrink(),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 4),
          input,
        ],
      ),
    );
  }

  Widget _choice(BuildContext context) {
    final opts = jmap(info['options']);
    if (opts.length <= 6) {
      return Wrap(spacing: 8, runSpacing: 4, children: [
        for (final e in opts.entries)
          ChoiceChip(
            label: ChipLabel('${e.value}'),
            selected: '$value' == e.key && value != null,
            onSelected: (on) => onChanged(on ? e.key : null),
          ),
      ]);
    }
    final cur = value == null ? null : '$value';
    return DropdownButton<String?>(
      isExpanded: true,
      value: opts.containsKey(cur) ? cur : null,
      hint: const Text('Not set'),
      items: [
        const DropdownMenuItem<String?>(child: Text('Not set')),
        for (final e in opts.entries)
          DropdownMenuItem<String?>(value: e.key, child: Text('${e.value}')),
      ],
      onChanged: onChanged,
    );
  }

  Widget _int(BuildContext context) {
    final lo = (info['min'] as num?)?.toInt() ?? 0;
    final hi = (info['max'] as num?)?.toInt() ?? 99;
    final v = (value as num?)?.toInt();
    return Row(children: [
      IconButton.outlined(
        tooltip: 'Less',
        icon: const Icon(Icons.remove),
        onPressed: v == null || v <= lo ? null : () => onChanged(v - 1),
      ),
      SizedBox(
        width: 72,
        child: Text(v == null ? 'Not set' : '$v',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium),
      ),
      IconButton.outlined(
        tooltip: 'More',
        icon: const Icon(Icons.add),
        onPressed: v != null && v >= hi ? null : () => onChanged((v ?? lo) + 1),
      ),
      if (v != null)
        TextButton(
            onPressed: () => onChanged(null), child: const Text('Clear')),
    ]);
  }

  Widget _date(BuildContext context) {
    final s = value == null ? null : '$value';
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.event),
          label: Text(s == null ? 'Choose a date' : readableDate(s)),
          onPressed: () async {
            final now = DateTime.now();
            final d = await showDatePicker(
              context: context,
              initialDate: DateTime.tryParse(s ?? '') ?? now,
              firstDate: DateTime(now.year - 120),
              lastDate: DateTime(now.year + 5),
            );
            if (d != null) {
              onChanged('${d.year.toString().padLeft(4, '0')}-'
                  '${d.month.toString().padLeft(2, '0')}-'
                  '${d.day.toString().padLeft(2, '0')}');
            }
          },
        ),
        if (s != null)
          TextButton(
              onPressed: () => onChanged(null), child: const Text('Clear')),
      ],
    );
  }
}

/// The texts that give this activity at least one rule, each with its
/// rules (citation, and the verse on tap). Texts that say nothing on the
/// activity are not listed.
class TextsBehindCard extends StatelessWidget {
  const TextsBehindCard({
    required this.activity,
    required this.clauses,
    required this.extended,
    super.key,
  });

  final String activity;
  final UnifiedClauses clauses;
  final bool extended;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final works = [
      for (final w in clauses.contributingTexts(activity, extended: extended))
        (w, clauses.clausesOf(activity, w, extended: extended)),
    ].where((e) => e.$2.isNotEmpty).toList();
    if (works.isEmpty) {
      return const SizedBox.shrink();
    }
    return InfoCard(
      title: 'Texts behind this activity (${works.length})',
      icon: Icons.menu_book_outlined,
      subtitle: 'Only texts that give at least one rule here',
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
      child: Column(
        children: [
          for (final (w, cls) in works)
            ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 8),
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              title: Text(plainSource(w), style: theme.textTheme.titleSmall),
              subtitle: Text(
                  '${cls.length} ${cls.length == 1 ? 'rule' : 'rules'}',
                  style: theme.textTheme.bodySmall),
              children: [for (final c in cls) _RuleLine(c)],
            ),
        ],
      ),
    );
  }
}

class _RuleLine extends StatelessWidget {
  const _RuleLine(this.c);
  final J c;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final verb = switch ('${c['effect']}') {
      'F' => 'Avoid',
      'R' => 'Only',
      'A' || 'S' => 'Good',
      'D' => 'Generally good',
      'O' => 'Overrides',
      'E' => 'Exempt',
      'W' => 'Not needed',
      _ => 'Says',
    };
    final quote = '${c['quote'] ?? ''}'.trim();
    final cit = plainSource('${c['citation'] ?? ''}');
    return InkWell(
      onTap: quote.isEmpty
          ? null
          : () => unawaited(showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(cit),
                  content: SingleChildScrollView(child: Text(quote)),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Close')),
                  ],
                ),
              )),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text.rich(TextSpan(children: [
          TextSpan(
              text: '$verb: ',
              style: theme.textTheme.bodySmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          TextSpan(
              text: plainSource('${c['text'] ?? c['interp'] ?? ''}'),
              style: theme.textTheme.bodySmall),
          if (cit.isNotEmpty)
            TextSpan(
                text: '  $cit',
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: theme.colorScheme.outline)),
        ])),
      ),
    );
  }
}

/// Where the texts read a rule differently: follow one reading, or keep
/// every reading ("Depends on the text you follow").
class TextsDifferCard extends StatelessWidget {
  const TextsDifferCard({
    required this.controller,
    required this.activity,
    required this.clauses,
    super.key,
  });

  final MuhurtaActivitiesController controller;
  final String activity;
  final UnifiedClauses clauses;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = controller;
    final groups = clauses.groupsOf(activity, extended: c.includeExtended);
    if (groups.isEmpty) {
      return const SizedBox.shrink();
    }
    Widget group((String, List<String>, Map<String, String>) g) {
      final (id, works, opts) = g;
      final sel = c.variants[id];
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(works.isEmpty ? 'A reading of the texts' : works.join(', '),
                style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Wrap(spacing: 8, runSpacing: 4, children: [
              ChoiceChip(
                label: const ChipLabel('Every reading'),
                selected: sel == null,
                onSelected: (_) => unawaited(c.setVariant(id, null)),
              ),
              for (final e in opts.entries)
                ChoiceChip(
                  label: ChipLabel(e.value),
                  selected: sel == e.key,
                  onSelected: (on) =>
                      unawaited(c.setVariant(id, on ? e.key : null)),
                ),
            ]),
          ],
        ),
      );
    }

    return InfoCard(
      title: 'Where the texts differ (${groups.length})',
      icon: Icons.alt_route,
      subtitle: 'Pick the reading your family follows; "Every reading" '
          'shows a time as "Depends on the text you follow"',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final g in groups.take(3)) group(g),
          if (groups.length > 3)
            ShowMore(
              label: 'More (${groups.length - 3})',
              children: [for (final g in groups.skip(3)) group(g)],
            ),
        ],
      ),
    );
  }
}
