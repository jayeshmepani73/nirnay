// Transit scans and nested dasha filters of the relationship engine.
part of 'master_engine.dart';

/// Python `str(x)` for the period bounds (str of a datetime uses a space).
String _s(Object? v) => v is PyDateTime ? v.toString() : pyStr(v);

/// `list(dict.fromkeys(xs))`.
List<String> _uniq(List<String> xs) => xs.toSet().toList();

double _calcLon(double jd, int body, int flags) =>
    jme.calcUt(jd, body, flags).$1[0];

double _jdOf(PyDateTime dt) {
  final u = dt.isAware ? dt.toUtc() : dt;
  return jme.jdFromUtcFields(
    u.year,
    u.month,
    u.day,
    u.hour,
    u.minute,
    u.second,
    u.microsecond,
  );
}

/// `max(a, b)` / `min(a, b)` on datetimes: the first wins a tie.
PyDateTime _maxDt(PyDateTime a, PyDateTime b) => b.compareTo(a) > 0 ? b : a;
PyDateTime _minDt(PyDateTime a, PyDateTime b) => b.compareTo(a) < 0 ? b : a;

/// `low + (high - low) / 2` (timedelta division rounds half to even).
PyDateTime _midpoint(PyDateTime low, PyDateTime high) {
  final d = high.differenceMicros(low);
  final q = pyIntFloorDiv(d, 2);
  final r = d - q * 2;
  final half = r == 1 && q.isOdd ? q + 1 : q;
  return low.addMicros(half);
}

const int _day = 86400000000;

