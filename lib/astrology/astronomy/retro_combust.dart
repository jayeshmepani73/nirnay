/// Port of `astronomy/retro_combust.py`.
///
/// Retrograde and Combustion Detection
///
/// Implements classical Vedic planetary state detection:
/// - Retrograde (Vakri): speed < 0
/// - Stationary: |speed| ≈ 0
/// - Combustion (Astangata): angular separation from Sun within canonical orbs
///
/// Sources:
/// - Surya-Siddhanta (canonical combustion orbs)
/// - BPHS and classical texts (outer planet retrograde exclusion)
/// - Wikipedia Vakri grahas, Sri Garuda combustion references
library;

import '../core/constants.dart'
    show combustionOrbs, combustionOrbsRetro, jmePlanetIds;
import '../core/core.dart' show normalize;
import '../core/py_compat.dart';
import 'jme_compat.dart' as jme;

/// Calculate shortest arc between two longitudes (0-180 degrees).
double minimalAngularSeparation(double a, double b) {
  final d = (normalize(a) - normalize(b)).abs();
  return pyMin(d, 360.0 - d);
}

/// Combustion orbs (`COMBUST_ORBS` alias of `COMBUSTION_ORBS`).
const Map<String, double> combustOrbs = combustionOrbs;

/// Retrograde combustion orbs (`COMBUST_ORBS_RETRO`).
const Map<String, double> combustOrbsRetro = combustionOrbsRetro;

/// Planet mapping (excluding Sun for combustion check).
final Map<String, int> planetIds = {
  for (final MapEntry(key: k, value: v) in jmePlanetIds.entries)
    if (k != 'Sun') k: v,
};

/// Compute retrograde and combustion states for all planets.
///
/// [useNodes] 'mean' or 'true' affects Rahu/Ketu handling; [stationTol] is
/// the degrees/day threshold for stationary detection; [flags] defaults to
/// JME | SIDEREAL | SPEED.
Map<String, Map<String, Object?>> computeRetrogradeAndCombust(
  double jdUt, {
  String useNodes = 'mean',
  double stationTol = 1e-6,
  int? flags,
  Set<String>? only,
}) {
  final fl = flags ?? (jme.flgJme | jme.flgSidereal | jme.flgSpeed);

  final out = <String, Map<String, Object?>>{};

  // Get Sun position first
  final sunXx = jme.calcUt(jdUt, jme.sun, fl).$1;
  final sunLon = normalize(sunXx[0]);

  for (final MapEntry(key: pname, value: pid) in planetIds.entries) {
    if (only != null && !only.contains(pname)) {
      continue;
    }
    final xx = jme.calcUt(jdUt, pid, fl).$1;
    final lon = normalize(xx[0]);
    final speed = xx[3]; // longitudinal speed in degrees/day

    // Retrograde detection
    bool isRetro;
    if (pname == 'Moon') {
      isRetro = false;
    } else if (pname == 'Rahu') {
      // Mean node is always retrograde; true node can vary
      isRetro = useNodes == 'mean' || speed < 0.0;
    } else {
      isRetro = speed < 0.0;
    }

    // Stationary detection
    final isStationary = speed.abs() <= stationTol;

    // Combustion calculation
    final sep = minimalAngularSeparation(lon, sunLon);

    // Select appropriate orb
    var orb = combustOrbs[pname];
    if (isRetro && combustOrbsRetro.containsKey(pname)) {
      orb = combustOrbsRetro[pname];
    }

    // Apply classical rule: outer planets cannot be combust when retrograde
    bool isCombust;
    String notes;
    if (['Mars', 'Jupiter', 'Saturn'].contains(pname) && isRetro) {
      isCombust = false;
      notes = 'Outer planet retrograde → combustion excluded (classical rule)';
    } else {
      isCombust = orb != null && sep <= orb;
      final orbText = orb == null ? 'None' : pyReprFloat(orb);
      if (isCombust) {
        notes = 'sep=${pyFormatF(sep, 3)}° ≤ orb($orbText°)';
      } else {
        // Python truthiness of a float orb: non-zero.
        notes = orb != null && orb != 0.0
            ? 'sep=${pyFormatF(sep, 3)}° > orb($orbText°)'
            : 'no orb defined';
      }
    }

    // Add Ketu (opposite of Rahu)
    if (pname == 'Rahu') {
      final ketuLon = normalize(lon + 180.0);
      final ketuSep = minimalAngularSeparation(ketuLon, sunLon);
      const ketuIsCombust = false; // Nodes typically not considered

      out['Ketu'] = {
        'lon': ketuLon,
        'speed_deg_per_day': speed,
        'is_retrograde': isRetro,
        'is_stationary': isStationary,
        'is_combust': ketuIsCombust,
        'separation_from_sun': ketuSep,
        'orb_used': null,
        'notes': 'Ketu (opposite of Rahu); nodes not typically combust',
      };
    }

    out[pname] = {
      'lon': lon,
      'speed_deg_per_day': speed,
      'is_retrograde': isRetro,
      'is_stationary': isStationary,
      'is_combust': isCombust,
      'separation_from_sun': sep,
      'orb_used': orb,
      'notes': notes,
    };
  }

  return out;
}
