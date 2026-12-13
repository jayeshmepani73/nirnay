import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/cards.dart';
import 'activity_detail_screen.dart';
import 'activity_inputs.dart' show readableDate;
import 'activity_labels.dart';
import 'activity_rules_worker.dart' show RuleOptions;
import 'activity_widgets.dart';
import 'days_view.dart';
import 'muhurta_activities_controller.dart';
import 'unified_view.dart';
import 'verdict_summary.dart';

/// First tab of Muhurta: every activity's verdict from the texts at the
/// chosen moment (or over the next days), priority activities first.
class ActivitiesTab extends StatefulWidget {
  const ActivitiesTab({required this.controller, this.onPickDay, super.key});

  final MuhurtaActivitiesController controller;

  /// Moves the shared moment to a local date, keeping the time of day.
  final ValueChanged<DateTime>? onPickDay;

  @override
  State<ActivitiesTab> createState() => _ActivitiesTabState();
}

class _ActivitiesTabState extends State<ActivitiesTab> {
  bool _days = false;
  Verdict? _filter;
  UStatus? _ufilter;
  String _query = '';
  Set<String>? _dayActivities;

  MuhurtaActivitiesController get c => widget.controller;

  List<Map<String, Object?>> get _catalogActivities =>
      [for (final a in jlist(c.catalog?['activities'])) jmap(a)];

