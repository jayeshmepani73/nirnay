// Interval math, the temporal confluence filter and the complete analysis.
part of 'master_engine.dart';

typedef _Iv = (PyDateTime, PyDateTime);

extension _Synthesis on MasterMarriageEngine {
  PyDateTime? _parseDt(Object? val) {
    if (!_t(val)) {
      return null;
    }
    if (val is PyDateTime) {
      return val.isAware ? val : ensureUtc(val);
    }
    try {
      final dt = dateutilParse(pyStr(val));
      return dt.isAware ? dt : ensureUtc(dt);
    } on PyValueError {
      return null;
    } on PyTypeError {
      return null;
    } on PyOverflowError {
      return null;
    }
  }

  List<_Iv> _normalizeIntervals(List<_Iv> intervals) {
    final cleaned = <_Iv>[
      for (final (s, e) in intervals)
        if (e.compareTo(s) > 0) (s, e),
    ];
    if (cleaned.isEmpty) {
      return [];
    }
    final sorted = pySortedBy<_Iv, PyDateTime>(
      cleaned,
      (x) => x.$1,
      (a, b) => a.compareTo(b),
    );
    final merged = <_Iv>[sorted.first];
    for (final (s, e) in sorted.skip(1)) {
      final (ms, me) = merged.last;
      if (s.compareTo(me) <= 0) {
        merged[merged.length - 1] = (ms, _maxDt(me, e));
      } else {
        merged.add((s, e));
      }
    }
    return merged;
  }

  List<_Iv> _intervalIntersection(List<_Iv> a, List<_Iv> b) {
    final an = _normalizeIntervals(a);
    final bn = _normalizeIntervals(b);
    final out = <_Iv>[];
    var i = 0;
    var j = 0;
    while (i < an.length && j < bn.length) {
      final (s1, e1) = an[i];
      final (s2, e2) = bn[j];
      final s = _maxDt(s1, s2);
      final e = _minDt(e1, e2);
      if (e.compareTo(s) > 0) {
        out.add((s, e));
      }
      if (e1.compareTo(e2) < 0) {
        i += 1;
      } else {
        j += 1;
      }
    }
    return out;
  }

  List<_Iv> _intervalSubtract(List<_Iv> base, List<_Iv> cutters) {
    final res = _normalizeIntervals(base);
    final cut = _normalizeIntervals(cutters);
    if (res.isEmpty || cut.isEmpty) {
      return res;
    }
    final out = <_Iv>[];
    for (final (bs, be) in res) {
      var parts = <_Iv>[(bs, be)];
      for (final (cs, ce) in cut) {
        final next = <_Iv>[];
        for (final (ps, pe) in parts) {
          if (ce.compareTo(ps) <= 0 || cs.compareTo(pe) >= 0) {
            next.add((ps, pe));
          } else {
            if (cs.compareTo(ps) > 0) {
              next.add((ps, cs));
            }
            if (ce.compareTo(pe) < 0) {
              next.add((ce, pe));
            }
          }
        }
        parts = next;
        if (parts.isEmpty) {
          break;
        }
      }
      out.addAll(parts);
    }
    return _normalizeIntervals(out);
  }

  List<Map<String, Object?>> _intervalsToRanges(List<_Iv> intervals) => [
        for (final (s, e) in _normalizeIntervals(intervals))
          {'From': s.isoformat(), 'To': e.isoformat()},
      ];

  Object? _firstTruthy(Map<Object?, Object?> node, List<String> keys) {
    Object? v;
    for (final k in keys) {
      v = node[k];
      if (_t(v)) {
        return v;
      }
    }
    return v;
  }

