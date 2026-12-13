/// Reads an engine result (`evaluate(...)` JSON) for the screens: the
/// verdict group, what decided it, the details still missing and the
/// counting-origin readings. Nothing here changes a verdict.
library;

import 'activity_labels.dart';
import 'plain_source.dart';

typedef J = Map<String, Object?>;

J jmap(Object? v) => v is Map ? v.cast<String, Object?>() : const {};
List<Object?> jlist(Object? v) => v is List ? v : const [];

/// One rule that decided (or would decide) a verdict.
class DecidingItem {
  const DecidingItem({
    required this.recordId,
    required this.outcome,
    this.factor,
    this.citation,
    this.work,
    this.evidence,
  });

  final String recordId;

  /// Engine outcome / rejection reason (an id; see [outcomeLabel]).
  final String outcome;
  final String? factor;
  final String? citation;
  final String? work;
  final J? evidence;
}

/// A source's result under one counting-origin reading.
class OriginReading {
  const OriginReading(this.reading, this.status, this.reason);
  final String reading;
  final String status;
  final String reason;
}

/// A source whose result depends on the counting origin.
class OriginProfile {
  const OriginProfile(this.work, this.subtitle, this.readings);
  final String work;
  final String subtitle;
  final List<OriginReading> readings;
}

class ActivitySummary {
  const ActivitySummary({
    required this.verdict,
    required this.status,
    required this.reason,
    required this.deciding,
    required this.missingFields,
    required this.voting,
    required this.originProfiles,
  });

  final Verdict verdict;
  final String status;
  final String reason;
  final List<DecidingItem> deciding;

  /// Input fields a deciding source still needs.
  final List<String> missingFields;

  /// The deciding (voting) sources: work and status.
  final List<(String, String)> voting;
  final List<OriginProfile> originProfiles;

  /// One line saying what decided the verdict.
  String headline({Map<String, Object?>? catalogActivity}) {
    switch (verdict) {
      case Verdict.missingInput:
        return missingFields.isEmpty
            ? reasonLabel(reason)
            : 'Needs: ${missingFields.map(fieldLabel).join(', ')}';
      case Verdict.variants:
        if (originProfiles.isNotEmpty &&
            voting.every((v) => v.$2 == 'VARIANT')) {
          return 'Counting origin not stated in text';
        }
        final by = <String, List<String>>{};
        for (final (w, s) in voting) {
          (by[statusLabel(s)] ??= []).add(w);
        }
        return by.entries
            .map((e) => '${e.key}: ${e.value.join(', ')}')
            .join(' · ');
      case Verdict.forbidden:
      case Verdict.allowed:
      case Verdict.qualified:
      case Verdict.cancelled:
        if (deciding.isEmpty) {
          return voting.isEmpty
              ? reasonLabel(reason)
              : 'Per ${voting.map((v) => v.$1).join(', ')}';
        }
        final d = deciding.first;
        final more =
            deciding.length > 1 ? ' and ${deciding.length - 1} more' : '';
        final what =
            d.factor == null ? outcomeLabel(d.outcome) : factorLabel(d.factor);
        return '$what · ${plainSource(d.work ?? d.citation)}$more';
      case Verdict.notStated:
      case Verdict.undetermined:
      case Verdict.invalid:
        return reasonLabel(reason);
    }
  }
}

String workOf(J profile) {
  final meta = jmap(profile['profile_meta']);
  final w = meta['work_key'];
  if (w is String) {
    return w;
  }
  final pid = '${profile['profile_id']}'.split('::');
  return pid.length > 1 ? pid[1] : pid.first;
}

String? _factor(Map<String, Object?>? catalogActivity, String rid) =>
    jmap(jmap(jmap(catalogActivity)['records'])[rid])['factor'] as String?;

const _positive = {
  'ALLOW_MATCHED',
  'REQUIREMENT_MET',
  'QUALIFIED_MATCHED',
  'CANCELLED',
};

