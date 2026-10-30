// Port of astrology/nadi_systems/__init__.py: the package exports and the
// facade over every sage and non-sage Nadi system.
import '../core/constants_data.dart' show nonSageNadiList, sageNadiList;
import '../core/py_compat.dart';
import 'non_sage_nadi.dart';
import 'sage_nadi.dart';

export 'non_sage_nadi.dart' show NonSageNadi;
export 'sage_nadi.dart' show SageNadi;

const _planetMap = {
  'Surya': 'Sun',
  'Chandra': 'Moon',
  'Kuja': 'Mars',
  'Budha': 'Mercury',
  'Guru': 'Jupiter',
  'Shukra': 'Venus',
  'Shani': 'Saturn',
};

/// Every Nadi system: the specialised sage systems, the planet-pivoted
/// Nadis and one shared block for the systems that use the standard Nadi
/// amsa plus navamsa method.
Map<String, Object?> calculateAllNadiSystems(Map<String, Object?> birthData) {
  final sage = SageNadi();
  final nonSage = NonSageNadi();
  final results = <String, Object?>{};

  results['Agastya_Nadi'] = sage.calculateAgastyaNadi(birthData);
  results['Bhrigu_Nandi_Nadi'] = sage.calculateBhriguNadi(birthData);
  results['Saptarishi_Nadi'] = sage.calculateSaptarishiNadi(birthData);
  results['Dhruva_Nadi'] = sage.calculateDhruvaNadi(birthData);
  results['Kaushika_Nadi'] = sage.calculateKaushikaNadi(birthData);

  final planetaryNadis = <String, Object?>{};
  for (final MapEntry(key: name, value: pName) in _planetMap.entries) {
    if (nonSageNadiList.contains(name)) {
      planetaryNadis[name] = nonSage.calculatePlanetaryNadi(pName, birthData);
    }
  }
  results['Planetary_Nadis'] = planetaryNadis;

  final standard = <String>[];
  const specialized = ['Agastya', 'Bhrigu', 'Saptarishi', 'Dhruva', 'Kaushika'];
  for (final name in sageNadiList) {
    if (!specialized.contains(name)) {
      standard.add('$name Nadi');
    }
  }
  for (final name in nonSageNadiList) {
    if (_planetMap.containsKey(name)) {
      continue;
    }
    if (name == 'Chandra_Kala') {
      standard.add('Chandra Kala Nadi (Deva Keralam)');
    } else if (name == 'Dhruva') {
      // Dhruva is computed by the sage handler above.
    } else {
      standard.add('$name Nadi');
    }
  }

  final baseData = sage.calculateGenericSageNadi('Standard', birthData);
  pyListSortLt<String>(standard, (a, b) => pyStrCompare(a, b) < 0);
  results['Standard_Nadi_Systems'] = {
    'description': 'Systems using Nadi Amsa (D150) and Navamsa (D9) indexing.',
    'systems_covered': standard,
    'nadi_amsa': baseData['nadi_amsa'],
    'navamsa_positions': baseData['navamsa_positions'],
  };
  return results;
}
