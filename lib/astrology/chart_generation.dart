// Port of astrology/chart_generation.py: the chart payloads for the UI,
// produced through the exporter and read back.
import 'dart:convert';
import 'dart:io';

import 'astronomy/ephemeris.dart' show getAscendant, getJulianDay, getPlanets;
import 'astronomy/retro_combust.dart' show computeRetrogradeAndCombust;
import 'core/py_compat.dart';
import 'exporters/json_exporter.dart' show exportBhavaChart, exportChart;
import 'horoscope/bhava_chalit.dart'
    show bhavaChalitCusps, getHousePlanetMapping;
import 'horoscope/divisional.dart' show divisional;
import 'horoscope/points.dart'
    show computeAllUpagrahas, computePranapada, getAllSpecialLagnasRaw;
import 'planetary_status.dart' show buildChartPlanetaryStates;
import 'strengths/shadbala.dart' show ShadbalaCalculator;
import 'yogas/engine.dart';

/// The yoga catalog (Python `tests/data/yogas_merged_comprehensive.json`,
/// the same file as the bundled asset).
const String yogaDbPath = 'assets/astrology/yogas_merged_comprehensive.json';

Map<String, Object?> _loadYogaRules(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    return {};
  }
  final yogaData = jsonDecode(file.readAsStringSync());
  List<Object?> yogaList;
  if (yogaData is Map && yogaData.containsKey('yogas')) {
    yogaList = yogaData['yogas'] as List<Object?>;
  } else if (yogaData is List) {
    yogaList = yogaData.cast<Object?>();
  } else {
    yogaList = [];
  }
  final out = <String, Object?>{};
  for (final y in yogaList) {
    final yoga = y! as Map;
    final name = yoga.containsKey('name') ? yoga['name'] : '';
    out[name as String] =
        yoga.containsKey('rule') ? yoga['rule'] : 'No specific rule defined';
  }
  return out;
}

void _attachYogaRules(
  List<Map<String, Object?>> yogas,
  Map<String, Object?> yogaRules,
) {
  for (final yoga in yogas) {
    final name = yoga.containsKey('name') ? yoga['name'] : '';
    if (yogaRules.containsKey(name)) {
      yoga['rule'] = yogaRules[name];
    }
  }
}

Object? _readJson(String path) => jsonDecode(File(path).readAsStringSync());

final RegExp _digits = RegExp(r'^\d+$');

int _chartKeyCompare(Map<String, Object?> a, Map<String, Object?> b) {
  (int, Object) key(Map<String, Object?> item) {
    final k = item['key']! as String;
    if (k.startsWith('D') && _digits.hasMatch(k.substring(1))) {
      return (0, int.parse(k.substring(1)));
    }
    return (1, k);
  }

  final (ga, va) = key(a);
  final (gb, vb) = key(b);
  if (ga != gb) {
    return ga.compareTo(gb);
  }
  if (va is int) {
    return va.compareTo(vb as int);
  }
  return pyStrCompare(va as String, vb as String);
}

