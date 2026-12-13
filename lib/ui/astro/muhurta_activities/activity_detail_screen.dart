import 'dart:async';
import 'pandit_answer_card.dart';
import 'panditji_card.dart';
import '../../../astrology/panchanga/muhurta/activity_rules/unified/panditji.dart';
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

import 'package:flutter/material.dart';

import '../widgets/cards.dart';
import 'activity_inputs.dart';
import 'activity_labels.dart';
import 'activity_rules_worker.dart' show RuleOptions;
import 'activity_widgets.dart';
import 'days_view.dart';
import 'muhurta_activities_controller.dart';
import 'unified_view.dart';
import 'verdict_summary.dart';
import 'your_details.dart';

/// One activity: the unified verdict now and its exact windows, the
/// optional details the texts read, and the texts that give a rule on it
/// (citation and verbatim quotation on tap). Texts silent on the activity
/// are not listed.
class ActivityDetailScreen extends StatelessWidget {
  const ActivityDetailScreen({
    required this.controller,
    required this.activity,
    this.onPickDay,
    super.key,
  });

  final MuhurtaActivitiesController controller;
  final String activity;

  /// Moves the shared moment to a local date (from the days list).
  final ValueChanged<DateTime>? onPickDay;

  /// Tests can set the bucket table without waiting on the asset bundle.
  static PanditjiBuckets? debugBuckets;

  /// Shows the older per-text sections of the 7D specification engine
  /// (one verdict per source, counting-origin readings, silent sources).
  /// Off: the unified classifier and its contributing texts replace them,
  /// and their "not stated" entries are kept only in the internal audit.
  static bool showLegacySections = false;

