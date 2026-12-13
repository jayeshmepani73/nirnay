/// Screens' reading of the unified classifier scan (`scanUnified`): the
/// status now, exact windows (local times at the place), grades, the texts
/// behind each window and why an activity has no window.
///
/// Times are computed exactly (bisection on the ephemeris); only the text
/// shown here is rounded: a start to the next whole minute and an end to
/// the previous one, so the shown span lies inside the window (a time
/// within a millisecond of a whole minute, the resolution of the Julian
/// day, counts as that minute).
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'activity_labels.dart' show activityLabel, valueLabel;
import 'activity_widgets.dart';
import 'muhurta_activities_controller.dart';
import 'verdict_summary.dart' show J, jlist, jmap;
import 'plain_source.dart';

/// The status groups of the unified classifier.
enum UStatus {
  doable('Doable'),
  allowed('Allowed, not named'),
  conditional('Doable if your details fit'),
  depends('Depends on the text you follow'),
  disagree('Texts disagree'),
  notNow('Not now');

  const UStatus(this.label);
  final String label;

  Color color(ColorScheme cs) => switch (this) {
        doable => const Color(0xFF2E7D32),
        allowed => const Color(0xFF558B2F),
        conditional => const Color(0xFFB26A00),
        depends => const Color(0xFF00796B),
        disagree => const Color(0xFF8E44AD),
        notNow => cs.error,
      };

  IconData get icon => switch (this) {
        doable => Icons.check_circle_outline,
        allowed => Icons.check,
        conditional => Icons.rule,
        depends => Icons.alt_route,
        disagree => Icons.call_split,
        notNow => Icons.block,
      };

  String get help => switch (this) {
        doable => 'The texts that speak on this moment allow it',
        allowed => 'No text forbids this moment; none names it as good',
        conditional => 'Allowed if a detail only you know fits (shown below)',
        depends => 'Some texts allow it and others do not; the result '
            'follows the text your family goes by (shown below)',
        disagree => 'As many texts allow it as forbid it',
        notNow => 'A text forbids this moment and the others do not '
            'outweigh it',
      };
}

UStatus ustatusOf(Map<Object?, Object?>? v) {
  final m = jmap(v);
  switch (m['status']) {
    case 'doable':
      if (jlist(m['conditions']).isNotEmpty) {
        return UStatus.conditional;
      }
      return m['grade'] == 'C' ? UStatus.allowed : UStatus.doable;
    case 'contested':
      return UStatus.disagree;
    case 'variant':
    case 'variant_unenumerated':
      return UStatus.depends;
    default:
      return UStatus.notNow;
  }
}

/// A window's status group (windows are doable, or depend on the text
/// followed with "doable" among the outcomes).
UStatus ustatusOfWindow(J w) => w['status'] == 'variant'
    ? UStatus.depends
    : jlist(w['conditions']).isNotEmpty
        ? UStatus.conditional
        : (w['grade'] == 'C' ? UStatus.allowed : UStatus.doable);

String gradeText(Object? g) => switch (g) {
      'A' => 'Grade A: every text that speaks agrees',
      'B' => 'Grade B: most texts agree',
      'C' => 'Grade C: no text forbids it; none names it',
      _ => '',
    };

const Map<String, String> _factorNames = {
  'season': 'Month and season',
  'tithi': 'Tithi',
  'nakshatra': 'Nakshatra',
  'vara': 'Weekday',
  'yoga': 'Yoga',
  'karana': 'Karana',
  'time': 'Time of day',
  'lagna': 'Lagna',
  'pregnancy': 'Pregnancy month',
  'birth_day': 'Days from the birth',
  'journey_day': 'Days from the journey',
  'direction': 'Direction',
  'condition': 'Circumstance',
  'sun_nakshatra': 'Sun nakshatra',
  'jupiter': 'Jupiter',
  'masa': 'Lunar month',
  'paksha': 'Fortnight',
  'tithi_part': 'Part of the tithi',
};

/// A factor key (`nakshatra+tithi`) in words.
String factorText(String key) => key
    .split('+')
    .map((k) => _factorNames[k] ?? k.replaceAll('_', ' '))
    .join(' with ');

String readingText(Object? r) => switch (r) {
      'A' => 'counting the event day as day 1',
      'B' => 'counting from the day after the event',
      _ => '',
    };

