/// Citations and verbatim quotes for engine results.
///
/// Port of `astrology/panchanga/muhurta/activity_rules/evidence.py`: an
/// enriched deep copy in which every rule outcome and rejected candidate
/// carries the record's citation, URL, quote kind, verbatim quote and
/// verbatim interpretation exactly as stored in the vendored record corpus.
library;

import 'engine.dart' show Json, deepCopy;
import 'py_values.dart';
import 'spec_data.dart';

Map<String, Object?>? _specProfilesCache;

Map<String, Object?> get _specProfiles => _specProfilesCache ??= {
      for (final a in spec['activities']! as List<Object?>)
        for (final p in pyItem(a, 'profiles')! as List<Object?>)
          pyItem(p, 'profile_id')! as String: p,
    };

/// Citation, URL, quote kind, verbatim quote and interpretation of one
/// record.
Json recordEvidence(String rid) {
  final r = rec[rid]! as Json;
  final raw = r['raw']! as Json;
  return {
    'record_id': rid,
    'profile_id': r['profile_id'],
    'citation': raw['citation'],
    'url': raw['url'],
    'quote_kind': raw['quote_kind'],
    'quote_verbatim': raw['quote'],
    'interpretation_verbatim': raw['interpretation'],
    'source_status_claim': r['source_status_claim'],
    'independently_primary_verified': r['independently_primary_verified'],
    'pair_support_evidence_tier': r['pair_support_evidence_tier'],
    'variant_group_ids': [
      ...((r['variant_group_ids'] as List<Object?>?) ?? [])
    ],
  };
}

void _enrichOutcomes(Object? outcomes) {
  for (final o in (outcomes as List<Object?>?) ?? const <Object?>[]) {
    if (o is Map<String, Object?> && rec.containsKey(o['record_id'])) {
      o['evidence'] = recordEvidence(o['record_id']! as String);
    }
  }
}

void _enrichProfile(Json pr) {
  _enrichOutcomes(pr['rule_outcomes']);
  _enrichOutcomes(pr['rejected_candidates']);
  for (final vo in (pr['variant_outcomes'] as List<Object?>?) ?? const []) {
    _enrichOutcomes((vo! as Json)['rejected']);
  }
  final pid = pr['profile_id'];
  if (profiles.containsKey(pid)) {
    final sp = _specProfiles[pid]! as Json;
    pr['profile_meta'] = {
      'work_key': sp['work_key'],
      'edition_family': sp['edition_family'],
      'layer': sp['layer'],
      'source_classes': sp['source_classes'],
      'modern_or_documentary': sp['modern_or_documentary'],
      'mediated_quotation': sp['mediated_quotation'],
      'stages': sp['stages'],
      'variant_group_ids': sp['variant_group_ids'],
    };
  }
}

/// Deep copy of an engine result with citations and verbatim quotes
/// attached.
Json withEvidence(Json res) {
  final out = deepCopy(res)! as Json;
  if (out.containsKey('profiles')) {
    for (final pr in out['profiles']! as List<Object?>) {
      _enrichProfile(pr! as Json);
    }
    _enrichOutcomes(out['rejected_candidates']);
  } else {
    _enrichProfile(out);
  }
  return out;
}

/// A variant group with its selectable options, verbatim title and default.
Json variantGroupInfo(String gid) {
  final g = groups[gid]! as Json;
  return {
    'id': g['id'],
    'scope': g['scope'],
    'status': g['status'],
    'default': g['default'],
    'title_verbatim': g['title_verbatim'],
    'note_verbatim': g['note_verbatim'],
    'options': [
      for (final o in (g['options']! as List<Object?>).cast<Json>())
        {
          'id': o['id'],
          'label': o['label'],
          'member_record_ids': [
            ...((o['member_record_ids'] as List<Object?>?) ?? []),
          ],
        },
    ],
  };
}