extension _Timing on MasterMarriageEngine {
  /// Parashari double transit: windows where both transit Jupiter and Saturn
  /// aspect or occupy the marriage axes.
  List<Map<String, Object?>> _calculateDoubleTransits(
    String startDateStr,
    String endDateStr,
  ) =>
      _trueCitra(() {
        PyDateTime startDt;
        PyDateTime endDt;
        try {
          startDt = dateutilParse(startDateStr);
          endDt = dateutilParse(endDateStr);
        } on PyValueError {
          return <Map<String, Object?>>[];
        } on PyOverflowError {
          return <Map<String, Object?>>[];
        }
        if (!_windowActive) {
          return <Map<String, Object?>>[];
        }
        if (!startDt.isAware) {
          startDt = ensureUtc(startDt);
        }
        if (!endDt.isAware) {
          endDt = ensureUtc(endDt);
        }
        final (winStart, winEnd) = _predictionWindowDates();
        if (winStart != null && winEnd != null) {
          if (endDt.compareTo(winStart) < 0 || startDt.compareTo(winEnd) > 0) {
            return <Map<String, Object?>>[];
          }
          startDt = _maxDt(startDt, winStart);
          endDt = _minDt(endDt, winEnd);
          if (startDt.compareTo(endDt) > 0) {
            return <Map<String, Object?>>[];
          }
        }

        // (sign_index, label, precise_lon_or_none, profile_category)
        final axes = <(int, String, double?, String)>[];
        // `getattr(self, "precise_asc_lon", ...)`: the attribute is never
        // set, so the sign start is used.
        axes.add((
          ascSign,
          'D1-1H (Lagna)',
          (ascSign * 30).toDouble(),
          'lagna_secondary',
        ));
        axes.add((seventhSign, 'D1-7H', null, 'lagna_secondary'));
        final lagnaLordPlanet = signLords[ascSign];
        if (lagnaLordPlanet != null &&
            lagnaLordPlanet.isNotEmpty &&
            planets.containsKey(lagnaLordPlanet)) {
          axes.add((
            getSign(planets[lagnaLordPlanet]!),
            'D1-1L ($lagnaLordPlanet)',
            planets[lagnaLordPlanet],
            'lagna_secondary',
          ));
        }
        if (planets.containsKey(seventhLord)) {
          axes.add((
            getSign(planets[seventhLord]!),
            'D1-7L ($seventhLord)',
            planets[seventhLord],
            'lagna_secondary',
          ));
        }
        if (planets.containsKey('Moon')) {
          final mSign = getSign(planets['Moon']!);
          axes.add((
            mSign,
            'Moon-1H (Chandra Lagna)',
            planets['Moon'],
            'moon_primary',
          ));
          axes.add(((mSign + 6) % 12, 'Moon-7H', null, 'moon_primary'));
        }
        axes.add((d9AscSign, 'D9-1H (Navamsa Lagna)', null, 'd9_confirmatory'));
        axes.add((d9SeventhSign, 'D9-7H', null, 'd9_confirmatory'));
        if (d9Planets.containsKey(d9SeventhLord)) {
          axes.add((
            getSign(d9Planets[d9SeventhLord]!),
            'D9-7L ($d9SeventhLord)',
            d9Planets[d9SeventhLord],
            'd9_confirmatory',
          ));
        }
        if (planets.containsKey('Venus')) {
          final vD9 = d9Navamsa(planets['Venus']!).$1;
          axes.add((vD9, 'D9-Venus (Kalatrakaraka)', null, 'd9_confirmatory'));
        }

        final matchingWindows = <Map<String, Object?>>[];
        var currentDt = startDt;
        PyDateTime? windowStart;
        Object? currentReason = '';

        while (currentDt.compareTo(endDt) <= 0) {
          final jd = _jdOf(currentDt);
          const flags = jme.flgJme | jme.flgSidereal;
          final jLon = _calcLon(jd, jme.jupiter, flags);
          final sLon = _calcLon(jd, jme.saturn, flags);
          final jSign = getSign(jLon);
          final sSign = getSign(sLon);
          final jAsp = <int, String>{
            jSign: 'Conjunct',
            (jSign + 4) % 12: '5th Aspect',
            (jSign + 6) % 12: '7th Aspect',
            (jSign + 8) % 12: '9th Aspect',
          };
          final sAsp = <int, String>{
            sSign: 'Conjunct',
            (sSign + 2) % 12: '3rd Aspect',
            (sSign + 6) % 12: '7th Aspect',
            (sSign + 9) % 12: '10th Aspect',
          };
          final jHits = <String>[];
          final sHits = <String>[];
          var jCore = false;
          var sCore = false;
          var jHasD9 = false;
          var sHasD9 = false;
          for (final (sIdx, label, natalLon, category) in axes) {
            if (jAsp.containsKey(sIdx)) {
              final hitType = jAsp[sIdx]!;
              if (hitType == 'Conjunct') {
                if (natalLon != null &&
                    getAngularDistance(jLon, natalLon) <= 3.0) {
                  if (label.startsWith('D1-1L (Jupiter)') ||
                      label.startsWith('D1-7L (Jupiter)')) {
                    jHits.add('Jupiter Return (Transiting 7L position)');
                  } else if (label.contains('Lagna') || label.contains('(')) {
                    jHits.add('Transit Jupiter Conjunct Natal $label');
                  } else {
                    jHits.add('Jupiter Transiting $label');
                  }
                } else {
                  jHits.add('Jupiter Transiting $label');
                }
              } else {
                jHits.add('Jupiter $hitType $label');
              }
              if (category == 'moon_primary' || category == 'lagna_secondary') {
                jCore = true;
              }
              if (category == 'd9_confirmatory') {
                jHasD9 = true;
              }
            }
            if (sAsp.containsKey(sIdx)) {
              final hitType = sAsp[sIdx]!;
              if (hitType == 'Conjunct') {
                if (natalLon != null &&
                    getAngularDistance(sLon, natalLon) <= 3.0) {
                  if (label.startsWith('D1-1L (Saturn)') ||
                      label.startsWith('D1-7L (Saturn)')) {
                    sHits.add('Saturn Return (Transiting 1L/7L position)');
                  } else if (label.contains('Lagna') || label.contains('(')) {
                    sHits.add('Transit Saturn Conjunct Natal $label');
                  } else {
                    sHits.add('Saturn Transiting $label');
                  }
                } else {
                  sHits.add('Saturn Transiting $label');
                }
              } else {
                sHits.add('Saturn $hitType $label');
              }
              if (category == 'moon_primary' || category == 'lagna_secondary') {
                sCore = true;
              }
              if (category == 'd9_confirmatory') {
                sHasD9 = true;
              }
            }
          }
          if (jHits.isNotEmpty && sHits.isNotEmpty && jCore && sCore) {
            final confirmations = <Object?>[];
            final reason = <String, Object?>{
              'Transit_Status':
                  'Jup in ${zodiacSigns[jSign]}, Sat in ${zodiacSigns[sSign]}',
              'Jupiter_Aspects': _uniq(jHits),
              'Saturn_Aspects': _uniq(sHits),
              'Confirmations': confirmations,
            };
            if (jHasD9 || sHasD9) {
              confirmations.add('D9 Navamsa confirmation present.');
            }
            if (windowStart == null) {
              windowStart = currentDt;
              currentReason = reason;
            }
          } else {
            if (windowStart != null) {
              matchingWindows.add({
                'Start': windowStart.strftime('%Y-%m-%d'),
                'End': currentDt.strftime('%Y-%m-%d'),
                'Reasoning': currentReason,
              });
              windowStart = null;
            }
          }
          currentDt = currentDt.addMicros(15 * _day);
        }
        if (windowStart != null) {
          matchingWindows.add({
            'Start': windowStart.strftime('%Y-%m-%d'),
            'End': endDt.strftime('%Y-%m-%d'),
            'Reasoning': currentReason,
          });
        }
        return matchingWindows;
      });