/// Local wall time of an ISO string with offset (as the scanner writes it),
/// kept naive in a UTC [DateTime].
DateTime _wall(String iso) {
  final y = int.parse(iso.substring(0, 4));
  final mo = int.parse(iso.substring(5, 7));
  final d = int.parse(iso.substring(8, 10));
  final h = int.parse(iso.substring(11, 13));
  final mi = int.parse(iso.substring(14, 16));
  final s = int.parse(iso.substring(17, 19));
  var us = 0;
  if (iso.length > 19 && iso[19] == '.') {
    final frac = RegExp(r'^\.(\d+)').firstMatch(iso.substring(19))!.group(1)!;
    us = int.parse(frac.padRight(6, '0').substring(0, 6));
  }
  return DateTime.utc(y, mo, d, h, mi, s, 0, us);
}

// A Julian-day double near 2.46e6 resolves about 40 microseconds, so a
// time within a millisecond of a whole minute is that minute.
const _tick = Duration(milliseconds: 1);
const _dayTick = 1e-3 / 86400;

DateTime _ceilMinute(DateTime t) {
  final f = DateTime.utc(t.year, t.month, t.day, t.hour, t.minute);
  return t.difference(f) <= _tick ? f : f.add(const Duration(minutes: 1));
}

DateTime _floorMinute(DateTime t) {
  final f = DateTime.utc(t.year, t.month, t.day, t.hour, t.minute);
  final n = f.add(const Duration(minutes: 1));
  return n.difference(t) <= _tick ? n : f;
}

const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _mon = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String clockText(DateTime t, {bool seconds = false}) {
  final h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final mm = '${t.minute}'.padLeft(2, '0');
  final ss = seconds ? ':${'${t.second}'.padLeft(2, '0')}' : '';
  return '$h12:$mm$ss ${t.hour < 12 ? 'AM' : 'PM'}';
}

DateTime _dateOnly(DateTime t) => DateTime.utc(t.year, t.month, t.day);

/// `Today`, `Tomorrow` or `Thu 19 Nov`, relative to [today] (place date).
String dayText(DateTime t, DateTime today) {
  final d = _dateOnly(t).difference(_dateOnly(today)).inDays;
  if (d == 0) {
    return 'Today';
  }
  if (d == 1) {
    return 'Tomorrow';
  }
  return '${_wd[t.weekday - 1]} ${t.day} ${_mon[t.month - 1]}';
}

DateTime placeToday(J scan) =>
    DateTime.parse('${scan['start_date']}T00:00:00Z');

/// The shown span of a window: start rounded up and end rounded down to the
/// minute (with seconds when the window is shorter than that).
(DateTime, DateTime, bool) shownSpan(J w) {
  final a = _wall('${w['start_local']}');
  final b = _wall('${w['end_local']}');
  final ca = _ceilMinute(a);
  final fb = _floorMinute(b);
  return fb.isAfter(ca) ? (ca, fb, false) : (a, b, true);
}

/// `7:07 AM – 11:17 AM` on one day, else with both days.
String spanText(J w, DateTime today,
    {bool withDay = true, bool exact = false}) {
  var (a, b, secs) = shownSpan(w);
  if (exact) {
    a = _wall('${w['start_local']}');
    b = _wall('${w['end_local']}');
    secs = true;
  }
  final sameDay = _dateOnly(a) == _dateOnly(b) ||
      (b.hour == 0 &&
          b.minute == 0 &&
          b.second == 0 &&
          _dateOnly(b).difference(_dateOnly(a)).inDays == 1);
  final at = clockText(a, seconds: secs);
  final bt = b.hour == 0 && b.minute == 0 && b.second == 0
      ? 'midnight'
      : clockText(b, seconds: secs);
  if (sameDay) {
    return withDay ? '${dayText(a, today)} $at – $bt' : '$at – $bt';
  }
  return '${dayText(a, today)} $at – ${dayText(b, today)} $bt';
}

/// Windows that overlap local day [i] of the scan.
List<J> windowsOnDay(J act, J scan, int i) {
  final days = jlist(scan['day_jds']);
  if (i + 1 >= days.length) {
    return const [];
  }
  final a = (days[i]! as num).toDouble();
  final b = (days[i + 1]! as num).toDouble();
  return [
    for (final w in jlist(act['windows']))
      // Overlap of more than a millisecond (the Julian-day resolution).
      if ((jmap(w)['end']! as num) > a + _dayTick &&
          (jmap(w)['start']! as num) < b - _dayTick)
        jmap(w),
  ];
}