  @override
  Widget build(BuildContext context) {
    final label = activityLabel(activity);
    return Scaffold(
      appBar: AppBar(
        // The full name is in the first card; a short title never clips.
        title: const Text('Activity'),
        actions: [
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) => controller.busy
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => _body(context),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final day = controller.day;
    final res = jmap(jmap(day?['results'])[activity]);
    if (day == null || res.isEmpty) {
      return controller.error != null
          ? EmptyState(message: controller.error!, icon: Icons.error_outline)
          : const Center(child: CircularProgressIndicator());
    }
    final cat = _catalogActivity(controller.catalog, activity);
    final summary = summarize(res, catalogActivity: cat);
    final computed = jmap(jmap(day['panchang'])['facts']);
    final fieldSpecs = jmap(controller.catalog?['fields']);
    final userFields = [
      for (final f in jlist(cat['required']))
        if (!computed.containsKey(f) && f != 'candidate.civil_date') '$f',
    ]..sort((a, b) => a == 'scope.stage'
        ? -1
        : b == 'scope.stage'
            ? 1
            : 0);
    final values = controller.inputs[activity] ?? const {};
    final civil = DateTime.parse('${day['civil_date']}');
    final profiles = [for (final p in jlist(res['profiles'])) jmap(p)];
    final votingIds = {for (final v in jlist(res['voting_profile_ids'])) '$v'};
    final voting = [
      for (final p in profiles)
        if (votingIds.contains('${p['profile_id']}')) p,
    ];
    final others = [
      for (final p in profiles)
        if (!votingIds.contains('${p['profile_id']}')) p,
    ];
    final groups = jmap(cat['groups']);
    final readings =
        jmap(jmap(controller.catalog?['day_count_origin'])['readings']);
    // Option labels of every selection key, the counting origin included.
    final labelGroups = <String, Object?>{
      ...groups,
      'DAY_COUNT_ORIGIN': {
        'options': [
          for (final e in readings.entries)
            {'id': e.key, 'label': 'Counting: ${jmap(e.value)['label']}'},
        ],
      },
    };
    final needed = summary.missingFields.toSet();
    final neededFields = [
      for (final f in userFields)
        if (needed.contains(f) || f == 'scope.stage') f,
    ];
    final moreFields = [
      for (final f in userFields)
        if (!neededFields.contains(f)) f,
    ];

    final legacy = showLegacySections;
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
      children: [
        _WithBuckets(
          builder: (buckets) => PanditjiCard(
            controller: controller,
            activity: activity,
            buckets: buckets,
          ),
        ),
        PanditAnswerCard(controller: controller, activity: activity),
        _WithClauses(
          builder: (cl) => Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              title: const Text('Advanced'),
              subtitle: const Text('Other readings and the texts behind this'),
              initiallyExpanded: false,
              children: [
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  value: controller.includeExtended,
                  onChanged: (v) => unawaited(controller.setIncludeExtended(v)),
                  title: const Text('Also read the extended list of texts'),
                  subtitle: const Text(
                    'Later digests and regional works beyond the core 29; on by '
                    'default. Turn off to read the core 29 only.',
                  ),
                ),
                TextsDifferCard(
                    controller: controller, activity: activity, clauses: cl),
                TextsBehindCard(
                    activity: activity,
                    clauses: cl,
                    extended: controller.includeExtended),
              ],
            ),
          ),
        ),
        if (!legacy)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Text(
              'The rules combine the classical texts listed under Advanced. '
              'Citations and quotations are given as found in the printed '
              'editions; none was independently checked against the primary '
              'source.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        if (legacy) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
            child: Text(
              'Each text separately',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          _Hero(
            activity: activity,
            summary: summary,
            catalogActivity: cat,
            when: _whenText(day),
          ),
          if (userFields.isNotEmpty)
            InfoCard(
              title: 'Your details',
              icon: Icons.edit_note,
              subtitle: 'The texts need these; the app cannot compute them',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ActivityInputs(
                    fieldIds: neededFields,
                    fieldSpecs: fieldSpecs,
                    values: values,
                    stages: [for (final s in jlist(cat['stages'])) '$s'],
                    missing: needed,
                    candidateDate: civil,
                    onChanged: (f, v) => controller.setInput(activity, f, v),
                  ),
                  if (moreFields.isNotEmpty)
                    ShowMore(
                      label: 'More details (${moreFields.length})',
                      subtitle: 'Circumstances some sources read; optional',
                      children: [
                        ActivityInputs(
                          fieldIds: moreFields,
                          fieldSpecs: fieldSpecs,
                          values: values,
                          stages: const [],
                          missing: needed,
                          candidateDate: civil,
                          onChanged: (f, v) =>
                              controller.setInput(activity, f, v),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          if (summary.originProfiles.isNotEmpty)
            _OriginCard(
              profiles: summary.originProfiles,
              dayCount: jmap(controller.catalog?['day_count_origin']),
            ),
          if (groups.isNotEmpty)
            SectionAccordion(
              title: 'Tradition variants (${groups.length})',
              subtitle: 'Where sources read a rule differently, choose one '
                  'reading or show every reading',
              icon: Icons.call_split,
              children: [
                for (final g in groups.values)
                  _GroupChooser(
                    group: jmap(g),
                    records: jmap(cat['records']),
                    selected:
                        controller.options.tradition['${jmap(g)['id']}'] ??
                            '${jmap(g)['default']}',
                    onSelected: (v) {
                      final o = controller.options;
                      unawaited(controller.setOptions(RuleOptions(
                        switches: o.switches,
                        tradition: {...o.tradition, '${jmap(g)['id']}': v},
                        evaluationMode: o.evaluationMode,
                      )));
                    },
                  ),
              ],
            ),
          if (voting.isNotEmpty) ...[
            const _Heading('Deciding sources'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: CardRows(
                minWidth: 320,
                children: [
                  for (final p in voting)
                    _ProfileCard(
                        profile: p, catalogActivity: cat, groups: labelGroups),
                ],
              ),
            ),
          ],
          if (others.isNotEmpty)
            SectionAccordion(
              title: 'Other sources (${others.length})',
              subtitle: 'Silent, not fully extracted, or switched off',
              icon: Icons.library_books_outlined,
              initiallyExpanded: voting.isEmpty,
              children: [
                for (final p in others)
                  _OtherSourceRow(
                      profile: p, catalogActivity: cat, groups: labelGroups),
              ],
            ),
          DaysCard(
            controller: controller,
            activities: [activity],
            onPickDay: onPickDay,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Text(
              'Citations, quotations and source statuses are given as found in '
              'the printed editions; none was independently checked against '
              'the primary source.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ],
    );
  }
}

/// Builds [builder] once the classifier's texts are read.
class _WithClauses extends StatelessWidget {
  const _WithClauses({required this.builder});
  final Widget Function(UnifiedClauses) builder;

  @override
  Widget build(BuildContext context) {
    final cl = UnifiedClauses.loaded;
    if (cl != null) {
      return builder(cl);
    }
    return FutureBuilder<UnifiedClauses>(
      future: UnifiedClauses.load(),
      builder: (context, snap) =>
          snap.hasData ? builder(snap.data!) : const SizedBox.shrink(),
    );
  }
}

Map<String, Object?> _catalogActivity(Map<String, Object?>? cat, String id) {
  for (final a in jlist(cat?['activities'])) {
    if (jmap(a)['id'] == id) {
      return jmap(a);
    }
  }
  return const {};
}

String _whenText(Map<String, Object?> day) {
  final b = jmap(day['birth']);
  String two(Object? v) => '$v'.padLeft(2, '0');
  return '${readableDate('${day['civil_date']}')}, '
      '${two(b['hour'])}:${two(b['minute'])} local time';
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
      );
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.activity,
    required this.summary,
    required this.catalogActivity,
    required this.when,
  });

  final String activity;
  final ActivitySummary summary;
  final Map<String, Object?> catalogActivity;
  final String when;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = activityLabel(activity);
    final c = summary.verdict.color(theme.colorScheme);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: c.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(label.icon, color: theme.colorScheme.primary, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label.name, style: theme.textTheme.titleLarge),
                      if (label.meaning.isNotEmpty)
                        Text(label.meaning, style: theme.textTheme.bodyMedium),
                      Text(when, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            VerdictPill(summary.verdict, large: true),
            const SizedBox(height: 8),
            Text(reasonLabel(summary.reason), style: theme.textTheme.bodyLarge),
            if (summary.verdict == Verdict.variants &&
                summary.voting.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (w, s) in summary.voting)
                    Tag('$w: ${statusLabel(s)}'),
                ],
              ),
            ],
            if (summary.deciding.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Deciding factor', style: theme.textTheme.labelLarge),
              for (final d in summary.deciding)
                RuleRow(
                  outcome: d.outcome,
                  recordId: d.recordId,
                  catalogActivity: catalogActivity,
                  citation: d.citation,
                  evidence: d.evidence,
                  work: d.work,
                ),
            ],
            if (summary.verdict == Verdict.missingInput &&
                summary.missingFields.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Enter ${summary.missingFields.map(fieldLabel).join(', ')} '
                'under Your details.',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: const Color(0xFFB26A00)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Counting origin not stated: reading A and reading B side by side.
class _OriginCard extends StatelessWidget {
  const _OriginCard({required this.profiles, required this.dayCount});
  final List<OriginProfile> profiles;
  final Map<String, Object?> dayCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final readings = jmap(dayCount['readings']);
    return InfoCard(
      title: 'Counting origin not stated in text',
      icon: Icons.compare_arrows,
      subtitle: 'The text counts days from the event but does not say '
          'whether the event day is day 1 or day 0; both readings are shown',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final p in profiles) ...[
            Text(p.work, style: theme.textTheme.titleSmall),
            Text(p.subtitle, style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            CardRows(
              minWidth: 140,
              children: [
                for (final r in p.readings)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border:
                          Border.all(color: theme.colorScheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Reading ${r.reading}',
                            style: theme.textTheme.labelLarge),
                        Text(
                          '${jmap(readings[r.reading])['label'] ?? ''}',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        StatusPill(r.status, reason: r.reason),
                        const SizedBox(height: 4),
                        Text(reasonLabel(r.reason),
                            style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _GroupChooser extends StatelessWidget {
  const _GroupChooser({
    required this.group,
    required this.records,
    required this.selected,
    required this.onSelected,
  });

  final Map<String, Object?> group;
  final Map<String, Object?> records;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final opts = [for (final o in jlist(group['options'])) jmap(o)];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(groupTitle(group, records), style: theme.textTheme.titleSmall),
          if ((group['note_verbatim'] as String?)?.isNotEmpty ?? false)
            Text(specText('${group['note_verbatim']}'),
                style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceTag(
                label: 'Every reading',
                selected: selected == 'ALL_UNRESOLVED',
                onSelected: (_) => onSelected('ALL_UNRESOLVED'),
              ),
              for (final o in opts)
                ChoiceTag(
                  label: groupOptionLabel(o, records),
                  selected: selected == o['id'],
                  onSelected: (_) => onSelected('${o['id']}'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.catalogActivity,
    required this.groups,
  });

  final Map<String, Object?> profile;
  final Map<String, Object?> catalogActivity;
  final Map<String, Object?> groups;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final meta = jmap(profile['profile_meta']);
    final rules = [for (final o in jlist(profile['rule_outcomes'])) jmap(o)]
      ..sort((a, b) => outcomeWeight(a['outcome'] as String?)
          .compareTo(outcomeWeight(b['outcome'] as String?)));
    final decisive = [
      for (final r in rules)
        if (outcomeWeight(r['outcome'] as String?) <= 2) r,
    ];
    final variants = [
      for (final v in jlist(profile['variant_outcomes'])) jmap(v)
    ];
    final status = '${profile['status']}';
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(workOf(profile), style: theme.textTheme.titleSmall),
            Text(profileSubtitle(meta), style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            StatusPill(status, reason: '${profile['reason']}'),
            const SizedBox(height: 4),
            Text(reasonLabel('${profile['reason']}'),
                style: theme.textTheme.bodySmall),
            if (variants.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Readings', style: theme.textTheme.labelLarge),
              for (final v in variants)
                _VariantRow(
                    variant: v,
                    groups: groups,
                    records: jmap(catalogActivity['records'])),
            ],
            if (decisive.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Rules', style: theme.textTheme.labelLarge),
              for (final r in decisive)
                RuleRow(
                  outcome: '${r['outcome']}',
                  recordId: '${r['record_id']}',
                  catalogActivity: catalogActivity,
                  citation: r['citation'] as String?,
                  evidence: r['evidence'] is Map ? jmap(r['evidence']) : null,
                  work: workOf(profile),
                  extra: jlist(r['missing_fields']).isEmpty
                      ? null
                      : 'Needs ${jlist(r['missing_fields']).map((f) => fieldLabel('$f')).join(', ')}',
                ),
            ],
            if (rules.length > decisive.length || variants.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  icon: const Icon(Icons.list_alt),
                  label: Text(rules.isEmpty
                      ? 'Rules behind the readings'
                      : 'All ${rules.length} rules'),
                  onPressed: () => showProfileSheet(context,
                      profile: profile,
                      catalogActivity: catalogActivity,
                      groups: groups),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _VariantRow extends StatelessWidget {
  const _VariantRow({
    required this.variant,
    required this.groups,
    required this.records,
  });
  final Map<String, Object?> variant;
  final Map<String, Object?> groups;
  final Map<String, Object?> records;

  @override
  Widget build(BuildContext context) {
    final sel = jmap(variant['selection']);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final e in sel.entries)
            Text('• ${optionLabel(groups, e.key, '${e.value}', records)}',
                style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          StatusPill('${variant['status']}', reason: '${variant['reason']}'),
        ],
      ),
    );
  }
}

class _OtherSourceRow extends StatelessWidget {
  const _OtherSourceRow({
    required this.profile,
    required this.catalogActivity,
    required this.groups,
  });

  final Map<String, Object?> profile;
  final Map<String, Object?> catalogActivity;
  final Map<String, Object?> groups;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasDetail = jlist(profile['rule_outcomes']).isNotEmpty ||
        jlist(profile['variant_outcomes']).isNotEmpty;
    return InkWell(
      onTap: hasDetail
          ? () => showProfileSheet(context,
              profile: profile,
              catalogActivity: catalogActivity,
              groups: groups)
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(workOf(profile), style: theme.textTheme.bodyMedium),
                  Text(
                    '${profileSubtitle(jmap(profile['profile_meta']))}\n'
                    '${reasonLabel('${profile['reason']}')} · '
                    '${certificateLabel(profile['certificate'] as String?)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusPill('${profile['status']}', reason: '${profile['reason']}'),
            if (hasDetail) const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

/// Every rule outcome and reading of one source.
Future<void> showProfileSheet(
  BuildContext context, {
  required Map<String, Object?> profile,
  required Map<String, Object?> catalogActivity,
  required Map<String, Object?> groups,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (context, scroll) {
          final theme = Theme.of(context);
          final rules = [
            for (final o in jlist(profile['rule_outcomes'])) jmap(o)
          ]..sort((a, b) => outcomeWeight(a['outcome'] as String?)
              .compareTo(outcomeWeight(b['outcome'] as String?)));
          final rejected = [
            for (final o in jlist(profile['rejected_candidates'])) jmap(o)
          ];
          final variants = [
            for (final v in jlist(profile['variant_outcomes'])) jmap(v)
          ];
          return ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            children: [
              Text(workOf(profile), style: theme.textTheme.titleLarge),
              Text(profileSubtitle(jmap(profile['profile_meta'])),
                  style: theme.textTheme.bodySmall),
              const SizedBox(height: 8),
              StatusPill('${profile['status']}',
                  reason: '${profile['reason']}'),
              Text(
                '${reasonLabel('${profile['reason']}')} · '
                '${certificateLabel(profile['certificate'] as String?)}',
                style: theme.textTheme.bodySmall,
              ),
              if (variants.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Readings', style: theme.textTheme.titleSmall),
                for (final v in variants) ...[
                  _VariantRow(
                      variant: v,
                      groups: groups,
                      records: jmap(catalogActivity['records'])),
                  for (final r in jlist(v['rejected']).map(jmap))
                    RuleRow(
                      outcome: '${r['reason']}',
                      recordId: '${r['record_id']}',
                      catalogActivity: catalogActivity,
                      citation: r['citation'] as String?,
                      evidence:
                          r['evidence'] is Map ? jmap(r['evidence']) : null,
                      work: workOf(profile),
                    ),
                  const Divider(),
                ],
              ],
              if (rules.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Rules', style: theme.textTheme.titleSmall),
                for (final r in rules)
                  RuleRow(
                    outcome: '${r['outcome']}',
                    recordId: '${r['record_id']}',
                    catalogActivity: catalogActivity,
                    citation: r['citation'] as String?,
                    evidence: r['evidence'] is Map ? jmap(r['evidence']) : null,
                    work: workOf(profile),
                    extra: jlist(r['missing_fields']).isEmpty
                        ? null
                        : 'Needs ${jlist(r['missing_fields']).map((f) => fieldLabel('$f')).join(', ')}',
                  ),
              ],
              if (rules.isEmpty && variants.isEmpty && rejected.isNotEmpty)
                for (final r in rejected)
                  RuleRow(
                    outcome: '${r['reason']}',
                    recordId: '${r['record_id']}',
                    catalogActivity: catalogActivity,
                    citation: r['citation'] as String?,
                    evidence: r['evidence'] is Map ? jmap(r['evidence']) : null,
                    work: workOf(profile),
                  ),
            ],
          );
        },
      ),
    );

class _WithBuckets extends StatelessWidget {
  const _WithBuckets({required this.builder});

  final Widget Function(PanditjiBuckets buckets) builder;

  static Future<PanditjiBuckets>? _loading;

  static Future<PanditjiBuckets> load() {
    final debug = ActivityDetailScreen.debugBuckets;
    if (debug != null) {
      return Future<PanditjiBuckets>.value(debug);
    }
    return _loading ??= () async {
      final text = await rootBundle
          .loadString('assets/muhurta_unified/panditji_field_buckets.json');
      return PanditjiBuckets(jsonDecode(text) as Map<String, Object?>);
    }();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<PanditjiBuckets>(
        future: load(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Text('The questions could not be loaded. Please try '
                  'again.'),
            );
          }
          if (!snap.hasData) {
            return const SizedBox.shrink();
          }
          return builder(snap.data!);
        },
      );
}