  List<_Iv> _collectPeriodIntervals(Object? node, {bool matchedOnly = true}) {
    final out = <_Iv>[];
    if (node is List) {
      for (final item in node) {
        out.addAll(_collectPeriodIntervals(item, matchedOnly: matchedOnly));
      }
      return out;
    }
    if (node is! Map) {
      return out;
    }
    final m = node.cast<Object?, Object?>();
    final s = _parseDt(
      _firstTruthy(m, ['start', 'Start', 'Start_Date', 'from', 'From']),
    );
    final e = _parseDt(_firstTruthy(m, ['end', 'End', 'End_Date', 'to', 'To']));
    final isMatch = pyStr(_get(m, 'match', '')).startsWith('target_');
    if (s != null &&
        e != null &&
        e.compareTo(s) > 0 &&
        (!matchedOnly || isMatch)) {
      out.add((s, e));
    }
    final etw = m['exact_transit_windows'];
    if (etw is List) {
      for (final w in etw) {
        if (w is Map) {
          final wm = w.cast<Object?, Object?>();
          final ws =
              _parseDt(_firstTruthy(wm, ['Start', 'Start_Range', 'From']));
          final we = _parseDt(_firstTruthy(wm, ['End', 'End_Range', 'To']));
          if (ws != null && we != null && we.compareTo(ws) > 0) {
            out.add((ws, we));
          }
        }
      }
    }
    for (final k in const [
      'sub_periods',
      'Sub_Dashas',
      'dashas',
      'Dashas',
      'periods',
      'Periods',
    ]) {
      final sub = m[k];
      if (sub is List || sub is Map) {
        out.addAll(_collectPeriodIntervals(sub, matchedOnly: matchedOnly));
      }
    }
    return out;
  }

  List<_Iv> _collectIntervalsFromAny(
    Object? node, [
    int depth = 0,
    int maxDepth = 8,
  ]) {
    if (depth > maxDepth) {
      return [];
    }
    final out = <_Iv>[];
    if (node is List) {
      for (final item in node) {
        out.addAll(_collectIntervalsFromAny(item, depth + 1, maxDepth));
      }
      return out;
    }
    if (node is! Map) {
      return out;
    }
    Object? sVal;
    Object? eVal;
    for (final k in const [
      'Window_Start',
      'Start',
      'start',
      'Start_Date',
      'from',
      'From',
      'start_age',
      'Start_Age',
    ]) {
      if (node.containsKey(k) && !_emptyOrNone(node[k])) {
        sVal = node[k];
        break;
      }
    }
    for (final k in const [
      'Window_End',
      'End',
      'end',
      'End_Date',
      'to',
      'To',
      'end_age',
      'End_Age',
    ]) {
      if (node.containsKey(k) && !_emptyOrNone(node[k])) {
        eVal = node[k];
        break;
      }
    }
    if (sVal != null && eVal != null) {
      if (!(_isAgeLikeValue(sVal) && _isAgeLikeValue(eVal))) {
        final s = _parseDt(sVal);
        final e = _parseDt(eVal);
        if (s != null && e != null && e.compareTo(s) > 0) {
          out.add((s, e));
        }
      }
    }
    for (final v in node.values) {
      if (v is Map || v is List) {
        out.addAll(_collectIntervalsFromAny(v, depth + 1, maxDepth));
      }
    }
    return out;
  }