/// Touching or overlapping windows of one status group joined (display
/// only; rites and day-count readings can give overlapping windows).
List<J> joinTouching(List<J> ws, {bool byRite = false}) {
  final sorted = [...ws]..sort((a, b) {
      final c = (a['start']! as num).compareTo(b['start']! as num);
      return c != 0 ? c : ustatusOfWindow(a).index - ustatusOfWindow(b).index;
    });
  final out = <J>[];
  final lastOf = <String, int>{};
  for (final w in sorted) {
    final g = byRite
        ? '${ustatusOfWindow(w).name}|${w['rite']}|${w['reading']}'
        : ustatusOfWindow(w).name;
    final i = lastOf[g];
    if (i != null && (w['start']! as num) <= (out[i]['end']! as num)) {
      final l = out[i];
      final later = (w['end']! as num) > (l['end']! as num);
      out[i] = {
        ...l,
        if (later) 'end': w['end'],
        if (later) 'end_local': w['end_local'],
        'grade': gradeRankWorse(l['grade'], w['grade']),
      };
    } else {
      lastOf[g] = out.length;
      out.add(w);
    }
  }
  return out;
}

Object? gradeRankWorse(Object? a, Object? b) {
  const r = {'A': 0, 'B': 1, 'C': 2};
  return (r[a] ?? 3) >= (r[b] ?? 3) ? a : b;
}

/// The window containing the scan's instant, if any.
J? currentWindow(J act, J scan) {
  final now = (scan['now_jd'] as num?)?.toDouble();
  if (now == null) {
    return null;
  }
  for (final w in jlist(act['windows'])) {
    final m = jmap(w);
    if ((m['start']! as num) <= now && now < (m['end']! as num)) {
      return m;
    }
  }
  return null;
}

/// The first window starting after the scan's instant.
J? nextWindow(J act, J scan, {bool unconditional = false}) {
  final now = (scan['now_jd'] as num?)?.toDouble() ?? 0;
  for (final w in jlist(act['windows'])) {
    final m = jmap(w);
    if ((m['start']! as num) > now &&
        (!unconditional || jlist(m['conditions']).isEmpty)) {
      return m;
    }
  }
  return null;
}

/// The best windows (unconditional first, then grade, support, length).
List<J> bestWindows(J act) {
  final ws = jlist(act['windows']);
  return [
    for (final i in jlist(act['best']))
      if (i is int && i >= 0 && i < ws.length) jmap(ws[i]),
  ];
}

/// The compiled classifier on the UI side: clause texts and citations,
/// rites, gaps (also-check notes, excluded records).
class UnifiedClauses {
  UnifiedClauses._(this.doc) {
    for (final g in jlist(doc['general'])) {
      final m = jmap(g);
      _general['${m['id']}'] = m;
    }
  }

  final J doc;
  final Map<String, J> _general = {};
  final Map<String, Map<String, J>> _byActivity = {};

  static Future<UnifiedClauses>? _loading;

  /// The decoded classifier once loaded (read synchronously by screens
  /// opened later).
  static UnifiedClauses? loaded;

  static Future<UnifiedClauses> load() => _loading ??= () async {
        final text = await rootBundle.loadString(
            MuhurtaActivitiesController.unifiedAssetPath,
            cache: false);
        final doc = await compute(_decode, text);
        return loaded = UnifiedClauses._(doc);
      }();

  static J _decode(String t) => jsonDecode(t) as J;

  /// Uses [text] (the classifier JSON) instead of reading the asset.
  static void preload(String text) {
    final c = loaded = UnifiedClauses._(_decode(text));
    _loading = Future.value(c);
  }

  J activity(String act) => jmap(jmap(doc['activities'])[act]);

  J clause(String act, String id) {
    final m = _byActivity.putIfAbsent(
      act,
      () => {
        for (final c in jlist(activity(act)['clauses']))
          '${jmap(c)['id']}': jmap(c),
      },
    );
    return m[id] ?? _general[id] ?? const {};
  }

  String riteLabel(String act, Object? rite) {
    final rites = activity(act)['rites'];
    if (rites is Map) {
      return '${jmap(rites['$rite'])['label'] ?? ''}';
    }
    final l = '${jmap(jmap(doc['rite_labels'])[act])['$rite'] ?? ''}';
    return l.isNotEmpty ? l : valueLabel(rite);
  }

  int riteCount(String act) {
    final rites = activity(act)['rites'];
    return rites is Map ? rites.length : jlist(rites).length;
  }

  /// The texts that give this activity at least one clause (supplement);
  /// [extended] adds the extended-list texts.
  List<String> contributingTexts(String act, {bool extended = false}) {
    final m = jmap(jmap(doc['contributing_texts'])[act]);
    return [
      for (final w in jlist(m['core'])) '$w',
      if (extended)
        for (final w in jlist(m['extended'])) '$w',
    ];
  }

