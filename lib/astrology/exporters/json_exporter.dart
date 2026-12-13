// Port of exporters/json_exporter.py: chart and report JSON files.
import 'dart:io';

import '../core/config.dart' show ayanamsa;
import '../core/constants_data.dart' show zodiacSigns;
import '../core/core.dart' show toDms;
import '../core/py_compat.dart';
import '../core/py_json.dart';
import '../dasha/mudda.dart' show getNakshatraInfo;
import '../horoscope/bhava_chalit.dart' show calculateBhavaBala;
import '../horoscope/divisional.dart' show divisional;
import '../knowledge/planets.dart' show planets;
import '../planetary_status.dart'
    show buildChartPlanetaryStates, getPlanetStatus;

/// Python `os.path.join(a, b)` (POSIX).
String pyOsPathJoin(String a, String b) {
  if (b.startsWith('/')) {
    return b;
  }
  if (a.isEmpty || a.endsWith('/')) {
    return a + b;
  }
  return '$a/$b';
}

/// Python `os.path.dirname` (POSIX).
String pyOsPathDirname(String p) {
  final i = p.lastIndexOf('/') + 1;
  var head = p.substring(0, i);
  if (head.isNotEmpty && head != '/' * head.length) {
    head = head.replaceFirst(RegExp(r'/+$'), '');
  }
  return head;
}

/// Python `os.makedirs(path, exist_ok=True)`.
void _makedirs(String path) {
  if (path.isEmpty) {
    throw PyOSError(2, 'No such file or directory');
  }
  Directory(path).createSync(recursive: true);
}

/// Python `Path(p).resolve()` (non-strict) as text.
String _resolve(String p) {
  final abs = _abspath(p);
  final d = Directory(abs);
  if (d.existsSync()) {
    return d.resolveSymbolicLinksSync();
  }
  return abs;
}

/// Python `os.path.abspath` (POSIX, no symlink resolution).
String _abspath(String p) {
  final abs = p.startsWith('/') ? p : '${Directory.current.path}/$p';
  final out = <String>[];
  for (final c in abs.split('/')) {
    if (c.isEmpty || c == '.') {
      continue;
    }
    if (c == '..') {
      if (out.isNotEmpty) {
        out.removeLast();
      }
      continue;
    }
    out.add(c);
  }
  return '/${out.join('/')}';
}

void exportChart(
  int division,
  Map<String, double> planetsIn,
  double asc, {
  Map<String, Object?>? planetaryStates,
  Map<String, double>? d1Planets,
  Map<String, double>? d9Planets,
  Object? yogas,
  String outDir = 'output',
  String? filename,
  String? chartName,
}) {
  final housesData = {for (var i = 0; i < 12; i++) i: <Map<String, Object?>>[]};

  final allBodies = planetsIn;
  final chartBodies = <String, double>{};
  final divisionalParts = <String, (int, double)>{};

  for (final e in allBodies.entries) {
    final (s, d) = divisional(e.value, division);
    final chartLon = (s * 30.0) + d;
    chartBodies[e.key] = chartLon;
    divisionalParts[e.key] = (s, d);
  }

  final chartStates = buildChartPlanetaryStates(chartBodies, planetaryStates);

  final upagrahas = planets['Upagrahas']!;
  for (final e in chartBodies.entries) {
    final p = e.key;
    final chartLon = e.value;
    final (s, d) = divisionalParts[p]!;
    final (nakName, pada, nakLord) = getNakshatraInfo(chartLon);

    final planetEntry = <String, Object?>{
      'planet': p,
      'longitude': toDms(chartLon),
      'degree': toDms(d),
      'nakshatra': nakName,
      'pada': pada,
      'nakshalord': nakLord,
    };

    if (planets.containsKey(p)) {
      final info = planets[p]!;
      if (info.containsKey('synonyms')) {
        planetEntry['synonyms'] = info['synonyms'];
      }
    } else if (upagrahas.containsKey(p)) {
      final upData = upagrahas[p]! as Map<String, Object>;
      if (upData.containsKey('aliases')) {
        planetEntry['aliases'] = upData['aliases'];
      }
    }

    if (p == 'Parivesha') {
      planetEntry['alias'] = 'Paridhi';
    } else if (p == 'Indrachapa') {
      planetEntry['alias'] = 'Kodanda';
    }

    planetEntry.addAll(
      getPlanetStatus(
        p,
        chartLon,
        planetaryStates: chartStates,
        d1Planets: d1Planets,
        d9Planets: d9Planets,
      ),
    );

    housesData[s]!.add(planetEntry);
  }

  final (ascSign, d) = divisional(asc, division);
  final ascChartLon = (ascSign * 30.0) + d;
  final (nakName, pada, nakLord) = getNakshatraInfo(ascChartLon);
  housesData[ascSign]!.add({
    'planet': 'Asc',
    'longitude': toDms(ascChartLon),
    'degree': toDms(d),
    'nakshatra': nakName,
    'pada': pada,
    'nakshalord': nakLord,
  });

  final chartHouses = <Map<String, Object?>>[];
  for (var h = 1; h < 13; h++) {
    final rashiIdx = pyIntMod(ascSign + h - 1, 12);
    // Stable sort on (planet != "Asc"): Asc first, others in order.
    final row = housesData[rashiIdx]!;
    final sortedPlanets = [
      ...row.where((x) => x['planet'] == 'Asc'),
      ...row.where((x) => x['planet'] != 'Asc'),
    ];

    chartHouses.add({
      'house': h,
      'rashi': zodiacSigns[rashiIdx],
      'planetary_positions': sortedPlanets,
    });
  }

  final finalFilename = (filename != null && filename.isNotEmpty)
      ? filename
      : 'Divisional_Charts/D$division';
  final finalChartname =
      (chartName != null && chartName.isNotEmpty) ? chartName : 'D$division';

  final chart = <String, Object?>{
    'chart': finalChartname,
    'system': 'Parashari',
    'ayanamsa': ayanamsa,
    'source': division > 1 ? 'Derived from D1' : 'Direct Calculation',
    'houses': chartHouses,
  };

  if (pyTruthy(yogas)) {
    chart['yogas'] = yogas;
  }

  final outPath = pyOsPathJoin(outDir, '$finalFilename.json');
  _makedirs(pyOsPathDirname(outPath));
  pyJsonDumpFile(outPath, chart, indent: 2);
}

