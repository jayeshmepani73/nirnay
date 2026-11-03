import 'package:flutter/material.dart';

import 'cards.dart';
import 'humanize.dart';

/// What each Dashakoota check asks, in plain words.
const dashakootaMeaning = {
  'dina': ('Dina (star count)', 'Health and day-to-day harmony'),
  'gana': ('Gana', 'Temperament: divine, human or demonic'),
  'mahendra': ('Mahendra', 'Prosperity and children'),
  'stree_deergha': (
    'Stree Deergha',
    "Groom's star far enough from the bride's"
  ),
  'yoni': ('Yoni', 'Physical compatibility'),
  'rasi': ('Rasi', 'Moon-sign relationship'),
  'rasyadhipati': ('Rasi lord', 'Friendship of the Moon-sign lords'),
  'vasya': ('Vasya', 'Mutual attraction'),
  'rajju': ('Rajju', 'Longevity of the marriage'),
  'vedha': ('Vedha', 'Stars that obstruct each other'),
};

/// Prasna Marga items, labelled; the four core items come first.
const prasnaMargaLabels = {
  'vasya': 'Vasya (attraction)',
  'mahendra': 'Mahendra (prosperity)',
  'rasi': 'Rasi (Moon signs)',
  'rasyadhipa': 'Rasi lords',
  'dina': 'Dina (star count)',
  'navamsha_88_108': '88th / 108th navamsha',
  'stree_deergha': 'Stree Deergha',
  'varna': 'Varna',
  'yoni_sex_31': 'Yoni (sex of stars)',
  'gana': 'Gana',
  'pakshi': 'Pakshi (bird)',
  'vedha': 'Vedha',
  'vedha_division': 'Vedha division',
  'bhuta': 'Bhuta (element)',
  'rajju_3x9': 'Rajju (3 x 9 nadi)',
  'aya_vyaya': 'Aya and vyaya',
};

const prasnaMargaCore = {'vasya', 'mahendra', 'rasi', 'rasyadhipa'};

String matchStatus(Object? s) =>
    humanize('$s'.replaceFirst(RegExp('^[a-z]{2,4}_'), ''));

/// Green, amber or red for a pass/fail-like word.
Color verdictColor(ColorScheme s, String v) {
  final t = v.toLowerCase();
  if (RegExp(r'reject|fail|bad|incomplete|present|absent|not_|^no$|lack')
      .hasMatch(t)) {
    return s.error;
  }
  if (RegExp('pass|good|best|clear|agree|none|yes|uttama').hasMatch(t)) {
    return Colors.green.shade700;
  }
  return Colors.amber.shade800;
}

/// A small coloured pill.
class VerdictPill extends StatelessWidget {
  const VerdictPill(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? verdictColor(Theme.of(context).colorScheme, text);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: 0.5)),
      ),
      child: Text(displayText(text),
          style: Theme.of(context)
              .textTheme
              .labelMedium
              ?.copyWith(color: c, fontWeight: FontWeight.w700)),
    );
  }
}

/// Score hero: big number out of a maximum, a bar and a verdict pill.
class ScoreHero extends StatelessWidget {
  const ScoreHero({
    required this.title,
    required this.score,
    required this.outOf,
    required this.verdict,
    required this.pass,
    super.key,
    this.lines = const [],
  });

  final String title;
  final String score;
  final String outOf;
  final String verdict;
  final bool pass;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = pass ? Colors.green.shade700 : scheme.error;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(),
              style: theme.textTheme.labelMedium?.copyWith(color: c)),
          const SizedBox(height: 4),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              Text.rich(TextSpan(children: [
                TextSpan(
                    text: score,
                    style: theme.textTheme.displaySmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                TextSpan(text: ' / $outOf', style: theme.textTheme.titleLarge),
              ])),
              VerdictPill(verdict, color: c),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
                value: fraction.clamp(0.0, 1.0),
                minHeight: 8,
                color: c,
                backgroundColor: c.withValues(alpha: 0.15)),
          ),
          for (final l in lines) ...[
            const SizedBox(height: 6),
            Text(l, style: theme.textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }

  double get fraction {
    final s = double.tryParse(score) ?? 0;
    final o = double.tryParse(outOf) ?? 1;
    return o == 0 ? 0 : s / o;
  }
}

/// Table of rows with a coloured verdict cell.
class VerdictTable extends StatelessWidget {
  const VerdictTable({required this.header, required this.rows, super.key});