  /// Clauses of [act] from [work] (display order).
  List<J> clausesOf(String act, String work, {bool extended = false}) => [
        for (final c in jlist(activity(act)['clauses']))
          if ((jmap(c)['work_label'] ?? jmap(c)['work']) == work &&
              (extended || jmap(c)['extended'] != true))
            jmap(c),
      ];

  /// A deciding dimension of a "depends" result in words.
  String dimensionText(String dim) {
    if (dim == 'reading') {
      return 'How the days from the event are counted';
    }
    if (dim == 'year_basis') {
      return 'Whether years are counted from birth or from conception';
    }
    if (dim.startsWith('variant:')) {
      final g = jmap(jmap(doc['group_texts'])[dim.substring(8)]);
      final works = [for (final w in jlist(g['works'])) '$w'];
      if (works.isNotEmpty) {
        return 'Which reading you follow: ${works.join(' or ')}';
      }
      return 'Which reading of the texts you follow';
    }
    return dim.replaceAll('_', ' ');
  }

  /// Field labels of "your details" ([act]'s fields; extended adds the
  /// extended-list texts' fields).
  List<String> fieldsOf(String act, {bool extended = false}) {
    final m = jmap(jmap(doc['activity_fields'])[act]);
    return [
      for (final f in jlist(m['core'])) '$f',
      if (extended)
        for (final f in jlist(m['extended'])) '$f',
    ];
  }

  /// The variant groups of [act] (texts that read a rule differently),
  /// with their options in words; extended-only groups need [extended].
  List<(String, List<String>, Map<String, String>)> groupsOf(String act,
      {bool extended = false}) {
    final out = <(String, List<String>, Map<String, String>)>[];
    for (final g in jlist(doc['groups'])) {
      final m = jmap(g);
      if (!jlist(m['activity_ids']).contains(act)) {
        continue;
      }
      final members = [
        for (final o in jlist(m['options']))
          for (final id in jlist(jmap(o)['member_clause_ids']))
            clause(act, '$id'),
      ];
      if (!extended &&
          members.isNotEmpty &&
          members.every((c) => c['extended'] == true)) {
        continue;
      }
      final t = jmap(jmap(doc['group_texts'])['${m['id']}']);
      out.add((
        '${m['id']}',
        [for (final w in jlist(t['works'])) '$w'],
        {
          for (final e in jmap(t['options']).entries)
            e.key: _optionText('${e.value}', t['works']),
        },
      ));
    }
    return out;
  }

  /// An option in words without the work name the group already shows.
  static String _optionText(String v, Object? works) {
    if (v == 'not following this rule') {
      return 'Not following this rule';
    }
    for (final w in jlist(works)) {
      if (v.startsWith('$w: ')) {
        final r = v.substring('$w: '.length);
        return r.isEmpty ? v : r[0].toUpperCase() + r.substring(1);
      }
    }
    return v;
  }

  J fieldInfo(String field) => jmap(jmap(doc['caller_field_info'])[field]);

  String groupLabel(String group) =>
      '${jmap(doc['caller_field_groups'])[group] ?? group}';

  /// Plain text of a clause: its condition and source.
  String clauseText(String act, String id) {
    final c = clause(act, id);
    if (c.isEmpty) {
      return id;
    }
    return plainSource('${c['text'] ?? c['interp'] ?? ''}');
  }

  String citation(String act, String id) {
    final c = clause(act, id);
    final cit = plainSource('${c['citation'] ?? ''}');
    final work = plainSource('${c['work_label'] ?? c['work'] ?? ''}');
    if (cit.isEmpty) {
      return work;
    }
    return cit.startsWith(work) || work.isEmpty ? cit : '$work, $cit';
  }

  /// A condition entry (`id`, `!id`, `id|id`) in words: repeated
  /// alternatives once, at most [max] of them.
  String conditionText(String act, String cond, {int max = 3}) {
    if (cond.startsWith('!')) {
      return 'Not: ${clauseText(act, cond.substring(1))}';
    }
    final parts =
        {for (final p in cond.split('|')) clauseText(act, p)}.toList();
    if (parts.length <= max) {
      return parts.join(', or ');
    }
    return '${parts.take(max).join(', or ')}, or ${parts.length - max} more';
  }