void exportBhavaChart(
  List<double> cusps,
  Map<String, int> planetMapping,
  Map<String, double> planetsIn, {
  List<double>? midpoints,
  String outDir = 'output',
}) {
  final housesData = <Map<String, Object?>>[];

  final pByH = {for (var i = 1; i < 13; i++) i: <String>[]};
  for (final e in planetMapping.entries) {
    if (e.value != -1) {
      pyMapGet(pByH, e.value).add(e.key);
    }
  }

  final hasMid = midpoints != null && midpoints.isNotEmpty;
  for (var i = 0; i < 12; i++) {
    final hNum = i + 1;
    final cuspDeg = pyListIndex(cusps, i);
    final midDeg = hasMid ? pyListIndex(midpoints, i) : null;

    final signIdx = pyInt(cuspDeg / 30);
    final signName = pyListIndex(zodiacSigns, signIdx);

    final pList = <Map<String, Object?>>[];
    for (final pName in pByH[hNum]!) {
      final lon = pyMapGet(planetsIn, pName);
      final (nak, pad, lord) = getNakshatraInfo(lon);

      double? balaVal;
      if (hasMid) {
        balaVal = calculateBhavaBala(lon, hNum, cusps, midpoints);
      }

      final pObj = <String, Object?>{
        'planet': pName,
        'longitude': toDms(lon),
        'nakshatra': nak,
        'pada': pad,
        'nakshalord': lord,
      };
      if (balaVal != null) {
        pObj['bhava_bala'] = balaVal;
        pObj['strength_desc'] = '${pyFormatF(balaVal, 1)}%';
      }

      pList.add(pObj);
    }

    final hObj = <String, Object?>{
      'house': hNum,
      'cusp_longitude': toDms(cuspDeg),
      'cusp_sign': signName,
      'planetary_positions': pList,
    };
    if (midDeg != null) {
      hObj['midpoint_longitude'] = toDms(midDeg);
    }

    housesData.add(hObj);
  }

  final chart = <String, Object?>{
    'chart': 'Bhava Chalit (Sripati)',
    'system': 'Sripati Paddhati (Manual)',
    'ayanamsa': ayanamsa,
    'houses': housesData,
  };

  final outPath = pyOsPathJoin(
    pyOsPathJoin(outDir, 'Core_Horoscope'),
    'Bhava_Chalit_Chart.json',
  );
  _makedirs(pyOsPathDirname(outPath));
  pyJsonDumpFile(outPath, chart, indent: 2);
}

/// Shadbala, Shodashvarga, friendship and Bhava Bala tables.
void exportShadbala(
  Map<String, Object?> shadbalaData, {
  String outDir = 'output',
}) {
  final baseDir = pyOsPathJoin(outDir, 'Shadbala_Avasthas');
  _makedirs(baseDir);

  void dump(String key, String name) {
    if (shadbalaData.containsKey(key)) {
      pyJsonDumpFile('$baseDir/$name', shadbalaData[key], indent: 2);
    }
  }

  dump('Breakdown', 'Shadbala_Breakdown.json');
  dump('Totals', 'Shadbala_Totals.json');
  dump('Analysis', 'Shadbala_Analysis.json');

  if (shadbalaData.containsKey('Shodashvarga')) {
    final rawTable = shadbalaData['Shodashvarga']! as Map;
    final readableTable = <Object?, Object?>{};
    for (final v in rawTable.entries) {
      final readableRow = <Object?, Object?>{};
      for (final e in (v.value as Map).entries) {
        final signIdx = e.value as num;
        if (1 <= signIdx && signIdx <= 12) {
          readableRow[e.key] = zodiacSigns[(signIdx - 1) as int];
        } else {
          readableRow[e.key] = pyStrOf(signIdx);
        }
      }
      readableTable[v.key] = readableRow;
    }
    pyJsonDumpFile('$baseDir/Shodashvarga_Table.json', readableTable,
        indent: 2);
  }

  dump('Shodashvarga_Bhav', 'Shodashvarga_Bhav_Table.json');

  dump('Friendship_Compound', 'Friendship_Compound.json');
  dump('Friendship_Permanent', 'Friendship_Permanent.json');
  dump('Friendship_Temporal', 'Friendship_Temporal.json');

  if (shadbalaData.containsKey('Friendship') &&
      !shadbalaData.containsKey('Friendship_Compound')) {
    pyJsonDumpFile('$baseDir/Friendship_Table.json', shadbalaData['Friendship'],
        indent: 2);
  }

  dump('Bhava_Bala', 'Bhava_Bala.json');
}