  /// Column titles: item, verdict, note.
  final (String, String, String) header;

  /// (item, verdict, note) rows.
  final List<(String, String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final head =
        theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700);
    Widget cell(Widget w) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        child: w);
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(1.2),
        1: IntrinsicColumnWidth(),
        2: FlexColumnWidth(1.6),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(children: [
          cell(Text(header.$1, style: head)),
          cell(Text(header.$2, style: head)),
          cell(Text(header.$3, style: head)),
        ]),
        for (final (a, v, n) in rows)
          TableRow(
            decoration: BoxDecoration(
                border: Border(
                    top: BorderSide(
                        color: theme.dividerColor.withValues(alpha: 0.4)))),
            children: [
              cell(Text(a, style: theme.textTheme.bodyMedium)),
              cell(VerdictPill(v)),
              cell(Text(n, style: theme.textTheme.bodySmall)),
            ],
          ),
      ],
    );
  }
}

Map<String, Object?> _mode(Object? system, bool withCancellations) =>
    (((system as Map?)?[withCancellations
                ? 'with_cancellations'
                : 'without_cancellations'] as Map?) ??
            const {})
        .cast<String, Object?>();

/// Dashakoota, laid out like Ashtakoota: a hero with the count of
/// agreeing checks, then one table of the ten checks.
List<Widget> dashakootaVisuals(
    BuildContext context, Object? system, bool withCancellations) {
  final m = _mode(system, withCancellations);
  final cv = (m['computed_value'] as Map?) ?? const {};
  final checks = (cv['checks'] as Map?)?.cast<String, Object?>() ?? {};
  if (checks.isEmpty) {
    return const [];
  }
  final agree = checks.values.where((v) => v == true).length;
  final status = '${m['status']}';
  final pass = status.contains('pass');
  final notes = [for (final n in (cv['notes'] as List?) ?? const []) '$n'];
  final overrides = [
    for (final n in (cv['overrides'] as List?) ?? const []) '$n'
  ];
  return [
    ScoreHero(
      title: 'Dashakoota',
      score: '${cv['agreements'] ?? agree}',
      outOf: '${checks.length}',
      verdict: pass ? 'Pass' : 'Does not pass',
      pass: pass,
      lines: [
        'Needs at least 5 of the 10 checks to agree.',
        if (m['reason'] != null) 'Rule: ${m['reason']}',
      ],
    ),
    InfoCard(
      title: 'The ten checks',
      icon: Icons.checklist,
      child: VerdictTable(
        header: ('Check', 'Agrees', 'What it means'),
        rows: [
          for (final e in checks.entries)
            (
              dashakootaMeaning[e.key]?.$1 ?? humanize(e.key),
              e.value == true ? 'Yes' : 'No',
              dashakootaMeaning[e.key]?.$2 ?? '',
            ),
        ],
      ),
    ),
    InfoCard(
      title: 'Counts behind the checks',
      icon: Icons.pin_outlined,
      child: KeyValueTable(rows: [
        if (cv['count_bride_to_groom'] != null)
          (
            'Star count, bride to groom',
            '${cv['count_bride_to_groom']} of 27 nakshatras'
          ),
        if (cv['tara'] != null)
          ('Tara in the 9-star cycle', '${cv['tara']} of 9'),
        if (cv['paryaya'] != null) ('Cycle (paryaya)', '${cv['paryaya']} of 3'),
        if (cv['rasi_count'] != null)
          (
            'Moon-sign count, bride to groom',
            '${cv['rasi_count']} of 12 signs'
          ),
        ('Notes', notes.isEmpty ? 'None' : notes.join(', ')),
        (
          'Cancellations applied',
          overrides.isEmpty ? 'None' : overrides.map(humanize).join(', ')
        ),
      ]),
    ),
  ];
}