ActivitySummary summarize(J result, {Map<String, Object?>? catalogActivity}) {
  final status = '${result['status']}';
  final reason = '${result['reason']}';
  final verdict = verdictOf(status, reason);
  final profiles = [for (final p in jlist(result['profiles'])) jmap(p)];
  final votingIds = {for (final v in jlist(result['voting_profile_ids'])) '$v'};
  final voting = [
    for (final p in profiles)
      if (votingIds.contains('${p['profile_id']}')) p,
  ];
  final byId = {for (final p in profiles) '${p['profile_id']}': p};

  final deciding = <DecidingItem>[];
  final seen = <String>{};
  void add(J o, String outcome, String? pid) {
    final rid = '${o['record_id']}';
    if (!seen.add('$rid|$pid')) {
      return;
    }
    final p = pid == null ? null : byId[pid];
    deciding.add(DecidingItem(
      recordId: rid,
      outcome: outcome,
      factor: _factor(catalogActivity, rid),
      citation: o['citation'] as String?,
      work: p == null ? null : workOf(p),
      evidence: o['evidence'] is Map ? jmap(o['evidence']) : null,
    ));
  }

  if (verdict == Verdict.forbidden) {
    for (final r in jlist(result['rejected_candidates'])) {
      final m = jmap(r);
      add(m, '${m['reason']}', m['profile_id'] as String?);
    }
  }
  if (verdict == Verdict.allowed ||
      verdict == Verdict.qualified ||
      verdict == Verdict.cancelled) {
    for (final p in voting) {
      for (final o in jlist(p['rule_outcomes'])) {
        final m = jmap(o);
        if (_positive.contains(m['outcome'])) {
          add(m, '${m['outcome']}', '${p['profile_id']}');
        }
      }
    }
  }

  final missing = <String>{};
  void collect(Iterable<J> ps) {
    for (final p in ps) {
      for (final o in jlist(p['rule_outcomes'])) {
        final m = jmap(o);
        if (m['outcome'] == 'MISSING_FACT' || m['outcome'] == 'GUARD_UNKNOWN') {
          missing.addAll(jlist(m['missing_fields']).map((f) => '$f'));
        }
      }
    }
  }

  collect(voting);
  if (missing.isEmpty && verdict == Verdict.missingInput) {
    collect(profiles);
  }

  final origin = <OriginProfile>[];
  for (final p in profiles) {
    final oo = jmap(p['origin_outcomes']);
    if (oo.isEmpty) {
      continue;
    }
    origin.add(OriginProfile(
      workOf(p),
      profileSubtitle(jmap(p['profile_meta'])),
      [
        for (final e in oo.entries)
          OriginReading(e.key, '${jmap(e.value)['status']}',
              '${jmap(e.value)['reason']}'),
      ],
    ));
  }

  return ActivitySummary(
    verdict: verdict,
    status: status,
    reason: reason,
    deciding: deciding,
    missingFields: missing.toList()..sort(),
    voting: [for (final p in voting) (workOf(p), '${p['status']}')],
    originProfiles: origin,
  );
}

/// Tithi names within a paksha (1..14; 15 is Purnima or Amavasya).
const tithiNames = [
  'Pratipada',
  'Dwitiya',
  'Tritiya',
  'Chaturthi',
  'Panchami',
  'Shashthi',
  'Saptami',
  'Ashtami',
  'Navami',
  'Dashami',
  'Ekadashi',
  'Dwadashi',
  'Trayodashi',
  'Chaturdashi',
];

/// "Shukla Tritiya", "Purnima", "Amavasya" from the engine facts.
String tithiText(J facts) {
  if (facts['tithi.is_purnima'] == true) {
    return 'Purnima';
  }
  if (facts['tithi.is_amavasya'] == true) {
    return 'Amavasya';
  }
  final n = facts['tithi.ordinal'];
  final name = n is int && n >= 1 && n <= 14 ? tithiNames[n - 1] : '$n';
  return '${facts['paksha'] ?? ''} $name'.trim();
}