String _sanitizeFilename(String name) => pyStrip(
      String.fromCharCodes(
        name.runes.where(
          (c) =>
              pyIsAlnumRune(c) ||
              c == 0x20 ||
              c == 0x2E ||
              c == 0x5F ||
              c == 0x2D,
        ),
      ),
    );

String _outPath(String outDir, String filename, String plainDir) {
  final base = _resolve(outDir);
  if (filename.contains('/') || filename.contains(r'\')) {
    final parts = filename.replaceAll(r'\', '/').split('/');
    final safeParts = [
      for (final p in parts)
        if (p.isNotEmpty) _sanitizeFilename(p),
    ];
    return pyPathJoinWithSuffix(base, safeParts, '.json');
  }
  final name = '${_sanitizeFilename(filename)}.json';
  return pyPathJoinWithSuffix(
    base,
    [if (plainDir.isNotEmpty) plainDir, name],
    '.json',
  );
}

Object? _isoformatDates(Object? obj) {
  if (obj is PyDateTime) {
    return obj.isoformat();
  }
  if (obj is Map) {
    return {for (final e in obj.entries) e.key: _isoformatDates(e.value)};
  }
  if (obj is List) {
    return [for (final i in obj) _isoformatDates(i)];
  }
  return obj;
}

/// Dasha timeline with datetimes as ISO text. Returns the path written.
String exportDashaTimeline(
  Object? timeline, {
  String filename = 'Vimsottari_Dasha',
  String outDir = 'output',
}) {
  final serializedData = _isoformatDates(timeline);
  final outPath = _outPath(outDir, filename, 'Dashas');

  print('DEBUG: Exporting Dasha Timeline to $outPath');
  _makedirs(pyOsPathDirname(outPath));
  pyJsonDumpFile(outPath, serializedData, indent: 2);
  return outPath;
}

/// Arbitrary data as JSON; datetimes as ISO text, other unknown values as
/// their text. Returns the path written.
String exportGenericData(
  String filename,
  Object? data, {
  String outDir = 'output',
}) {
  final outPath = _outPath(outDir, filename, '');
  _makedirs(pyOsPathDirname(outPath));
  pyJsonDumpFile(
    outPath,
    data,
    indent: 2,
    defaultFn: (o) => o is PyDateTime ? o.isoformat() : '$o',
  );
  return outPath;
}

void _dumpTo(String outDir, String sub, String name, Object? data,
    {Object? Function(Object? o)? defaultFn}) {
  final outPath = _resolve(pyOsPathJoin(pyOsPathJoin(outDir, sub), name));
  _makedirs(pyOsPathDirname(outPath));
  pyJsonDumpFile(outPath, data, indent: 2, defaultFn: defaultFn);
}

void exportSudarshana(Object? sudarshanaData, {String outDir = 'output'}) =>
    _dumpTo(
        outDir, 'Esoteric_Mystic', 'Sudarshana_Chakra.json', sudarshanaData);

void exportTripataki(Object? tripatakiData, {String outDir = 'output'}) =>
    _dumpTo(outDir, 'Esoteric_Mystic', 'TriPataki_Chakra.json', tripatakiData);

void exportArgala(Object? argalaData, {String outDir = 'output'}) =>
    _dumpTo(outDir, 'Jaimini', 'Jaimini_Argala.json', argalaData);

/// Master marriage analysis plus its summary file.
void exportMarriageAnalysis(
  Map<String, Object?> marriageData, {
  String outDir = 'output',
}) {
  Object? str(Object? o) => o is PyDateTime ? o.toString() : '$o';
  final outPath = pyOsPathJoin(
    pyOsPathJoin(outDir, 'Relationship'),
    'Master_Marriage_Analysis.json',
  );
  _makedirs(pyOsPathDirname(outPath));
  pyJsonDumpFile(outPath, marriageData, indent: 2, defaultFn: str);

  final summary = <String, Object?>{
    'Metadata': marriageData.containsKey('Metadata')
        ? marriageData['Metadata']
        : <String, Object?>{},
    'Master_Synthesis': marriageData.containsKey('Part_12_Master_Synthesis')
        ? marriageData['Part_12_Master_Synthesis']
        : <String, Object?>{},
  };
  final summaryPath = pyOsPathJoin(
    pyOsPathJoin(outDir, 'Relationship'),
    'Marriage_Summary.json',
  );
  pyJsonDumpFile(summaryPath, summary, indent: 2, defaultFn: str);
}