  void _open(String id) {
    unawaited(Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ActivityDetailScreen(
        controller: c,
        activity: id,
        onPickDay: widget.onPickDay == null
            ? null
            : (d) {
                widget.onPickDay!(d);
                Navigator.of(context).maybePop();
              },
      ),
    )));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final day = c.day;
          if (day == null) {
            return c.error != null
                ? EmptyState(message: c.error!, icon: Icons.error_outline)
                : const SkeletonList();
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
            children: [
              _MomentCard(controller: c, onOptions: _showOptions),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                        value: false,
                        icon: Icon(Icons.schedule),
                        label: Text('This moment')),
                    ButtonSegment(
                        value: true,
                        icon: Icon(Icons.date_range),
                        label: Text('Next days')),
                  ],
                  selected: {_days},
                  onSelectionChanged: (s) => setState(() => _days = s.first),
                ),
              ),
              if (_days) ..._daysMode(context) else ..._momentMode(context),
            ],
          );
        },
      );

  List<Widget> _momentMode(BuildContext context) {
    final theme = Theme.of(context);
    final results = jmap(c.day?['results']);
    final items = <(Map<String, Object?>, ActivitySummary)>[
      for (final a in _catalogActivities)
        if (results[a['id']] != null)
          (a, summarize(jmap(results[a['id']]), catalogActivity: a)),
    ];
    final counts = <Verdict, int>{};
    for (final (_, s) in items) {
      counts[s.verdict] = (counts[s.verdict] ?? 0) + 1;
    }
    // The unified classifier (windows) leads once its scan is in.
    final scan = c.unified;
    final uacts = jmap(scan?['activities']);
    UStatus? ust(Map<String, Object?> a) {
      final x = uacts[a['id']];
      return x == null ? null : ustatusOf(jmap(jmap(x)['now']));
    }

    final ucounts = <UStatus, int>{};
    for (final (a, _) in items) {
      final u = ust(a);
      if (u != null) {
        ucounts[u] = (ucounts[u] ?? 0) + 1;
      }
    }
    final unified = scan != null && ucounts.isNotEmpty;
    final q = _query.trim().toLowerCase();
    bool shown((Map<String, Object?>, ActivitySummary) it) {
      final l = activityLabel('${it.$1['id']}');
      final pass = unified
          ? (_ufilter == null || ust(it.$1) == _ufilter)
          : (_filter == null || it.$2.verdict == _filter);
      return pass &&
          (q.isEmpty ||
              l.name.toLowerCase().contains(q) ||
              l.meaning.toLowerCase().contains(q));
    }

    final priority = [
      for (final it in items)
        if (it.$1['priority'] == true && shown(it)) it,
    ];
    final rest = [
      for (final it in items)
        if (it.$1['priority'] != true && shown(it)) it,
    ];
    Widget grid(List<(Map<String, Object?>, ActivitySummary)> list) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: CardRows(
            minWidth: 280,
            children: [
              for (final (a, s) in list)
                _ActivityCard(
                  id: '${a['id']}',
                  summary: s,
                  catalogActivity: a,
                  inputs: c.inputs['${a['id']}'] ?? const {},
                  scan: unified ? scan : null,
                  onTap: () => _open('${a['id']}'),
                ),
            ],
          ),
        );
    return [
      _WindowsOverview(controller: c),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: unified
              ? [
                  ChoiceChip(
                    label: ChipLabel('All ${items.length}'),
                    selected: _ufilter == null,
                    onSelected: (_) => setState(() => _ufilter = null),
                  ),
                  for (final v in UStatus.values)
                    if ((ucounts[v] ?? 0) > 0)
                      ChoiceChip(
                        avatar: Icon(v.icon,
                            size: 16, color: v.color(theme.colorScheme)),
                        label: ChipLabel('${v.label} ${ucounts[v]}'),
                        selected: _ufilter == v,
                        onSelected: (on) =>
                            setState(() => _ufilter = on ? v : null),
                      ),
                ]
              : !ActivityDetailScreen.showLegacySections
                  ? [
                      Tag(
                          c.unifiedError != null
                              ? 'Windows not computed'
                              : 'Finding the windows',
                          icon: Icons.hourglass_top),
                    ]
                  : [
                      ChoiceChip(
                        label: ChipLabel('All ${items.length}'),
                        selected: _filter == null,
                        onSelected: (_) => setState(() => _filter = null),
                      ),
                      for (final v in Verdict.values)
                        if ((counts[v] ?? 0) > 0)
                          ChoiceChip(
                            avatar: Icon(v.icon,
                                size: 16, color: v.color(theme.colorScheme)),
                            label: ChipLabel('${v.label} ${counts[v]}'),
                            selected: _filter == v,
                            onSelected: (on) =>
                                setState(() => _filter = on ? v : null),
                          ),
                    ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
        child: TextField(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Find an activity',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),
      if (priority.isNotEmpty) ...[
        const _SectionTitle('Priority'),
        grid(priority),
      ],
      if (rest.isNotEmpty) ...[
        const _SectionTitle('All activities'),
        grid(rest),
      ],
      if (priority.isEmpty && rest.isEmpty)
        const EmptyState(message: 'No activity matches.'),
    ];
  }

  List<Widget> _daysMode(BuildContext context) {
    final all = _catalogActivities;
    final chosen = _dayActivities ??
        {
          for (final a in all)
            if (a['priority'] == true) '${a['id']}',
        };
    Widget chip(String id) => FilterChip(
          label: ChipLabel(activityLabel(id).name),
          selected: chosen.contains(id),
          onSelected: (on) => setState(() {
            final next = {...chosen};
            on ? next.add(id) : next.remove(id);
            _dayActivities = next;
          }),
        );
    final ordered = [
      for (final a in all)
        if (chosen.contains(a['id'])) '${a['id']}',
    ];
    return [
      InfoCard(
        title: 'Activities to compare',
        icon: Icons.checklist,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in all)
                  if (a['priority'] == true) chip('${a['id']}'),
              ],
            ),
            ShowMore(
              label: 'More activities '
                  '(${all.where((a) => a['priority'] != true).length})',
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final a in all)
                      if (a['priority'] != true) chip('${a['id']}'),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
      if (ordered.isEmpty)
        const EmptyState(message: 'Choose at least one activity.')
      else
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: DaysCard(
            key: ValueKey(ordered.join(',')),
            controller: c,
            activities: ordered,
            onPickDay: widget.onPickDay == null
                ? null
                : (d) {
                    widget.onPickDay!(d);
                    setState(() => _days = false);
                  },
            inline: true,
          ),
        ),
    ];
  }

  Future<void> _showOptions() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => _RuleOptionsSheet(controller: c),
      );
}