  /// The details (labels) that the conditions [conds] turn on.
  List<String> neededDetails(String act, Iterable<Object?> conds) {
    final info = jmap(doc['caller_field_info']);
    final out = <String>{};
    void walk(Object? n) {
      if (n is String) {
        final f = info.containsKey(n)
            ? n
            : info.containsKey('events.$n')
                ? 'events.$n'
                : null;
        if (f != null) {
          out.add('${jmap(info[f])['label'] ?? f}');
        }
      } else if (n is List) {
        n.forEach(walk);
      } else if (n is Map) {
        n.values.forEach(walk);
      }
    }

    for (final c in conds) {
      for (final id in '$c'.replaceAll('!', '').split('|')) {
        final cl = clause(act, id);
        walk(cl['ast']);
        walk(cl['when']);
        walk(cl['applicability']);
      }
    }
    return out.toList();
  }

  /// One short line naming what a conditional window needs.
  String needsLine(String act, Iterable<Object?> conds) {
    final n = neededDetails(act, conds);
    if (n.isEmpty) {
      return 'If a detail only you know fits';
    }
    final shown = n.take(3).join('; ');
    return n.length > 3
        ? 'Needs: $shown and ${n.length - 3} more'
        : 'Needs: $shown';
  }
}

/// A status pill.
class UStatusPill extends StatelessWidget {
  const UStatusPill(this.status, {super.key, this.label, this.large = false});
  final UStatus status;
  final String? label;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = status.color(theme.colorScheme);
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
          Icon(status.icon, size: large ? 18 : 14, color: c),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label ?? status.label,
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

/// One line about now: until when it holds, or what blocks it.
String nowLine(J act, J scan) {
  final v = jmap(act['now']);
  final today = placeToday(scan);
  final cur = currentWindow(act, scan);
  switch (ustatusOf(v)) {
    case UStatus.doable:
    case UStatus.allowed:
    case UStatus.conditional:
      if (cur != null) {
        final (_, b, s) = shownSpan(cur);
        return 'Now, until ${dayText(b, today) == 'Today' ? '' : '${dayText(b, today)} '}'
            '${clockText(b, seconds: s)}';
      }
      return 'Now';
    case UStatus.depends:
      final outs = {for (final x in jlist(v['variant_statuses'])) '$x'};
      if (v['status'] == 'variant_unenumerated') {
        return 'Depends on the text you follow (too many readings to list)';
      }
      return outs.contains('doable')
          ? 'Doable under some texts, not under others'
          : 'Depends on the text you follow';
    case UStatus.disagree:
      final f = [for (final x in jlist(v['contested'])) factorText('$x')];
      return f.isEmpty
          ? 'Texts disagree now'
          : 'Texts disagree on ${f.join(', ')}';
    case UStatus.notNow:
      final f = [for (final x in jlist(v['fail_factors'])) factorText('$x')];
      return f.isEmpty ? 'Not now' : 'Not now: ${f.join(', ')}';
  }
}

/// The card lines of an activity: status now, today's windows and the
/// best upcoming one.
class WindowsBrief extends StatelessWidget {
  const WindowsBrief({required this.act, required this.scan, super.key});
  final J act;
  final J scan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = placeToday(scan);
    final st = ustatusOf(jmap(act['now']));
    final todays = joinTouching(windowsOnDay(act, scan, 0));
    final good = [
      for (final w in todays)
        if (ustatusOfWindow(w) == UStatus.doable) w
    ];
    final allowed = [
      for (final w in todays)
        if (ustatusOfWindow(w) == UStatus.allowed) w
    ];
    final cond = [
      for (final w in todays)
        if (ustatusOfWindow(w) == UStatus.conditional) w
    ];
    final dep = [
      for (final w in todays)
        if (ustatusOfWindow(w) == UStatus.depends) w
    ];
    String times(List<J> ws) {
      final shown = ws.take(3).map((w) => spanText(w, today, withDay: false));
      final more = ws.length > 3 ? ' and ${ws.length - 3} more' : '';
      return '${shown.join(', ')}$more';
    }