  /// OR / AND / NOT interval logic over dasha, transit and Tajika windows.
  Map<String, Object?> _buildTemporalConfluence(
    Map<String, Object?> dashaAnalysis,
    List<Map<String, Object?>> futureTransits,
    Map<String, Object?> tajika,
  ) {
    final dashaIv = <_Iv>[];
    for (final v in dashaAnalysis.values) {
      dashaIv.addAll(_collectPeriodIntervals(v));
    }
    final dashaUnion = _normalizeIntervals(dashaIv);

    final transitIv = <_Iv>[];
    for (final ev in futureTransits) {
      final status = _get(ev, 'Trigger_Status', <String, Object?>{});
      if (status is Map &&
          !_t(_get(status, 'Parashari_Transit_Qualified', true))) {
        continue;
      }
      final ws = _parseDt(ev['Window_Start']);
      final we = _parseDt(ev['Window_End']);
      if (ws != null && we != null && we.compareTo(ws) > 0) {
        transitIv.add((ws, we));
      }
    }
    final transitUnion = _normalizeIntervals(transitIv);

    final extraIv = <_Iv>[];
    for (final k in const [
      'jaimini_al_transit',
      'jaimini_karakamsha_transit',
      'jaimini_upapada_transit',
      'jaimini_amsha_transit',
      'dual_reference_transits',
      'nadi_timings',
      'nadi_600_micro_transits',
      'nadi_600_progression',
      'bhrigu_annual_progression',
      'transit_vedha_report',
    ]) {
      if (systemContext.containsKey(k)) {
        extraIv.addAll(_collectIntervalsFromAny(systemContext[k]));
      }
    }
    final extraUnion = _normalizeIntervals(extraIv);
    final transitAll = _normalizeIntervals([...transitUnion, ...extraUnion]);

    final tw = _or(
      _get(
        _or(tajika['Vivaha_Saham_Transit_Windows'], <String, Object?>{}),
        'Planet_Windows',
      ),
      <String, Object?>{},
    );
    final jupVen = <_Iv>[];
    var satDelay = <_Iv>[];
    for (final p in const ['Jupiter', 'Venus']) {
      for (final w in _iter(_get(tw, p, <Object?>[]))) {
        final ws = _parseDt(_get(w, 'From'));
        final we = _parseDt(_get(w, 'To'));
        if (ws != null && we != null && we.compareTo(ws) > 0) {
          jupVen.add((ws, we));
        }
      }
    }
    for (final w in _iter(_get(tw, 'Saturn', <Object?>[]))) {
      final ws = _parseDt(_get(w, 'From'));
      final we = _parseDt(_get(w, 'To'));
      if (ws != null && we != null && we.compareTo(ws) > 0) {
        satDelay.add((ws, we));
      }
    }
    final tajikaPrimary = _normalizeIntervals(jupVen);
    satDelay = _normalizeIntervals(satDelay);

    final anySignal =
        _normalizeIntervals([...dashaUnion, ...transitAll, ...tajikaPrimary]);
    final dashaAndTransit = _intervalIntersection(dashaUnion, transitAll);
    final withTajika = tajikaPrimary.isNotEmpty
        ? _intervalIntersection(dashaAndTransit, tajikaPrimary)
        : dashaAndTransit;
    final finalRanges = satDelay.isNotEmpty
        ? _intervalSubtract(withTajika, satDelay)
        : withTajika;

    return {
      'Logic': {
        'OR_Any_Signal':
            'Union(Dasha, Parashari_Transit, Other_Relationship_Transits, Tajika_JupiterVenus)',
        'AND_Dasha_Transit':
            'Intersection(Dasha, Parashari_Transit + Other_Relationship_Transits)',
        'AND_Add_Tajika': 'Intersection(previous, Tajika_JupiterVenus)',
        'NOT_Delay': 'Subtract(Tajika_Saturn_Delay)',
      },
      'Inputs_Count': {
        'Dasha_Intervals': dashaUnion.length,
        'Parashari_Transit_Intervals': transitUnion.length,
        'Other_Transit_Intervals': extraUnion.length,
        'Tajika_Primary_Intervals': tajikaPrimary.length,
        'Tajika_Saturn_Delay_Intervals': satDelay.length,
      },
      'Ranges': {
        'OR_Any_Signal': _intervalsToRanges(anySignal),
        'AND_Dasha_Transit': _intervalsToRanges(dashaAndTransit),
        'AND_With_Tajika': _intervalsToRanges(withTajika),
        'FINAL_Filtered': _intervalsToRanges(finalRanges),
      },
    };
  }
}

