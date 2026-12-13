/// Text-only muhurta activity rules (spec RULESPEC-1.0.2, vendored JSON).
///
/// Port of `astrology/panchanga/muhurta/activity_rules/__init__.py`:
///
/// * [buildConfig] – spec default config with caller switches, tradition
///   (variant) selections, profile selection and disabled records;
/// * [evaluate] – evaluate one activity for a fact map, optionally with
///   citations and verbatim quotes attached;
/// * [evaluateSourceProfile] – evaluate one source profile;
/// * [listActivities], [listProfiles], [profileVariantGroups] – catalogue of
///   what can be selected.
///
/// Verdicts: ALLOWED, FORBIDDEN, QUALIFIED, VARIANT, NOT_STATED, CANCELLED,
/// UNKNOWN, INVALID_INPUT (`evaluation_spec.json` "verdicts").
library;

import 'package:flutter/services.dart' show rootBundle;

import '../../../core/py_compat.dart' show pyStrCompare;
import 'engine.dart';
import 'evidence.dart';
import 'spec_data.dart';

export 'engine.dart';
export 'evidence.dart';
export 'spec_data.dart';

/// Spec default config (`config.json`) updated with the caller's choices.
///
/// [switches] updates `optional_flags`; unknown names are kept so that the
/// engine reports INVALID_INPUT.INVALID_CONFIG. [traditionSelection] maps a
/// variant-group id to one of its option ids (or `ALL_UNRESOLVED`); groups
/// not named stay as in `config.json`.
Json buildConfig({
  Map<String, bool>? switches,
  Map<String, String>? traditionSelection,
  Map<String, String>? profileSelection,
  List<String>? disabledRuleIds,
  String? evaluationMode,
}) {
  final cfg = deepCopy(config)! as Json;
  if (switches != null && switches.isNotEmpty) {
    (cfg['optional_flags']! as Json).addAll(switches);
  }
  if (traditionSelection != null && traditionSelection.isNotEmpty) {
    (cfg['tradition_selection']! as Json).addAll(traditionSelection);
  }
  if (profileSelection != null && profileSelection.isNotEmpty) {
    (cfg['profile_selection']! as Json).addAll(profileSelection);
  }
  if (disabledRuleIds != null) {
    cfg['disabled_rule_ids'] = List<Object?>.of(disabledRuleIds);
  }
  if (evaluationMode != null) {
    cfg['evaluation_mode'] = evaluationMode;
  }
  return cfg;
}

/// Evaluate one activity over all (or the selected) source profiles.
Json evaluate(
  String activity,
  Json facts, {
  Json? config,
  bool includeEvidence = true,
}) {
  final res = evaluateActivity(activity, facts, config)
    ..['spec_version'] = specVersion;
  return includeEvidence ? withEvidence(res) : res;
}

/// Evaluate one source profile (`<activity>::<work>::<edition>::<layer>`).
Json evaluateSourceProfile(
  String profileId,
  Json facts, {
  Json? config,
  bool includeEvidence = true,
}) {
  final cfg = config ?? defaultConfig();
  if (!profiles.containsKey(profileId)) {
    return result('INVALID_INPUT', 'UNKNOWN_PROFILE', valid: false);
  }
  final ce = validateConfig(cfg);
  if (ce.isNotEmpty) {
    return result('INVALID_INPUT', 'INVALID_CONFIG',
        valid: false, extra: {'errors': ce});
  }
  final fe = validateFacts(facts);
  if (fe.isNotEmpty) {
    return result('INVALID_INPUT', 'INVALID_FACTS',
        valid: false, extra: {'errors': fe});
  }
  final res = evaluateProfile(profileId, facts, cfg)
    ..['spec_version'] = specVersion;
  return includeEvidence ? withEvidence(res) : res;
}

/// Activities in spec order (priorities first) with their complete profiles.
List<Json> listActivities() => [
      for (final a in (spec['activities']! as List<Object?>).cast<Json>())
        {
          'activity_id': a['activity_id'],
          'priority': a['priority'],
          'griha_pravesh_subtype': a['griha_pravesh_subtype'],
          'required_inputs_executable': a['required_inputs_executable'],
          'complete_profile_ids': a['complete_profile_ids'],
        },
    ];

/// Source-profile ids of one activity (sorted, as the engine evaluates
/// them).
List<String> listProfiles(String activity) =>
    List<String>.of(profilesOf[activity] ?? const [])..sort(pyStrCompare);

/// Every variant group of a profile with its selectable options.
List<Json> profileVariantGroups(String profileId) => [
      for (final g in (profiles[profileId]! as Json)['variant_group_ids']!
          as List<Object?>)
        variantGroupInfo(g! as String),
    ];

/// The vendored spec texts from the Flutter assets (file name -> text) and
/// MANIFEST.json, for [loadSpecData].
Future<(Map<String, String>, String)> loadSpecAssets() async {
  final texts = <String, String>{
    for (final n in specFileNames)
      n: await rootBundle.loadString('$specAssetDir/$n', cache: false),
  };
  final manifestText =
      await rootBundle.loadString('$specAssetDir/MANIFEST.json', cache: false);
  return (texts, manifestText);
}