    final lines = <(String, String)>[
      if (good.isNotEmpty) ('Doable today', times(good)),
      if (allowed.isNotEmpty)
        (good.isEmpty ? 'Allowed today' : 'Also allowed', times(allowed)),
      if (cond.isNotEmpty) ('If your details fit', times(cond)),
      if (dep.isNotEmpty) ('Depends on the text', times(dep)),
    ];
    final best = bestWindows(act);
    final days = scan['days'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            UStatusPill(st),
            Text(nowLine(act, scan), style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 6),
        if (lines.isEmpty)
          Text('No window today', style: theme.textTheme.bodySmall)
        else
          for (final (k, v) in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text.rich(TextSpan(children: [
                TextSpan(
                    text: '$k  ',
                    style: theme.textTheme.labelMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                TextSpan(text: v, style: theme.textTheme.bodySmall),
              ])),
            ),
        if (best.isNotEmpty)
          Text.rich(TextSpan(children: [
            TextSpan(
                text: 'Best in $days days  ',
                style: theme.textTheme.labelMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            TextSpan(
                text: '${spanText(best.first, today)} · '
                    '${best.first['grade'] == null ? UStatus.depends.label.toLowerCase() : 'grade ${best.first['grade']}'}'
                    '${jlist(best.first['conditions']).isNotEmpty ? ', if your details fit' : ''}',
                style: theme.textTheme.bodySmall),
          ]))
        else
          Text('No window in $days days',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.error)),
      ],
    );
  }
}

/// The detail screen's lead card: status now and why, the windows over
/// today / 7 / 14 / 31 days, the best ones, and why there is none.
class UnifiedWhenCard extends StatefulWidget {
  const UnifiedWhenCard({
    required this.controller,
    required this.activity,
    super.key,
  });

  final MuhurtaActivitiesController controller;
  final String activity;

  @override
  State<UnifiedWhenCard> createState() => _UnifiedWhenCardState();
}

class _UnifiedWhenCardState extends State<UnifiedWhenCard> {
  int _range = 1;
  UnifiedClauses? _clauses = UnifiedClauses.loaded;

  @override
  void initState() {
    super.initState();
    if (_clauses != null) {
      return;
    }
    unawaited(UnifiedClauses.load().then((c) {
      if (mounted) {
        setState(() => _clauses = c);
      }
    }, onError: (Object e) => debugPrint('Unified classifier not read: $e')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = widget.controller;
    final scan = c.unified;
    final act = jmap(jmap(scan?['activities'])[widget.activity]);
    final cl = _clauses;
    if (scan == null || act.isEmpty || cl == null) {
      return Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                c.unifiedError != null
                    ? 'Windows not computed: ${c.unifiedError}'
                    : 'Finding the exact windows for the next days',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ]),
        ),
      );
    }
    final today = placeToday(scan);
    final days = scan['days']! as int;
    final ranges = <(int, String)>[
      (1, 'Today'),
      if (days >= 7) (7, '7 days'),
      if (days >= 14) (14, '14 days'),
      if (days >= 31) (31, '31 days'),
    ];
    final range = ranges.any((r) => r.$1 == _range) ? _range : 1;
    final v = jmap(act['now']);
    final st = ustatusOf(v);
    final a = widget.activity;
    final dayLists = [
      for (var i = 0; i < range; i++) joinTouchingDay(act, scan, i),
    ];
    final best = bestWindows(act);
    final label = activityLabel(a);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(label.icon, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(label.name,
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800)),
              ),
            ]),
            if (label.meaning.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(label.meaning, style: theme.textTheme.bodySmall),
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                UStatusPill(st, large: true),
                Text(nowLine(act, scan), style: theme.textTheme.bodyMedium),
              ],
            ),
            const SizedBox(height: 4),
            Text(st.help, style: theme.textTheme.bodySmall),
            _NowReasons(clauses: cl, activity: a, verdict: v),
            const SizedBox(height: 14),
            Text('When', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (n, l) in ranges)
                  ChoiceTag(
                    label: l,
                    selected: range == n,
                    onSelected: (_) => setState(() => _range = n),
                  ),
                if (c.unifiedBusy)
                  const Tag(
                      'Scanning ${MuhurtaActivitiesController.fullDays} days',
                      icon: Icons.hourglass_top),
              ],
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < range; i++)
              if (range == 1 || dayLists[i].isNotEmpty) ...[
                if (range > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 2),
                    child: Text(
                      _dayHeader(scan, i, today),
                      style: theme.textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                if (dayLists[i].isEmpty)
                  Text('No window today', style: theme.textTheme.bodyMedium)
                else
                  for (final w in dayLists[i])
                    _WindowRow(
                      window: w,
                      today: today,
                      clauses: cl,
                      activity: a,
                      showDay: false,
                    ),
              ],
            if (range > 1 && dayLists.every((l) => l.isEmpty))
              Text('No window in these days',
                  style: theme.textTheme.bodyMedium),
            const SizedBox(height: 14),
            Text('Best in the next $days days',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            if (best.isEmpty)
              _NoWindow(clauses: cl, activity: a, act: act, days: days)
            else
              for (final w in best)
                _WindowRow(
                  window: w,
                  today: today,
                  clauses: cl,
                  activity: a,
                  showDay: true,
                ),
            const SizedBox(height: 10),
            Text(
              'Exact times at this place (start rounded up, end rounded '
              'down to the minute; tap a window for the seconds and the '
              'texts). One merged rule set from every classical text on '
              'this activity; grades: A every text that speaks agrees, B '
              'most agree, C none forbids and none names it.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  String _dayHeader(J scan, int i, DateTime today) {
    final d = today.add(Duration(days: i));
    final t = dayText(d, today);
    return t == 'Today' || t == 'Tomorrow'
        ? '$t, ${d.day} ${_mon[d.month - 1]}'
        : t;
  }
}

/// Windows of day [i] with touching same-status ones joined.
List<J> joinTouchingDay(J act, J scan, int i) =>
    joinTouching(windowsOnDay(act, scan, i), byRite: true);

class _NowReasons extends StatelessWidget {
  const _NowReasons({
    required this.clauses,
    required this.activity,
    required this.verdict,
  });

  final UnifiedClauses clauses;
  final String activity;
  final J verdict;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vetoes = [for (final x in jlist(verdict['vetoes'])) '$x'];
    final dissent = [for (final x in jlist(verdict['dissent_ids'])) '$x'];
    final conds = [for (final x in jlist(verdict['conditions'])) '$x'];
    final st = ustatusOf(verdict);
    final rows = <Widget>[];
    if (st == UStatus.notNow || st == UStatus.disagree) {
      for (final id in {...vetoes, ...dissent}) {
        rows.add(_ClauseLine(
            clauses: clauses, activity: activity, id: id, forbid: true));
      }
    }
    if (st == UStatus.depends) {
      rows.addAll(dependsLines(clauses, verdict, theme));
    }
    if (conds.isNotEmpty) {
      rows.add(Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text('Holds only if', style: theme.textTheme.labelLarge),
      ));
      for (final t in {
        for (final c in conds) clauses.conditionText(activity, c)
      }) {
        rows.add(_Bullet(t));
      }
      rows.add(Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
            '${clauses.needsLine(activity, conds)}. Fill these in under '
            'Your details to settle it.',
            style: theme.textTheme.bodySmall
                ?.copyWith(fontStyle: FontStyle.italic)),
      ));
    }
    if (rows.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (st == UStatus.notNow || st == UStatus.disagree)
            Text(st == UStatus.notNow ? 'Forbidden now by' : 'Against now',
                style: theme.textTheme.labelLarge),
          ...rows.take(6),
          if (rows.length > 6)
            ShowMore(
                label: 'More (${rows.length - 6})', children: rows.sublist(6)),
        ],
      ),
    );
  }
}