/// Public entry points of the relationship engine.
extension MasterMarriageAnalysis on MasterMarriageEngine {
  /// All sections combined into the master result.
  Map<String, Object?> generateCompleteAnalysis() {
    final parashari = analyzeParashari();
    final jaimini = analyzeJaimini();
    final nadi = analyzeNadi();
    final tajika = analyzeTajika();
    final kp = analyzeKp();
    final affairIndex = analyzeAffairIndex();
    final coreClassics = analyzeCoreClassics();
    final additionalClassics = analyzeAdditionalClassics();
    final specificNadis = analyzeSpecificNadis();
    final sageTexts = analyzeSageTexts();
    final bioMed = analyzeBiologicalMedical();
    final vastu = analyzeSpatialArchitectural();
    final dharma = analyzeDharmaSmriti();
    final samudrika = analyzeSamudrikaNimitta();
    final esoteric = analyzeEsotericRemedial();
    final synthesis = analyzePracticalSynthesis();
    final scholarly = analyzeScholarlyNotes();
    final futureTransits = analyzeFutureTransits();
    final horary = analyzeHoraryPrasna();

    final marriageTargets = <String>[
      'Venus',
      seventhLord,
      secondLord,
      eleventhLord,
      ...getPlanetInHouse(7, ascSign, planets),
    ];
    if (d9SeventhLord.isNotEmpty) {
      marriageTargets.add(d9SeventhLord);
    }
    if (planets.containsKey('Moon')) {
      final m7Lord = signLords[(getSign(planets['Moon']!) + 6) % 12];
      if (m7Lord != null && m7Lord.isNotEmpty) {
        marriageTargets.add(m7Lord);
      }
    }
    final vimsottari = _findVimsottariPeriodsNested(_uniq(marriageTargets));
    final spouseTraits = _getSpouseNakshatraTraits(seventhLord);

    final dkPlanet = _get(charaKarakas, 'DK');
    final dkProfile =
        _t(dkPlanet) ? _decodeDarakaraka(dkPlanet) : <String, Object?>{};
    final spouseProf = _analyzeSpouseProfession();
    final meetingCirc = _analyzeMeetingCircumstances();

    final charaTargets = <Object?>[];
    final dk = _get(charaKarakas, 'DK');
    if (_t(dk) && planets.containsKey(dk)) {
      charaTargets.add(getSign(planets[dk]!));
    }
    final ul0 = _get(arudhaLagnas, '12');
    final ulSignStr = _t(ul0) ? ul0 : _get(arudhaLagnas, 'UL');
    if (ulSignStr != null) {
      // isinstance(x, int) also admits a bool.
      if (ulSignStr is int || ulSignStr is bool) {
        charaTargets.add(ulSignStr);
      } else {
        charaTargets.add(getSign(_parseDegreeString(ulSignStr)));
      }
    }
    final charaDashaOut = _findCharaPeriodsNested(_uniqObj(charaTargets));
    final signNames = [
      for (final s in charaTargets)
        if ((s is int || s is bool) && 0 <= _pyIntOf(s) && _pyIntOf(s) < 12)
          zodiacSigns[_pyIntOf(s)],
    ];
    final spouseSignTargets = [
      for (final p in marriageTargets)
        if (planets.containsKey(p)) zodiacSigns[getSign(planets[p]!)],
    ];
    final allTargets =
        _uniqObj([...marriageTargets, ...signNames, ...spouseSignTargets]);

    Object? generic(String key) => _findGenericPeriodsNested(
          _get(additionalDashas, key, <String, Object?>{}),
          allTargets,
          key,
        );
    final kcd = generic('Kaala_Chakra_Dasha');
    final yogini = generic('Yogini_Dasha');
    final narayana = generic('Narayana_Dasha');
    final sthira = generic('Jaimini_Sthira_Dasha');
    final avDasha = generic('Ashtakavarga_Dasha');

    final dashaTimeline = <String, Object?>{
      'Selection_Rules': {
        'Age_Window':
            '18-35 only; if current age >35 timing windows are skipped.',
        'Vimsottari_AD':
            '7L, Venus, 2L, 11L, D9-7L, Moon-7L (broad trigger layer).',
        'Vimsottari_PD': 'Tightened to 7L/Venus/D9-7L (+ chain resonance).',
        'Vimsottari_Sookshma':
            'Tightened further to 7L/Venus/D9-7L (+ chain resonance).',
        'Vimsottari_Prana':
            'Final trigger layer: 7L/Venus (+ chain resonance).',
        'Jaimini_Chara': 'From AD onward prioritize UL/DK/7th-sign streams.',
        'Narayana_Sthira_KCD':
            'Sign-dasha streams tighten to core Jaimini marriage signs at deeper levels.',
        'Yogini':
            'Yogini lords mapped to planetary significators and filtered level-wise.',
        'Whitelist_Only':
            'Only relationship-relevant dasha/transit systems are included by design.',
      },
      'Vimsottari_Double_Transit_Activation': _finalizeDashaBlock(
        'Vimsottari_Double_Transit_Activation',
        vimsottari,
      ),
      'Jaimini_Chara_Dasha':
          _finalizeDashaBlock('Jaimini_Chara_Dasha', charaDashaOut),
      'Jaimini_Sthira_Dasha':
          _finalizeDashaBlock('Jaimini_Sthira_Dasha', sthira),
      'Narayana_Dasha': _finalizeDashaBlock('Narayana_Dasha', narayana),
      'Kaala_Chakra_Dasha': _finalizeDashaBlock('Kaala_Chakra_Dasha', kcd),
      'Yogini_Dasha': _finalizeDashaBlock('Yogini_Dasha', yogini),
      'Ashtakavarga_Dasha': _finalizeDashaBlock('Ashtakavarga_Dasha', avDasha),
    };

    final temporal =
        _buildTemporalConfluence(dashaTimeline, futureTransits, tajika);
    final dashaExport = _sanitizeDashaOutput(dashaTimeline);

    final pw = predictionWindow;
    final pwStart = _get(pw, 'start_dt');
    final pwEnd = _get(pw, 'end_dt');
    return {
      'Metadata': {
        'Analysis': 'Comprehensive Master Marriage Synthesis',
        'Timestamp': runNowUtc().isoformat(),
        'Note':
            'Ultimate Engine 100% compliant with Master.md. Level 5 Dashas enabled.',
        'Prediction_Window': {
          'Active': _get(pw, 'active', false),
          'Age_Start': _get(pw, 'age_start'),
          'Age_End': _get(pw, 'age_end'),
          'Start': _t(pwStart) ? (pwStart! as PyDateTime).isoformat() : null,
          'End': _t(pwEnd) ? (pwEnd! as PyDateTime).isoformat() : null,
          'Reason': _get(pw, 'reason'),
        },
      },
      'Primary_Systems': {
        'Parashari_BPHS': parashari,
        'Jaimini_Upadesa_Sutras': jaimini,
        'Nadi_System': nadi,
        'Tajika_Annual_Chart': tajika,
        'Krishnamurti_Paddhati': kp,
        'Affair_Index': affairIndex,
        'Spouse_Deep_Profile': {
          'Darakaraka_Analysis': dkProfile,
          'Profession_indicators': spouseProf,
          'Meeting_Circumstances': meetingCirc,
        },
      },
      'Dasha_Timeline_Analysis': dashaExport,
      'Classical_Library': {
        'Core_Classics': coreClassics,
        'Additional_Classics': additionalClassics,
        'Specific_Nadis': specificNadis,
        'Sage_Attributed_Texts': sageTexts,
      },
      'Biological_Spatial_Ethical': {
        'Ayurveda_Gemology': bioMed,
        'Vastu_Sastra': vastu,
        'Dharma_Smriti': dharma,
        'Samudrika_Nimitta': samudrika,
        'Esoteric_Tantra_Remedies': esoteric,
      },
      'Spouse_Portrait': spouseTraits,
      'Future_Transit_Summary': futureTransits,
      'Temporal_Confluence_Filter': temporal,
      'Practical_Synthesis': synthesis,
      'Scholarly_Audit_Logs': scholarly,
      'Horary_Prasna_Systems': horary,
    };
  }
}

int _pyIntOf(Object? v) => v is bool ? (v ? 1 : 0) : v! as int;