/// Kuja (Mars) dosha for both charts.
List<Widget> kujaVisuals(
    BuildContext context, Object? system, bool withCancellations) {
  final m = _mode(system, withCancellations);
  if (m.isEmpty) {
    return const [];
  }
  (String, String, String) person(String who, Object? p) {
    final mp = (p as Map?) ?? const {};
    final cv = (mp['computed_value'] as Map?) ?? const {};
    final refs = [
      for (final r in (cv['refs'] as List?) ?? const []) humanize('$r')
    ];
    final ex = [
      for (final r in (cv['sign_exempted'] as List?) ?? const []) humanize('$r')
    ];
    return (
      who,
      matchStatus(mp['status']),
      [
        if (refs.isNotEmpty) 'Counted from ${refs.join(', ')}',
        if (cv['strength'] != null) 'Strength ${cv['strength']}',
        if (ex.isNotEmpty) 'Exempt by sign from ${ex.join(', ')}',
        if (mp['reason'] != null) '${mp['reason']}',
      ].join('. '),
    );
  }

  return [
    InfoCard(
      title: 'Kuja dosha (Mars)',
      icon: Icons.local_fire_department_outlined,
      trailing: VerdictPill(matchStatus(m['status'])),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (m['reason'] != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(displayText('${m['reason']}')),
          ),
        VerdictTable(header: (
          'Chart',
          'Result',
          'Why'
        ), rows: [
          person('Groom', m['boy']),
          person('Bride', m['girl']),
        ]),
      ]),
    ),
  ];
}

/// Prasna Marga: core-item hero and the full item table.
List<Widget> prasnaMargaVisuals(
    BuildContext context, Object? system, bool withCancellations) {
  final m = _mode(system, withCancellations);
  final cv = (m['computed_value'] as Map?) ?? const {};
  final items = (cv['items'] as Map?)?.cast<String, Object?>() ?? {};
  if (items.isEmpty) {
    return const [];
  }
  final keys = [
    ...prasnaMargaCore.where(items.containsKey),
    ...items.keys.where((k) => !prasnaMargaCore.contains(k)),
  ];
  final core = cv['core_items_agreeing'] ?? 0;
  return [
    ScoreHero(
      title: 'Prasna Marga',
      score: '$core',
      outOf: '4',
      verdict: core == 4 ? 'Core agrees' : 'Core incomplete',
      pass: core == 4,
      lines: [
        'All four core items (Vasya, Mahendra, Rasi, Rasi lords) must be good.',
        if (m['reason'] != null) 'Rule: ${m['reason']}',
      ],
    ),
    InfoCard(
      title: 'Prasna Marga items',
      icon: Icons.rule,
      child: VerdictTable(header: (
        'Item',
        'Result',
        ''
      ), rows: [
        for (final k in keys)
          (
            prasnaMargaLabels[k] ?? humanize(k),
            humanize('${items[k]}'),
            prasnaMargaCore.contains(k) ? 'Core item' : '',
          ),
      ]),
    ),
    InfoCard(
      title: 'Counts behind the items',
      icon: Icons.pin_outlined,
      child: KeyValueTable(rows: [
        if (cv['star_count'] != null)
          (
            'Star count, bride to groom',
            '${cv['star_count']} of 27 nakshatras'
          ),
        if (cv['rasi_count'] != null)
          ('Moon-sign count', '${cv['rasi_count']} of 12 signs'),
        if (cv['navamsha_count'] != null)
          ('Navamsha count', '${cv['navamsha_count']} of 108 padas'),
        if (cv['aya'] != null) ('Aya (gain) remainder', '${cv['aya']} of 7'),
        if (cv['vyaya'] != null)
          ('Vyaya (loss) remainder', '${cv['vyaya']} of 7'),
      ]),
    ),
  ];
}

/// Cancellations that fired, as one labelled row of chips.
List<Widget> cancellationVisuals(BuildContext context, Object? fired) {
  final list = [
    for (final f in (fired as List?) ?? const []) (f as Map?) ?? const {}
  ];
  if (list.isEmpty) {
    return const [];
  }
  final theme = Theme.of(context);
  return [
    InfoCard(
      title: 'Cancellations applied',
      subtitle: 'Used only in "with cancellations" mode',
      icon: Icons.healing_outlined,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final f in list)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  VerdictPill(humanize('${f['system']}'),
                      color: theme.colorScheme.primary),
                  Text(humanize('${f['id']}'.replaceAll(':', ' ')),
                      style: theme.textTheme.bodyMedium),
                  if (f['chart'] != null)
                    Text(f['chart'] == 'boy' ? '(groom)' : '(bride)',
                        style: theme.textTheme.bodySmall),
                  if (f['source'] != null)
                    Text('Source: ${f['source']}',
                        style: theme.textTheme.bodySmall),
                ]),
          ),
      ]),
    ),
  ];
}