/// What a "depends on the text you follow" result turns on, and its
/// possible outcomes.
List<Widget> dependsLines(UnifiedClauses clauses, J v, ThemeData theme) {
  final dims = [for (final d in jlist(v['deciding_dimensions'])) '$d'];
  final outs = {
    for (final x in jlist(v['variant_statuses']))
      switch ('$x') {
        'doable' => 'doable',
        'contested' => 'texts disagree',
        _ => 'not now',
      },
  };
  return [
    if (dims.isNotEmpty) ...[
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text('It turns on', style: theme.textTheme.labelLarge),
      ),
      for (final d in dims) _Bullet(clauses.dimensionText(d)),
    ],
    if (outs.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text('Possible results: ${outs.join(', ')}',
            style: theme.textTheme.bodySmall),
      ),
    if (dims.any((d) => d.startsWith('variant:')))
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
            'Pick the reading you follow under "Where the texts differ" '
            'for exact windows.',
            style: theme.textTheme.bodySmall
                ?.copyWith(fontStyle: FontStyle.italic)),
      ),
  ];
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('•  '),
          Expanded(
              child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
        ]),
      );
}

class _ClauseLine extends StatelessWidget {
  const _ClauseLine({
    required this.clauses,
    required this.activity,
    required this.id,
    this.forbid = false,
  });