/// How many activities have a window today and in the scanned days, with
/// the scan's progress.
class _WindowsOverview extends StatelessWidget {
  const _WindowsOverview({required this.controller});
  final MuhurtaActivitiesController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scan = controller.unified;
    final acts = jmap(scan?['activities']);
    if (scan == null) {
      return InfoCard(
        title: 'When to do it',
        icon: Icons.event_available,
        child: Row(children: [
          const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              controller.unifiedError != null
                  ? 'Windows not computed: ${controller.unifiedError}'
                  : 'Checking each activity for the next few days. The ones '
                      'you use most come first.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ]),
      );
    }
    var today = 0;
    var todayGood = 0;
    var any = 0;
    for (final a in acts.values) {
      final m = jmap(a);
      final t = windowsOnDay(m, scan, 0);
      if (t.isNotEmpty) {
        today++;
      }
      if (t.any((w) => ustatusOfWindow(w) == UStatus.doable)) {
        todayGood++;
      }
      if (jlist(m['windows']).isNotEmpty) {
        any++;
      }
    }
    final days = scan['days'];
    return InfoCard(
      title: 'When to do it',
      icon: Icons.event_available,
      trailing: controller.unifiedBusy
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2))
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Today: $todayGood of ${acts.length} activities have a window '
            'the texts call good, $today have some window. In the next '
            '$days days: $any have a window.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          Text(
            controller.unifiedBusy
                ? (controller.unifiedExtending
                    ? 'Looking further ahead, up to '
                        '${MuhurtaActivitiesController.fullDays} days '
                        '(${controller.unifiedDone} of '
                        '${controller.unifiedTotal} activities)'
                    : 'Checked ${controller.unifiedDone} of '
                        '${controller.unifiedTotal} activities so far')
                : 'Each activity has one rule set merged from all its '
                    'classical texts; times are exact for this place.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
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

/// The moment's panchang facts that the rules read, the month and zodiac
/// conventions (from Settings) and the rule options button.
class _MomentCard extends StatelessWidget {
  const _MomentCard({required this.controller, required this.onOptions});
  final MuhurtaActivitiesController controller;
  final VoidCallback onOptions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final day = controller.day!;
    final pf = jmap(day['panchang']);
    final f = jmap(pf['facts']);
    final notDerived = jmap(pf['not_derived']);
    final b = jmap(day['birth']);
    String two(Object? v) => '$v'.padLeft(2, '0');
    final masa = day['masa_system'] == 'purnimanta' ? 'Purnimanta' : 'Amanta';
    final facts = <(String, String)>[
      ('Tithi', tithiText(f)),
      ('Nakshatra', valueLabel(f['nakshatra.name'])),
      ('Yoga', valueLabel(f['yoga.name'])),
      ('Karana', valueLabel(f['karana.name'])),
      ('Weekday', valueLabel(f['vara'])),
      ('Lagna', valueLabel(f['lagna.sign'])),
      ('Navamsha', valueLabel(f['navamsha.sign'])),
      (
        'Month ($masa)',
        f['masa.name'] != null
            ? valueLabel(f['masa.name'])
            : '${notDerived['masa.name'] ?? ''}'.startsWith('adhika')
                ? 'Adhika month, not in the texts\' month list'
                : 'Not available'
      ),
      ('Sun sign', valueLabel(f['sun.sign'])),
      ('Ayana', valueLabel(f['ayana'])),
      ('Season', valueLabel(f['ritu'])),
    ];
    final now = controller.showingNow;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${readableDate('${day['civil_date']}')}, '
                        '${two(b['hour'])}:${two(b['minute'])}',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        now
                            ? 'Evaluated for now; kept for today'
                            : 'The moment chosen above',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (controller.busy)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
                if (now)
                  IconButton(
                    tooltip: 'Evaluate for this minute',
                    icon: const Icon(Icons.refresh),
                    onPressed: controller.busy ? null : controller.refreshNow,
                  ),
                IconButton(
                  tooltip: 'Rule options',
                  icon: const Icon(Icons.tune),
                  onPressed: onOptions,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (k, v) in facts)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(
                            text: '$k  ', style: theme.textTheme.labelSmall),
                        TextSpan(
                            text: v,
                            style: theme.textTheme.labelLarge
                                ?.copyWith(fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Sidereal zodiac (True Chitra) and $masa months, as in '
              'Settings.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.id,
    required this.summary,
    required this.catalogActivity,
    required this.inputs,
    required this.onTap,
    this.scan,
  });

  final String id;
  final ActivitySummary summary;
  final Map<String, Object?> catalogActivity;
  final Map<String, Object?> inputs;
  final VoidCallback onTap;

  /// The unified scan; when set the card leads with its windows.
  final Map<String, Object?>? scan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = activityLabel(id);
    final sc = scan;
    final act = jmap(jmap(sc?['activities'])[id]);
    final unified = sc != null && act.isNotEmpty;
    final c = unified
        ? ustatusOf(jmap(act['now'])).color(theme.colorScheme)
        : summary.verdict.color(theme.colorScheme);
    final stage = inputs['scope.stage'];
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: c.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(label.icon, color: theme.colorScheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label.name,
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        if (label.meaning.isNotEmpty)
                          Text(label.meaning, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 10),
              if (unified)
                WindowsBrief(act: act, scan: sc)
              else if (!ActivityDetailScreen.showLegacySections)
                Text('Finding the windows…', style: theme.textTheme.bodySmall)
              else ...[
                VerdictPill(summary.verdict),
                const SizedBox(height: 6),
                Text(summary.headline(catalogActivity: catalogActivity),
                    style: theme.textTheme.bodySmall),
              ],
              if (stage != null && !unified)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('Rite: ${valueLabel(stage)}',
                      style: theme.textTheme.labelMedium),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RuleOptionsSheet extends StatelessWidget {
  const _RuleOptionsSheet({required this.controller});
  final MuhurtaActivitiesController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final theme = Theme.of(context);
          final defaults = jmap(controller.catalog?['flags']);
          final o = controller.options;
          final mode = o.evaluationMode ??
              '${controller.catalog?['evaluation_mode'] ?? 'WITH_CANCELLATIONS'}';
          void set(RuleOptions n) => unawaited(controller.setOptions(n));
          final evidence = [
            'include_modern_and_documentary_profiles',
            'include_adjacent_verse_tags',
            'include_cross_source_definitions',
            'include_cross_source_readings',
            'include_synonym_gloss_decodings',
          ];
          final rest = [
            for (final k in defaults.keys)
              if (!evidence.contains(k)) k,
          ];
          Widget sw(String k) => SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(flagLabel(k)),
                subtitle: Text(flagHelp(k)),
                value: o.switches[k] ?? defaults[k] == true,
                onChanged: (v) => set(RuleOptions(
                  switches: {...o.switches, k: v},
                  tradition: o.tradition,
                  evaluationMode: o.evaluationMode,
                )),
              );
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.8,
            maxChildSize: 0.95,
            builder: (context, scroll) => ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                Text('Rule options', style: theme.textTheme.titleLarge),
                Text(
                  'Which evidence may decide. The defaults are the '
                  "specification's own.",
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Text('Evidence', style: theme.textTheme.titleSmall),
                for (final k in evidence)
                  if (defaults.containsKey(k)) sw(k),
                const SizedBox(height: 12),
                Text('Exceptions and permissions',
                    style: theme.textTheme.titleSmall),
                for (final k in rest) sw(k),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Apply cancellations stated in the texts'),
                  subtitle: const Text(
                      'Off shows every prohibition without its cancellations'),
                  value: mode == 'WITH_CANCELLATIONS',
                  onChanged: (v) => set(RuleOptions(
                    switches: o.switches,
                    tradition: o.tradition,
                    evaluationMode:
                        v ? 'WITH_CANCELLATIONS' : 'WITHOUT_CANCELLATIONS',
                  )),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Use the specification defaults'),
                  onPressed: o.switches.isEmpty &&
                          o.tradition.isEmpty &&
                          o.evaluationMode == null
                      ? null
                      : () => set(const RuleOptions()),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tradition variants are chosen on each activity. The '
                  'month system and zodiac come from Settings.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          );
        },
      );
}