  List<Map<String, Object?>> _safeDoubleTransits(Object? start, Object? end) {
    if (_isAgeLikeValue(start) || _isAgeLikeValue(end)) {
      return [];
    }
    return _calculateDoubleTransits(_s(start), _s(end));
  }

  int _getSignAt(int planetId, PyDateTime dt, int flags) =>
      getSign(_calcLon(_jdOf(dt), planetId, flags));

  PyDateTime _locateSignBoundary(
    int planetId,
    PyDateTime low,
    PyDateTime high,
    int currentSign,
    int flags,
  ) {
    if (high.compareTo(low) <= 0) {
      return high;
    }
    if (_getSignAt(planetId, high, flags) == currentSign) {
      return high;
    }
    var lo = low;
    var hi = high;
    for (var i = 0; i < 40; i++) {
      final mid = _midpoint(lo, hi);
      final sign = _getSignAt(planetId, mid, flags);
      if (sign == currentSign) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return hi;
  }

  List<Map<String, Object?>> _getPlanetSignWindows(
    int planetId,
    PyDateTime startDt,
    PyDateTime endDt,
  ) =>
      _trueCitra(() {
        const flags = jme.flgJme | jme.flgSidereal;
        final windows = <Map<String, Object?>>[];
        var current = startDt;
        while (current.compareTo(endDt) < 0) {
          final currentSign = _getSignAt(planetId, current, flags);
          var candidate = current.addMicros(_day);
          while (candidate.compareTo(endDt) < 0 &&
              _getSignAt(planetId, candidate, flags) == currentSign) {
            candidate = candidate.addMicros(_day);
          }
          final boundary = _locateSignBoundary(
            planetId,
            current,
            _minDt(candidate, endDt),
            currentSign,
            flags,
          );
          windows.add({'sign': currentSign, 'start': current, 'end': boundary});
          current = boundary;
        }
        return windows;
      });

  List<(int, String, String)> _prepareFutureAxes() {
    final moonSign = getSign(moonLon);
    final axes = <(int, String, String)>[
      (ascSign, 'D1-Lagna (1H)', 'lagna_secondary'),
      (seventhSign, 'D1-7H (Marriage House)', 'lagna_secondary'),
      (
        getSign(planets['Venus'] ?? ascLon),
        'D1-Venus (Karaka)',
        'lagna_secondary',
      ),
      (
        getSign(planets[seventhLord] ?? ascLon),
        'D1-7L Location',
        'lagna_secondary',
      ),
      (moonSign, 'Moon-1H (Chandra Lagna)', 'moon_primary'),
      ((moonSign + 6) % 12, 'Moon-7H (Marriage House)', 'moon_primary'),
      ((moonSign + 1) % 12, 'Moon-2H (Family)', 'moon_primary'),
      ((moonSign + 10) % 12, 'Moon-11H (Gains)', 'moon_primary'),
    ];
    axes.addAll([
      (d9AscSign, 'D9-1H (Confirmatory)', 'd9_confirmatory'),
      (d9SeventhSign, 'D9-7H (Confirmatory)', 'd9_confirmatory'),
    ]);
    if (d9Planets.containsKey(d9SeventhLord)) {
      axes.add((
        getSign(d9Planets[d9SeventhLord]!),
        'D9-7L ($d9SeventhLord)',
        'd9_confirmatory',
      ));
    }
    if (planets.containsKey('Venus')) {
      final vD9 = d9Navamsa(planets['Venus']!).$1;
      axes.add((vD9, 'D9-Venus (Kalatrakaraka)', 'd9_confirmatory'));
    }
    return axes;
  }

  (Map<String, Object?>, Map<String, int>) _evaluateSignState(
    PyDateTime dt,
    int jSign,
    int sSign,
    List<(int, String, String)> axes,
  ) =>
      _trueCitra(() {
        const flags = jme.flgJme | jme.flgSidereal;
        final jd = _jdOf(dt);
        final jLon = _calcLon(jd, jme.jupiter, flags);
        final sLon = _calcLon(jd, jme.saturn, flags);
        final jAsp = <int, String>{
          jSign: 'Transit',
          (jSign + 4) % 12: '5th Aspect',
          (jSign + 6) % 12: '7th Aspect',
          (jSign + 8) % 12: '9th Aspect',
        };
        final sAsp = <int, String>{
          sSign: 'Transit',
          (sSign + 2) % 12: '3rd Aspect',
          (sSign + 6) % 12: '7th Aspect',
          (sSign + 9) % 12: '10th Aspect',
        };
        final hits = <String, List<String>>{
          'Transits': [],
          'Conjunctions': [],
          'Aspects': [],
          'Returns': [],
        };
        final categoryHits = <String, int>{
          'moon_primary': 0,
          'lagna_secondary': 0,
          'd9_confirmatory': 0,
        };
        for (final (sIdx, label, category) in axes) {
          if (jSign == sIdx) {
            for (final MapEntry(key: n, value: lon) in planets.entries) {
              if (getSign(lon) == sIdx) {
                final dist = getAngularDistance(lon, jLon);
                if (dist < 8.0) {
                  final orb = pyFormatF(dist, 2);
                  if (n == 'Jupiter') {
                    hits['Returns']!.add(
                      'Jupiter Return (Orb $orb°) - Activating $label',
                    );
                  } else {
                    hits['Conjunctions']!.add(
                      'Transit Jupiter Conjunct Natal $n (Orb $orb°) - Activating $label',
                    );
                  }
                }
              }
            }
            hits['Transits']!.add(
              'Jupiter Transit through ${zodiacSigns[sIdx]} ($label)',
            );
            categoryHits[category] = categoryHits[category]! + 1;
          } else if (jAsp.containsKey(sIdx)) {
            hits['Aspects']!.add('Jupiter ${jAsp[sIdx]} on $label');
            categoryHits[category] = categoryHits[category]! + 1;
          }
          if (sSign == sIdx) {
            for (final MapEntry(key: n, value: lon) in planets.entries) {
              if (getSign(lon) == sIdx) {
                final dist = getAngularDistance(lon, sLon);
                if (dist < 8.0) {
                  final orb = pyFormatF(dist, 2);
                  if (n == 'Saturn') {
                    hits['Returns']!.add(
                      'Saturn Return (Orb $orb°) - Activating $label',
                    );
                  } else {
                    hits['Conjunctions']!.add(
                      'Transit Saturn Conjunct Natal $n (Orb $orb°) - Activating $label',
                    );
                  }
                }
              }
            }
            hits['Transits']!.add(
              'Saturn Transit through ${zodiacSigns[sIdx]} ($label)',
            );
            categoryHits[category] = categoryHits[category]! + 1;
          } else if (sAsp.containsKey(sIdx)) {
            hits['Aspects']!.add('Saturn ${sAsp[sIdx]} on $label');
            categoryHits[category] = categoryHits[category]! + 1;
          }
        }
        final active = <String, Object?>{
          for (final e in hits.entries)
            if (e.value.isNotEmpty) e.key: e.value,
        };
        return (active, categoryHits);
      });

  Map<String, Object?> _buildFutureWindow(
    PyDateTime windowStart,
    PyDateTime windowEnd,
    int jSign,
    int sSign,
    List<(int, String, String)> axes,
  ) {
    final midpoint = _midpoint(windowStart, windowEnd);
    final (activeEvents, ch) = _evaluateSignState(midpoint, jSign, sSign, axes);
    return {
      'Window_Start': windowStart.isoformat(),
      'Window_End': windowEnd.isoformat(),
      'Sign_State': 'Jup-${zodiacSigns[jSign]}, Sat-${zodiacSigns[sSign]}',
      'Active_Events': activeEvents,
      'Trigger_Status': {
        'Primary_Moon_Active': ch['moon_primary']! > 0,
        'Secondary_Lagna_Active': ch['lagna_secondary']! > 0,
        'D9_Confirmation_Active': ch['d9_confirmatory']! > 0,
        'Parashari_Transit_Qualified':
            ch['moon_primary']! > 0 || ch['lagna_secondary']! > 0,
      },
      'Rule_Profile': {
        'Parashari_Core': {
          'Moon_Primary': ch['moon_primary'],
          'Lagna_Secondary': ch['lagna_secondary'],
          'D9_Confirmatory': ch['d9_confirmatory'],
        },
        'Note':
            'Vivaha Saham and Tajika annual triggers are intentionally excluded from this Parashari transit summary.',
      },
    };
  }

  /// Clip a raw period; null when it falls outside the window.
  (Object?, Object?)? _clipOrRaw(Object? rawStart, Object? rawEnd) {
    if (_t(rawStart) && _t(rawEnd)) {
      return _clipPeriodToPredictionWindow(rawStart, rawEnd);
    }
    return (rawStart, rawEnd);
  }

  List<Map<String, Object?>> _findVimsottariPeriodsNested(
    List<String> targetPlanets,
  ) {
    if (!_windowActive) {
      return [];
    }
    if (vimsottariDasha.isEmpty) {
      return [];
    }
    final levelTargets = _vimsottariLevelTargets();
    bool isMatchForLevel(Object? lordVal, int level) {
      if (lordVal == null) {
        return false;
      }
      final lv = pyLower(pyStrip(_s(lordVal)));
      if (level < 2) {
        return false;
      }
      final targets = levelTargets[level] ?? levelTargets[5]!;
      return targets.contains(lv);
    }

    Map<String, Object?>? rec(Object? node, int level) {
      final lord = _get(node, 'lord');
      final rawStart = _get(node, 'start', '');
      final rawEnd = _get(node, 'end', '');
      if (_t(rawStart) && _t(rawEnd) && !_isPeriodRelevant(rawStart, rawEnd)) {
        return null;
      }
      final clipped = _clipOrRaw(rawStart, rawEnd);
      if (clipped == null) {
        return null;
      }
      final (clippedStart, clippedEnd) = clipped;
      final isMatch = isMatchForLevel(lord, level);
      final childNodes = <Object?>[];
      for (final sub in _iter(_get(node, 'sub_periods', <Object?>[]))) {
        final child = rec(sub, level + 1);
        if (_t(child)) {
          childNodes.add(child);
        }
      }
      if (!isMatch && childNodes.isEmpty) {
        return null;
      }
      final out = <String, Object?>{
        'lord': lord,
        'start': _asDisplayDatetime(rawStart),
        'end': _asDisplayDatetime(rawEnd),
        'level': level,
      };
      if (isMatch) {
        out['match'] = 'target_lord';
        if (_t(clippedStart) && _t(clippedEnd)) {
          final dt = _safeDoubleTransits(clippedStart, clippedEnd);
          if (dt.isNotEmpty) {
            out['exact_transit_windows'] = dt;
          }
        }
      }
      if (childNodes.isNotEmpty) {
        out['sub_periods'] = childNodes;
      }
      return out;
    }

    final roots = <Map<String, Object?>>[];
    for (final d in vimsottariDasha) {
      final r = rec(d, 1);
      if (_t(r)) {
        roots.add(r!);
      }
    }
    return roots;
  }

  List<Map<String, Object?>> _findCharaPeriodsNested(
      List<Object?> targetSigns) {
    if (!_windowActive) {
      return [];
    }
    if (!_t(charaDasha)) {
      return [];
    }
    // `isinstance(s, int)` also admits a bool.
    final signNames = <String>{
      for (final s in targetSigns)
        if (s is int && 0 <= s && s < 12)
          zodiacSigns[s]
        else if (s is bool)
          zodiacSigns[s ? 1 : 0],
    };
    final strictNames = {
      for (final s in _coreJaiminiSignTargets()) zodiacSigns[s],
    };

    Map<String, Object?>? rec(Object? node, int level) {
      final signName = _get(node, 'sign', _get(node, 'Sign'));
      final rawStart = _get(node, 'start', _get(node, 'Start_Date', ''));
      final rawEnd = _get(node, 'end', _get(node, 'End_Date', ''));
      if (_t(rawStart) && _t(rawEnd) && !_isPeriodRelevant(rawStart, rawEnd)) {
        return null;
      }
      final clipped = _clipOrRaw(rawStart, rawEnd);
      if (clipped == null) {
        return null;
      }
      final (clippedStart, clippedEnd) = clipped;
      bool isMatch;
      if (level <= 2) {
        isMatch = _t(signName) && signNames.contains(signName);
      } else {
        isMatch = _t(signName) && strictNames.contains(signName);
      }
      final childNodes = <Object?>[];
      for (final sub in _iter(
        _get(node, 'sub_periods', _get(node, 'Sub_Dashas', <Object?>[])),
      )) {
        if (sub is Map) {
          final child = rec(sub, level + 1);
          if (_t(child)) {
            childNodes.add(child);
          }
        } else if (sub is List) {
          for (final s in sub) {
            if (s is Map) {
              final child = rec(s, level + 1);
              if (_t(child)) {
                childNodes.add(child);
              }
            }
          }
        }
      }
      if (!isMatch && childNodes.isEmpty) {
        return null;
      }
      final out = <String, Object?>{
        'sign': signName,
        'start': _asDisplayDatetime(rawStart),
        'end': _asDisplayDatetime(rawEnd),
        'level': level,
      };
      if (isMatch) {
        out['match'] = 'target_sign';
        if (_t(clippedStart) && _t(clippedEnd)) {
          final dt = _safeDoubleTransits(clippedStart, clippedEnd);
          if (dt.isNotEmpty) {
            out['exact_transit_windows'] = dt;
          }
        }
      }
      if (childNodes.isNotEmpty) {
        out['sub_periods'] = childNodes;
      }
      return out;
    }

    final roots = <Map<String, Object?>>[];
    for (final d in _iter(charaDasha)) {
      final r = rec(d, 1);
      if (_t(r)) {
        roots.add(r!);
      }
    }
    return roots;
  }

  List<Object?> _findGenericPeriodsNested(
    Object? dashaPayload,
    List<Object?>? targetStrs, [
    String? dashaKey = '',
  ]) {
    if (!_windowActive) {
      return [];
    }
    final targetNorm = <String>{
      for (final t in targetStrs ?? const <Object?>[])
        if (t != null) pyLower(pyStrip(_s(t))),
    };
    if (!_t(dashaPayload)) {
      return [];
    }
    final dk = pyStrip(dashaKey ?? '');
    const allowed = {
      'Kaala_Chakra_Dasha',
      'Yogini_Dasha',
      'Narayana_Dasha',
      'Jaimini_Sthira_Dasha',
      'Ashtakavarga_Dasha',
    };
    if (dk.isNotEmpty && !allowed.contains(dk)) {
      return [];
    }
    const yoginiToPlanet = {
      'mangala': 'moon',
      'pingala': 'sun',
      'dhanya': 'jupiter',
      'bhramari': 'mars',
      'bhadrika': 'mercury',
      'ulka': 'saturn',
      'siddha': 'venus',
      'sankata': 'rahu',
    };
    final strictSignNames = {
      for (final s in _coreJaiminiSignTargets()) pyLower(zodiacSigns[s]),
    };
    final levelTargets = _vimsottariLevelTargets();

    String getEntity(Object? node) {
      final ent = _get(
        node,
        'Lord',
        _get(node, 'lord', _get(node, 'Sign', _get(node, 'sign'))),
      );
      if (ent is bool || ent is int || ent is double) {
        return zodiacSigns[pyIntMod(pyIntAny(ent), 12)];
      }
      if (ent is String && _isDigitStr(pyStrip(ent))) {
        return zodiacSigns[pyIntMod(pyIntAny(pyStrip(ent)), 12)];
      }
      return ent != null ? _s(ent) : 'Unknown';
    }

    (Object?, Object?) getDates(Object? node) {
      final start = _get(
        node,
        'Start_Date',
        _get(
          node,
          'start',
          _get(
            node,
            'Start',
            _get(
              node,
              'from',
              _get(
                node,
                'From',
                _get(node, 'start_age', _get(node, 'Start_Age', '')),
              ),
            ),
          ),
        ),
      );
      final end = _get(
        node,
        'End_Date',
        _get(
          node,
          'end',
          _get(
            node,
            'End',
            _get(
              node,
              'to',
              _get(
                  node, 'To', _get(node, 'end_age', _get(node, 'End_Age', ''))),
            ),
          ),
        ),
      );
      return (start, end);
    }

    List<Object?> getSubs(Object? node) {
      final subs = _get(
        node,
        'Sub_Dashas',
        _get(
          node,
          'sub_periods',
          _get(
            node,
            'Sub_Periods',
            _get(
              node,
              'dashas',
              _get(
                node,
                'Dashas',
                _get(node, 'periods', _get(node, 'Periods', <Object?>[])),
              ),
            ),
          ),
        ),
      );
      if (subs is Map) {
        return subs.values.toList();
      }
      if (subs is List) {
        return subs.cast<Object?>();
      }
      return [];
    }

    Object? rec(Object? node, int level) {
      if (node is List) {
        final items = <Object?>[];
        for (final item in node) {
          final child = rec(item, level);
          if (_t(child)) {
            items.add(child);
          }
        }
        return items;
      }
      if (node is! Map) {
        return null;
      }
      final entity = getEntity(node);
      final (rawStart, rawEnd) = getDates(node);
      if (_t(rawStart) && _t(rawEnd) && !_isPeriodRelevant(rawStart, rawEnd)) {
        return null;
      }
      final clipped = _clipOrRaw(rawStart, rawEnd);
      if (clipped == null) {
        return null;
      }
      final (clippedStart, clippedEnd) = clipped;
      final rawEntity = pyLower(
        pyStrip(
          _s(
            _get(
              node,
              'Lord',
              _get(node, 'lord', _get(node, 'Sign', _get(node, 'sign', ''))),
            ),
          ),
        ),
      );
      final entLow = pyLower(pyStrip(entity));
      bool match;
      if (const {'Narayana_Dasha', 'Jaimini_Sthira_Dasha', 'Kaala_Chakra_Dasha'}
          .contains(dk)) {
        if (level <= 2) {
          match = targetNorm.contains(entLow) || targetNorm.contains(rawEntity);
        } else {
          match = strictSignNames.contains(entLow) ||
              strictSignNames.contains(rawEntity);
        }
      } else if (dk == 'Yogini_Dasha') {
        final mapped = yoginiToPlanet[entLow] ?? '';
        final lvl = level <= 2
            ? 2
            : level == 3
                ? 3
                : level == 4
                    ? 4
                    : 5;
        match = levelTargets[lvl]!.contains(mapped);
      } else {
        // Non-whitelisted generic mode is disabled in the relationship engine.
        match = false;
      }
      final childNodes = <Object?>[];
      for (final s in getSubs(node)) {
        final child = rec(s, level + 1);
        if (_t(child)) {
          if (child is List) {
            childNodes.addAll(child);
          } else {
            childNodes.add(child);
          }
        }
      }
      if (!match && childNodes.isEmpty) {
        return null;
      }
      if (entity == 'Unknown' &&
          _emptyOrNone(rawStart) &&
          _emptyOrNone(rawEnd) &&
          childNodes.isNotEmpty) {
        return childNodes;
      }
      final curr = <String, Object?>{'entity': entity, 'level': level};
      if (!_emptyOrNone(rawStart)) {
        curr['start'] = _asDisplayDatetime(rawStart);
      }
      if (!_emptyOrNone(rawEnd)) {
        curr['end'] = _asDisplayDatetime(rawEnd);
      }
      if (curr.containsKey('start') && curr.containsKey('end')) {
        curr['period_basis'] =
            _isAgeLikeValue(rawStart) && _isAgeLikeValue(rawEnd)
                ? 'age_years'
                : 'calendar_dates';
      }
      if (match) {
        curr['match'] = 'target_entity';
        if (_t(clippedStart) && _t(clippedEnd)) {
          final dt = _safeDoubleTransits(clippedStart, clippedEnd);
          if (dt.isNotEmpty) {
            curr['exact_transit_windows'] = dt;
          }
        }
      }
      if (childNodes.isNotEmpty) {
        curr['sub_periods'] = childNodes;
      }
      return curr;
    }

    final out = rec(dashaPayload, 1);
    if (!_t(out)) {
      return [];
    }
    return out is List ? out.cast<Object?>() : [out];
  }

  /// Compact status object instead of an empty list.
  Object? _finalizeDashaBlock(String name, Object? data) {
    if (!_t(data)) {
      return {'Status': 'No_Target_Matches_In_Filtered_Window', 'Dasha': name};
    }
    return data;
  }

  /// Removes the internal filter keys period_basis and match.
  Object? _sanitizeDashaOutput(Object? node) {
    if (node is List) {
      return [for (final x in node) _sanitizeDashaOutput(x)];
    }
    if (node is Map) {
      final cleaned = <Object?, Object?>{};
      for (final e in node.entries) {
        if (e.key == 'period_basis' || e.key == 'match') {
          continue;
        }
        cleaned[e.key] = _sanitizeDashaOutput(e.value);
      }
      return cleaned;
    }
    return node;
  }
}

/// Iterate a Python iterable payload (list, tuple, dict keys or string).
Iterable<Object?> _iter(Object? v) {
  if (v is Iterable) {
    return v.cast<Object?>();
  }
  if (v is Map) {
    return v.keys;
  }
  if (v is String) {
    return v.split('');
  }
  throw PyTypeError("'${pyTypeName(v)}' object is not iterable");
}

/// `str.isdigit()` on stripped text (Unicode digits included).
bool _isDigitStr(String s) =>
    s.isNotEmpty && RegExp(r'^\p{Nd}+$', unicode: true).hasMatch(s);