  final UnifiedClauses clauses;
  final String activity;
  final String id;
  final bool forbid;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = clauses.clause(activity, id);
    final effect = '${c['effect'] ?? ''}';
    final verb = switch (effect) {
      'F' => 'Avoid',
      'R' => 'Only',
      'A' => 'Good',
      'S' => 'Good',
      'D' => 'Generally good',
      'O' => 'Overrides',
      'E' => 'Exempt',
      'W' => 'Not needed',
      _ => 'Says',
    };
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text.rich(TextSpan(children: [
        TextSpan(
            text: '$verb: ',
            style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: forbid ? theme.colorScheme.error : null)),
        TextSpan(
            text: clauses.clauseText(activity, id),
            style: theme.textTheme.bodySmall),
        TextSpan(
            text: '  ${clauses.citation(activity, id)}',
            style: theme.textTheme.labelSmall
                ?.copyWith(color: theme.colorScheme.outline)),
      ])),
    );
  }
}

class _WindowRow extends StatelessWidget {
  const _WindowRow({
    required this.window,
    required this.today,
    required this.clauses,
    required this.activity,
    required this.showDay,
  });

  final J window;
  final DateTime today;
  final UnifiedClauses clauses;
  final String activity;
  final bool showDay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final st = ustatusOfWindow(window);
    final col = st.color(theme.colorScheme);
    final rite = clauses.riteCount(activity) > 1
        ? clauses.riteLabel(activity, window['rite'])
        : '';
    final reading = readingText(window['reading']);
    final sup = jlist(window['support']);
    final extra = [
      if (rite.isNotEmpty) rite,
      if (reading.isNotEmpty) reading,
      if (sup.length == 2) '${sup[0]} for, ${sup[1]} against',
    ].join(' · ');
    final conds = jlist(window['conditions']);
    return InkWell(
      onTap: () => _showWindow(context),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 4,
              height: 36,
              margin: const EdgeInsets.only(right: 10, top: 2),
              decoration: BoxDecoration(
                  color: col, borderRadius: BorderRadius.circular(4)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    spanText(window, today, withDay: showDay),
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${window['grade'] == null ? '' : 'Grade ${window['grade']} · '}'
                    '${st.label}${extra.isEmpty ? '' : ' · $extra'}',
                    style: theme.textTheme.bodySmall,
                  ),
                  if (conds.isNotEmpty)
                    Text(
                      clauses.needsLine(activity, conds),
                      style: theme.textTheme.bodySmall?.copyWith(color: col),
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 18),
          ],
        ),
      ),
    );
  }

  void _showWindow(BuildContext context) {
    final ids = [for (final x in jlist(window['true'])) '$x'];
    final contested = [for (final x in jlist(window['contested'])) '$x'];
    unawaited(showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.95,
          builder: (ctx, sc) => ListView(
            controller: sc,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              Text(spanText(window, today, exact: true),
                  style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(gradeText(window['grade']),
                  style: theme.textTheme.bodyMedium),
              if (window['reading'] != null)
                Text('Day count ${readingText(window['reading'])}',
                    style: theme.textTheme.bodySmall),
              if (window['status'] == 'variant')
                ...dependsLines(clauses, window, theme),
              if (jlist(window['conditions']).isNotEmpty) ...[
                const SizedBox(height: 10),
                Text('Holds only if', style: theme.textTheme.titleSmall),
                for (final t in {
                  for (final cnd in jlist(window['conditions']))
                    clauses.conditionText(activity, '$cnd'),
                })
                  _Bullet(t),
              ],
              if (contested.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                    'Texts disagree on ${contested.map(factorText).join(', ')}',
                    style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: 10),
              Text('What the texts say in this window',
                  style: theme.textTheme.titleSmall),
              for (final id in ids)
                _ClauseLine(clauses: clauses, activity: activity, id: id),
              if (ids.isEmpty)
                Text('No text names this time; none forbids it.',
                    style: theme.textTheme.bodySmall),
            ],
          ),
        );
      },
    ));
  }
}

class _NoWindow extends StatelessWidget {
  const _NoWindow({
    required this.clauses,
    required this.activity,
    required this.act,
    required this.days,
  });

  final UnifiedClauses clauses;
  final String activity;
  final J act;
  final int days;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final blocked = jmap(act['blocked']).entries.toList()
      ..sort((a, b) => (b.value! as num).compareTo(a.value! as num));
    if (jlist(act['windows']).isNotEmpty) {
      return Text(
        'No time in the next $days days that every reading allows; the '
        'times above depend on the text you follow.',
        style: theme.textTheme.bodyMedium,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('No window in the next $days days.',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.error)),
        if (blocked.isNotEmpty)
          Text(
            'What rules it out: ${blocked.take(3).map((e) => '${factorText(e.key)} '
                '(${((e.value! as num) * 100).round()}% of the time)').join(', ')}.',
            style: theme.textTheme.bodySmall,
          ),
      ],
    );
  }
}
