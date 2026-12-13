// Port of astrology/medical/samudrika.py: Samudrika Shastra evaluation of
// body measurements (in angulas) and qualitative traits.
import '../core/constants_data.dart' show idealProportions;
import '../core/py_compat.dart';

String _label(String part) => pyTitle(part.replaceAll('_', ' '));

/// Evaluates measurements and traits against the classical ideals.
Map<String, Object?> evaluateSamudrikaTraits(
    Map<String, num> physicalMeasurements, Map<String, String> traits) {
  final evalResults = <String>[];
  var harmonyScore = 0.0;
  var totalChecks = 0;

  for (final e in idealProportions.entries) {
    final part = e.key;
    final idealVal = e.value;
    if (physicalMeasurements.containsKey(part)) {
      totalChecks += 1;
      final actualVal = physicalMeasurements[part]!;
      final variance = (actualVal - idealVal).abs() / idealVal;
      if (variance <= 0.05) {
        harmonyScore += 1.0;
        evalResults.add('${_label(part)} is perfectly proportioned '
            '(${pyStr(actualVal)} Angulas). Indicates balanced karma in this '
            'area.');
      } else if (actualVal > idealVal) {
        harmonyScore += 0.5;
        evalResults.add('${_label(part)} is elongated (${pyStr(actualVal)} vs '
            '${pyStr(idealVal)} ideal). Suggests over-development or excess '
            'energy in related traits.');
      } else {
        evalResults.add('${_label(part)} is diminished (${pyStr(actualVal)} vs '
            '${pyStr(idealVal)} ideal). Suggests restriction or challenges in '
            'related life areas.');
      }
    }
  }

  if (physicalMeasurements.containsKey('face_length_angulas') &&
      physicalMeasurements.containsKey('nose_length_angulas')) {
    totalChecks += 1;
    final face = physicalMeasurements['face_length_angulas']!.toDouble();
    final nose = physicalMeasurements['nose_length_angulas']!.toDouble();
    final precisionVariance = (face - nose * 3.0).abs();
    if (precisionVariance <= 0.5) {
      harmonyScore += 1.5;
      evalResults.add('High structural symmetry (Tri-bhaga precision var: '
          '${pyFormatF(precisionVariance, 9)}). Indicates a life of stability '
          'and righteous conduct (Dharma).');
    } else {
      evalResults.add('Asymmetrical Tri-bhaga structure (var: '
          '${pyFormatF(precisionVariance, 9)}). Indicates periods of '
          'instability or non-traditional life path.');
    }
  }

  final scorePercentage =
      totalChecks > 0 ? harmonyScore / totalChecks * 100.0 : 0.0;

  final qualitative = <String>[];
  final gait = pyLower(traits['gait'] ?? '');
  if (const ['elephant', 'lion', 'bull', 'swan'].contains(gait)) {
    qualitative.add('Gait (${pyTitle(gait)}): Highly auspicious. Indicates '
        'royalty, leadership, and steady progress.');
  } else if (const ['fast', 'erratic', 'shuffling'].contains(gait)) {
    qualitative.add('Gait (${pyTitle(gait)}): Inauspicious. Indicates '
        'anxiety, instability, or poverty.');
  }

  final complexion = pyLower(traits['complexion'] ?? '');
  if (complexion.contains('golden') ||
      complexion.contains('glowing') ||
      complexion.contains('clear')) {
    qualitative.add('Varna/Kanti (${pyTitle(complexion)}): Auspicious glow '
        '(Prabha). Indicates good health, sattvic nature, and fortune.');
  } else if (complexion.contains('dull') || complexion.contains('pale')) {
    qualitative.add('Varna/Kanti (${pyTitle(complexion)}): Lacks luster '
        '(Nishprabha). May indicate hidden sorrow or poor health.');
  }

  final voice = pyLower(traits['voice'] ?? '');
  if (const ['deep', 'resonant', 'cloud-like', 'clear'].contains(voice)) {
    qualitative.add('Swara (${pyTitle(voice)}): Auspicious voice. Commands '
        'respect and indicates intellectual depth.');
  } else if (const ['broken', 'harsh', 'shrill'].contains(voice)) {
    qualitative.add('Swara (${pyTitle(voice)}): Discordant voice. Suggests '
        'harsh speech or internal conflict.');
  }

  final grahaHints = <String>[];
  if ((physicalMeasurements['forehead_height_angulas'] ?? 0) > 4.5) {
    grahaHints.add(
        'Prominent Forehead suggests strong Jupiter (Brihaspati) influence.');
  }
  if ((physicalMeasurements['nose_length_angulas'] ?? 0) > 4.5) {
    grahaHints.add('Extended Nose profile suggests strong Sun (Surya) or Mars '
        '(Mangala) influence.');
  }
  if (pyLower(traits['eyes'] ?? '').contains('large')) {
    grahaHints.add('Large, expressive eyes suggest strong Moon (Chandra) or '
        'Venus (Shukra) influence.');
  }

  return {
    'paradigm': 'Embodied Timeless Anchor (Paradigm 9)',
    'harmony_percentage': scorePercentage,
    'dimensional_analysis': evalResults,
    'qualitative_analysis': qualitative,
    'astrological_correlations': grahaHints,
    'overall_verdict': scorePercentage >= 80
        ? 'Highly Auspicious (Raja Yoga)'
        : (scorePercentage >= 50 ? 'Balanced (Madhyama)' : 'Challenged (Alpa)'),
  };
}