/// Chart JSON payloads through the same export path as the full report:
/// the divisional charts in [divisions], the Sun and Moon charts and the
/// Bhava Chalit chart, sorted D-charts first by number, then by key.
List<Map<String, Object?>> generateMainEquivalentCharts(
  Map<String, Object> birth,
  List<int> divisions, {
  String dbPath = yogaDbPath,
}) {
  final planets = getPlanets(birth);
  final asc = getAscendant(birth);
  final jd = getJulianDay(birth);
  final planetaryStates = computeRetrogradeAndCombust(jd, useNodes: 'mean');

  final sunLon = planets['Sun']!;
  final upagrahas = computeAllUpagrahas(sunLon, birth);
  final ppData = computePranapada(birth, 'natal');
  final ppLon = ppData['pranapada_deg']! as double;

  final allBodiesD1 = <String, double>{...planets, ...upagrahas};
  allBodiesD1['Pranapada'] = ppLon;
  allBodiesD1.addAll(
    getAllSpecialLagnasRaw(
      birth,
      pyMapGet(planets, 'Sun'),
      pyMapGet(planets, 'Moon'),
      asc,
      ppLon,
    ),
  );

  final (shadbalaTotals, _) =
      ShadbalaCalculator(planets, asc, jd, birth).calculateAll();
  final yogaOptions = <String, Object?>{
    'shadbala_virupas': {...shadbalaTotals},
  };

  final yogaRules = _loadYogaRules(dbPath);
  final verifier = YogaVerifier(dbPath);
  final d9Planets = <String, double>{};

  for (final e in allBodiesD1.entries) {
    final (signIdx, degree) = divisional(e.value, 9);
    d9Planets[e.key] = signIdx * 30.0 + degree;
  }

  final charts = <Map<String, Object?>>[];
  final tmp = Directory.systemTemp.createTempSync('vedic_chart_ui_');
  try {
    final outDir = tmp.path;

    for (final division in divisions) {
      final planetsD = <String, double>{};
      for (final e in allBodiesD1.entries) {
        final (signIdx, degree) = divisional(e.value, division);
        planetsD[e.key] = signIdx * 30.0 + degree;
      }

      final (ascSign, ascDegree) = divisional(asc, division);
      final ascD = ascSign * 30.0 + ascDegree;
      final chartStates = buildChartPlanetaryStates(planetsD, planetaryStates);

      final chartYogas = verifier.verifyChart(
        planetsD,
        ascD,
        allBodies: planetsD,
        planetaryStates: chartStates,
        chartType: 'D$division',
        yogaOptions: yogaOptions,
      );
      _attachYogaRules(chartYogas, yogaRules);

      exportChart(
        division,
        allBodiesD1,
        asc,
        planetaryStates: planetaryStates,
        d1Planets: allBodiesD1,
        d9Planets: d9Planets,
        yogas: chartYogas,
        outDir: outDir,
      );
      charts.add({
        'key': 'D$division',
        'type': 'divisional',
        'data': _readJson('$outDir/Divisional_Charts/D$division.json'),
      });
    }

    for (final (body, file, name) in [
      ('Sun', 'Sun_Chart', 'Surya Lagna (Sun Chart)'),
      ('Moon', 'Moon_Chart', 'Chandra Lagna (Moon Chart)'),
    ]) {
      final yogas = verifier.verifyChart(
        planets,
        pyMapGet(planets, body),
        allBodies: allBodiesD1,
        planetaryStates: buildChartPlanetaryStates(planets, planetaryStates),
        yogaOptions: yogaOptions,
      );
      _attachYogaRules(yogas, yogaRules);
      exportChart(
        1,
        allBodiesD1,
        pyMapGet(planets, body),
        planetaryStates: planetaryStates,
        d1Planets: allBodiesD1,
        d9Planets: d9Planets,
        yogas: yogas,
        outDir: outDir,
        filename: 'Divisional_Charts/$file',
        chartName: name,
      );
      charts.add({
        'key': file,
        'type': 'non_divisional',
        'data': _readJson('$outDir/Divisional_Charts/$file.json'),
      });
    }

    final (sandhis, midpoints) = bhavaChalitCusps(
      jd,
      (birth['latitude']! as num).toDouble(),
      (birth['longitude']! as num).toDouble(),
    );
    final mapping = getHousePlanetMapping(planets, (sandhis, midpoints));
    exportBhavaChart(
      sandhis,
      mapping,
      planets,
      midpoints: midpoints,
      outDir: outDir,
    );
    charts.add({
      'key': 'Bhava_Chalit',
      'type': 'non_divisional',
      'data': _readJson('$outDir/Core_Horoscope/Bhava_Chalit_Chart.json'),
    });
  } finally {
    tmp.deleteSync(recursive: true);
  }

  pyListSortLt(charts, (a, b) => _chartKeyCompare(a, b) < 0);
  return charts;
}
