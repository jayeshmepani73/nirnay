import 'package:nirnay_flutter/src/core/zodiac_division.dart';

class CivilCalendarService {
  /// Civil Gregorian approximation only (month ≥ April).
  ///
  /// **Do not use for day/month Hindu_Calendar labels.** Prefer:
  /// - [resolveEraYearsFromAmantaContext] when Amānta start is known
  /// - [eraYearsFromHinduCalendar] when a day/month payload is available
  /// - [yearLabelForType] for UI year strings
  static Map<String, dynamic> getSamvat(int year, int month) {
    final vikramSamvat = (month < 4) ? (year + 56) : (year + 57);
    final sakaSamvat = (month < 4) ? (year - 79) : (year - 78);
    return {'Vikram_Samvat': vikramSamvat, 'Saka_Samvat': sakaSamvat};
  }

  /// Chaitradi Vikram from current Amānta month start (local).
  ///
  /// Māgha–Phālguna (index ≥ 9) starting in Jan–Mar → year+56; else year+57.
  /// Matches panchang-core 11.0.0 / calendar-period windows.
  static int resolveChaitradiVikramSamvat(
    DateTime amantaMonthStartLocal,
    int amantaIndex,
  ) {
    if (amantaIndex >= 9 && amantaMonthStartLocal.month <= 3) {
      return amantaMonthStartLocal.year + 56;
    }
    return amantaMonthStartLocal.year + 57;
  }

  /// Full era-year block for day/month Hindu_Calendar (period-window parity).
  static Map<String, int> resolveEraYearsFromAmantaContext(
    DateTime amantaMonthStartLocal,
    int amantaIndex,
  ) {
    final vikram =
        resolveChaitradiVikramSamvat(amantaMonthStartLocal, amantaIndex);
    return {
      'Vikram_Samvat': vikram,
      'Saka_Samvat': vikram - 135,
      'Kali_Samvat': getKaliSamvat(vikram),
      'Gujarati_Samvat': getGujaratiSamvat(vikram, amantaIndex),
    };
  }

  /// Read Amānta-resolved era years from a Hindu_Calendar / hindu_calendar map.
  ///
  /// Returns null if Vikram is missing so callers can avoid the civil April fallback
  /// when real engine values exist.
  static Map<String, int>? eraYearsFromHinduCalendar(
    Map<String, dynamic>? hinduCalendar,
  ) {
    if (hinduCalendar == null) return null;
    final vikram = _asInt(hinduCalendar['Vikram_Samvat']);
    if (vikram == null) return null;
    final saka = _asInt(hinduCalendar['Saka_Samvat']) ?? (vikram - 135);
    final kali = _asInt(hinduCalendar['Kali_Samvat']) ?? getKaliSamvat(vikram);
    final gujarati = _asInt(hinduCalendar['Gujarati_Samvat']) ??
        getGujaratiSamvat(
          vikram,
          _asInt(hinduCalendar['Amanta_Index']) ?? 0,
        );
    return {
      'Vikram_Samvat': vikram,
      'Saka_Samvat': saka,
      'Kali_Samvat': kali,
      'Gujarati_Samvat': gujarati,
    };
  }

  /// Prefer Hindu_Calendar era years; only if absent, civil April [getSamvat].
  static Map<String, int> eraYearsPreferringHinduCalendar(
    Map<String, dynamic>? hinduCalendar, {
    int? civilYear,
    int? civilMonth,
    int amantaIndexFallback = 0,
  }) {
    final fromHindu = eraYearsFromHinduCalendar(hinduCalendar);
    if (fromHindu != null) return fromHindu;

    final year = civilYear ?? DateTime.now().year;
    final month = civilMonth ?? DateTime.now().month;
    final civil = getSamvat(year, month);
    final vikram = civil['Vikram_Samvat'] as int;
    final amantaIndex =
        _asInt(hinduCalendar?['Amanta_Index']) ?? amantaIndexFallback;
    return {
      'Vikram_Samvat': vikram,
      'Saka_Samvat': civil['Saka_Samvat'] as int,
      'Kali_Samvat': getKaliSamvat(vikram),
      'Gujarati_Samvat': getGujaratiSamvat(vikram, amantaIndex),
    };
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  /// UI year label from resolved era years (no April recompute).
  static String yearLabelForType(
    String yearType, // vikram | gujarati | saka | kali
    Map<String, int> eraYears,
  ) {
    final vikram = eraYears['Vikram_Samvat']!;
    final saka = eraYears['Saka_Samvat']!;
    final kali = eraYears['Kali_Samvat']!;
    final gujarati = eraYears['Gujarati_Samvat']!;
    switch (yearType) {
      case 'gujarati':
        return 'Gujarati Samvat $gujarati';
      case 'saka':
        return 'Saka Samvat $saka';
      case 'kali':
        return 'Kali Samvat $kali';
      case 'vikram':
      default:
        return 'Vikram Samvat $vikram';
    }
  }

  static int getKaliSamvat(int vikramSamvat) => vikramSamvat + 3044;

  static int getGujaratiSamvat(int vikramSamvat, int amantaMonthIndex) =>
      // Kartika (7) is New Year
      amantaMonthIndex >= 7 ? vikramSamvat : vikramSamvat - 1;

  // Bārhaspatya model keys (panchang-core 11.0.0 parity).
  static const String modelClassicalSs = 'classical_ss';
  static const String modelGrahalaghava = 'grahalaghava';
  static const String modelMakaranda = 'makaranda';
  static const String modelModernEphemeris = 'modern_ephemeris';
  static const String defaultBrihaspatiModel = modelClassicalSs;
  static const String statusCanonical = 'canonical';
  static const String statusExperimental = 'experimental';
  static const String statusAstronomicalComparator = 'astronomical_comparator';
  static const String familyTraditionalBarhaspatya = 'traditional_barhaspatya';
  static const String familyTraditionalMeanJupiter = 'traditional_mean_jupiter';
  static const String familyModernEphemeris = 'modern_ephemeris';

  /// English names from panchang-core Localization `Samvatsara.en`.
  static const List<String> samvatsaraNames = [
    'Prabhava',
    'Vibhava',
    'Shukla',
    'Pramoda',
    'Prajapati',
    'Angirasa',
    'Srimukha',
    'Bhava',
    'Yuva',
    'Dhata',
    'Ishvara',
    'Bahudhanya',
    'Pramathi',
    'Vikrama',
    'Vrisha',
    'Chitrabhanu',
    'Svabhanu',
    'Tarana',
    'Parthiva',
    'Vyaya',
    'Sarvajit',
    'Sarvadhari',
    'Virodi',
    'Vikriti',
    'Khara',
    'Nandana',
    'Vijaya',
    'Jaya',
    'Manmatha',
    'Durmukhi',
    'Hevilambi',
    'Vilambi',
    'Vikari',
    'Sharvari',
    'Plava',
    'Shubhakritu',
    'Shobhakritu',
    'Krodhi',
    'Vishvavasu',
    'Parabhava',
    'Plavanga',
    'Kilaka',
    'Saumya',
    'Sadharana',
    'Virodhikritu',
    'Paritapi',
    'Pramadi',
    'Ananda',
    'Rakshasa',
    'Nala',
    'Pingala',
    'Kalayukti',
    'Siddharthi',
    'Raudri',
    'Durmati',
    'Dundubhi',
    'Rudhirodgari',
    'Raktakshi',
    'Krodhana',
    'Akshaya',
  ];

  /// Southern continuous 60-name cycle (Shaka / Ugadi-linked).
  /// Bare name kept for festival rules; use [getSamvatsaraSouth] for clarity.
  static String getSamvatsara(int vikramSamvat) =>
      getSamvatsaraSouth(vikramSamvat);

  static String getSamvatsaraSouth(int vikramSamvat) {
    // Equivalent to (Saka + 11) % 60 because Vikram − Saka = 135.
    final index = ((vikramSamvat - 135 + 11) % 60 + 60) % 60;
    return samvatsaraNames[index];
  }

  /// Northern Chaitradi Vikram era-linked name (VS 2083 → Siddharthi).
  static String getSamvatsaraNorth(int vikramSamvat) {
    final index = ((vikramSamvat + 9) % 60 + 60) % 60;
    return samvatsaraNames[index];
  }

  /// Gujarati Kartika New Year year-name (Gujarati 2082 → Pingala).
  static String getSamvatsaraGujarati(int gujaratiSamvat) {
    final index = ((gujaratiSamvat + 8) % 60 + 60) % 60;
    return samvatsaraNames[index];
  }

  /// Mean-Bṛhaspati name for a civil date.
  ///
  /// `classical_ss` follows Sewell–Dīkṣit / Sūrya-Siddhānta Article 59.
  /// `grahalaghava`, `makaranda`, and `modern_ephemeris` keep that 60-name
  /// sequence and move each transition to the nearest prograde Jupiter
  /// rāśi ingress of the selected model. `modern_ephemeris` needs
  /// [jupiterSiderealLongitude] (sidereal Jupiter barycenter).
  static String getSamvatsaraBrihaspati(
    DateTime date, {
    String? model,
    double Function(double jd)? jupiterSiderealLongitude,
  }) {
    final resolved = (model ?? defaultBrihaspatiModel).toLowerCase();
    final jd = _localDateTimeToJd(date);
    if (resolved == modelClassicalSs || resolved.isEmpty) {
      return samvatsaraNames[_classicalBrihaspatiIndex(jd)];
    }
    return samvatsaraNames[_projectedBrihaspatiIndex(
      jd,
      resolved,
      jupiterSiderealLongitude,
    )];
  }

  /// Start JD of the Bṛhaspati window that contains [jd].
  static double brihaspatiWindowStartJd(
    double jd, {
    String model = modelClassicalSs,
    double Function(double jd)? jupiterSiderealLongitude,
  }) {
    final resolved = model.toLowerCase();
    final boundaries = resolved == modelClassicalSs
        ? _boundariesAround(jd, classicalBoundaries)
        : _boundariesAround(
            jd,
            (from, to) => _projectedBoundaries(
              from,
              to,
              resolved,
              jupiterSiderealLongitude,
            ),
          );
    final start = _boundingStartJd(jd, boundaries);
    if (start == null) {
      throw StateError(
        'Unable to determine a Barhaspatya window around JD $jd',
      );
    }
    return start;
  }

  static const double _kaliEpochJd = 588465.5;
  static const double _suryaSiddhantaSolarYearDays = 1577917828.0 / 4320000.0;
  static const double _ruleJovianDays = 361;
  static const int _bijaStartExpiredKaliYear = 4601;
  static const double _jdEpsilon = 1.0e-10;

  static double _localDateTimeToJd(DateTime date) =>
      2440587.5 + date.toUtc().millisecondsSinceEpoch / 86400000.0;

  static int _floorDiv(int a, int b) {
    var q = a ~/ b;
    final r = a % b;
    if (r != 0 && a < 0) q--;
    return q;
  }

  static int _floorMod(int a, int b) {
    final r = a % b;
    return r < 0 ? r + b : r;
  }

  static int _expiredKaliYearAtJd(double jd) =>
      ((jd - _kaliEpochJd) / _suryaSiddhantaSolarYearDays).floor();

  static Map<String, num> _stateAtMeanMesha(int k) {
    final useBija = k >= _bijaStartExpiredKaliYear;
    final numerator = useBija ? 117 : 211;
    final denominator = useBija ? 10000 : 18000;
    final a = numerator * k;
    final q = _floorDiv(a, denominator);
    final r = _floorMod(a, denominator);
    final classicalRemainder = _floorMod(q + k + 27, 60);
    final index = classicalRemainder == 0 ? 59 : classicalRemainder - 1;
    final meshaJd = _kaliEpochJd + (k * _suryaSiddhantaSolarYearDays);
    final daysUntilEnd = ((denominator - r) * _ruleJovianDays) / denominator;
    final jovianPeriodDays =
        _suryaSiddhantaSolarYearDays * denominator / (denominator + numerator);
    return {
      'index': index,
      'mesha_jd': meshaJd,
      'first_boundary_jd': meshaJd + daysUntilEnd,
      'jovian_period_days': jovianPeriodDays,
    };
  }

  static int forwardIndexDistance(int from, int to) =>
      ((to - from) % 60 + 60) % 60;

  static int _classicalBrihaspatiIndex(double jd) {
    final approximateK = _expiredKaliYearAtJd(jd);
    final boundaries = classicalBoundaries(approximateK - 3, approximateK + 3);
    var startIndex = boundingNewIndex(jd, boundaries);
    if (startIndex == null) {
      startIndex ??= boundingNewIndex(
        jd,
        classicalBoundaries(approximateK - 10, approximateK + 10),
      );
      if (startIndex == null) {
        throw StateError(
          'Unable to determine a classical Barhaspatya window around JD $jd',
        );
      }
    }
    return startIndex;
  }

  static List<Map<String, double>> classicalBoundaries(int fromK, int toK) {
    final boundaries = <Map<String, double>>[];
    for (var k = fromK; k <= toK; k++) {
      final state = _stateAtMeanMesha(k);
      final nextState = _stateAtMeanMesha(k + 1);
      final advance = forwardIndexDistance(
        state['index']! as int,
        nextState['index']! as int,
      );
      final firstBoundaryJd = state['first_boundary_jd']! as double;
      final periodDays = state['jovian_period_days']! as double;
      final meshaJd = nextState['mesha_jd']! as double;
      for (var step = 0; step < advance; step++) {
        final boundaryJd = firstBoundaryJd + (step * periodDays);
        if (boundaryJd >= meshaJd + _jdEpsilon) break;
        final newIndex = ((state['index']! as int) + step + 1) % 60;
        boundaries.add({'jd': boundaryJd, 'new_index': newIndex.toDouble()});
      }
    }
    boundaries.sort((a, b) => a['jd']!.compareTo(b['jd']!));
    return boundaries;
  }

  static int? boundingNewIndex(
    double jd,
    List<Map<String, double>> boundaries,
  ) {
    double? startIndex;
    var foundEnd = false;
    for (final boundary in boundaries) {
      if (boundary['jd']! <= jd + _jdEpsilon) {
        startIndex = boundary['new_index'];
        continue;
      }
      foundEnd = true;
      break;
    }
    if (startIndex == null || !foundEnd) return null;
    return startIndex.round();
  }

  static const double _ujjainLongitudeDegrees = 75.0 + (46.0 / 60.0);
  static const double _ujjainMeanTimeOffsetDays =
      _ujjainLongitudeDegrees / 360.0;
  static const double _makarandaKaliEpochJd =
      _kaliEpochJd - _ujjainMeanTimeOffsetDays;
  static const double _grahalaghavaEpochJd =
      2276315.5 + 0.25 - _ujjainMeanTimeOffsetDays;
  static const double _grahalaghavaCakraDays = 4016;
  static const double _grahalaghavaDhruvaDegrees = 26.0 + (18.0 / 60.0);
  static const double _grahalaghavaKsepakaDegrees =
      (7.0 * 30.0) + 2.0 + (16.0 / 60.0);
  static const double _grahalaghavaAharganaDegreesPerDay =
      (1.0 / 12.0) - (1.0 / (70.0 * 60.0));
  static const double _grahalaghavaIntradayDegreesPerDay = 5.0 / 60.0;
  static const double _mahAyugaCivilDays = 1577917828;
  static const int _makarandaJupiterRevolutions = 364212;
  static const double _projectionPrimaryHalfDays = 240;
  static const double _projectionFallbackHalfDays = 420;
  static const double _projectionScanStepDays = 1;
  static const double _projectionRootToleranceDays = 1.0 / 86400.0;

  static final Map<String, Map<String, double>> _ingressCache = {};

  static List<Map<String, double>> _boundariesAround(
    double jd,
    List<Map<String, double>> Function(int fromK, int toK) collect,
  ) {
    final approximateK = _expiredKaliYearAtJd(jd);
    var boundaries = collect(approximateK - 3, approximateK + 3);
    if (_boundingStartJd(jd, boundaries) == null) {
      boundaries = collect(approximateK - 10, approximateK + 10);
    }
    return boundaries;
  }

  static double? _boundingStartJd(
    double jd,
    List<Map<String, double>> boundaries,
  ) {
    double? start;
    var foundEnd = false;
    for (final boundary in boundaries) {
      if (boundary['jd']! <= jd + _jdEpsilon) {
        start = boundary['jd'];
        continue;
      }
      foundEnd = true;
      break;
    }
    if (start == null || !foundEnd) return null;
    return start;
  }

  static int _projectedBrihaspatiIndex(
    double jd,
    String model,
    double Function(double jd)? jupiterSiderealLongitude,
  ) {
    final boundaries = _boundariesAround(
      jd,
      (from, to) =>
          _projectedBoundaries(from, to, model, jupiterSiderealLongitude),
    );
    final index = boundingNewIndex(jd, boundaries);
    if (index == null) {
      throw StateError(
        "Unable to determine a '$model' Barhaspatya window around JD $jd",
      );
    }
    return index;
  }

  static List<Map<String, double>> _projectedBoundaries(
    int fromK,
    int toK,
    String model,
    double Function(double jd)? jupiterSiderealLongitude,
  ) {
    final projected = <String, Map<String, double>>{};
    for (final classical in classicalBoundaries(fromK, toK)) {
      final ingress = _nearestJupiterIngress(
        classical['jd']!,
        model,
        jupiterSiderealLongitude,
      );
      final key = ingress['jd']!.toStringAsFixed(7);
      final mapped = {
        'jd': ingress['jd']!,
        'new_index': classical['new_index']!,
      };
      final existing = projected[key];
      if (existing != null &&
          existing['new_index']!.round() != mapped['new_index']!.round()) {
        throw StateError(
          "Two Samvatsara transitions mapped to the same '$model' ingress near JD $key.",
        );
      }
      projected[key] = mapped;
    }
    final values = projected.values.toList()
      ..sort((a, b) => a['jd']!.compareTo(b['jd']!));
    return values;
  }

  static Map<String, double> _nearestJupiterIngress(
    double referenceJd,
    String model,
    double Function(double jd)? jupiterSiderealLongitude,
  ) {
    final cacheKey =
        '$model|${referenceJd.toStringAsFixed(9)}|${jupiterSiderealLongitude == null}';
    final cached = _ingressCache[cacheKey];
    if (cached != null) return cached;
    var candidates = _scanJupiterIngresses(
      referenceJd - _projectionPrimaryHalfDays,
      referenceJd + _projectionPrimaryHalfDays,
      model,
      jupiterSiderealLongitude,
    );
    if (candidates.isEmpty) {
      candidates = _scanJupiterIngresses(
        referenceJd - _projectionFallbackHalfDays,
        referenceJd + _projectionFallbackHalfDays,
        model,
        jupiterSiderealLongitude,
      );
    }
    if (candidates.isEmpty) {
      throw StateError(
        "No prograde Jupiter rasi ingress for '$model' around JD $referenceJd.",
      );
    }
    candidates.sort((a, b) => (a['jd']! - referenceJd)
        .abs()
        .compareTo((b['jd']! - referenceJd).abs()));
    _ingressCache[cacheKey] = candidates.first;
    return candidates.first;
  }

  static List<Map<String, double>> _scanJupiterIngresses(
    double fromJd,
    double toJd,
    String model,
    double Function(double jd)? jupiterSiderealLongitude,
  ) {
    if (toJd <= fromJd) return const [];
    final candidates = <String, Map<String, double>>{};
    var leftJd = fromJd;
    var leftLon = _jupiterLongitude(leftJd, model, jupiterSiderealLongitude);
    var leftSign = _rashiIndex(leftLon);
    var rightJd = _minDouble(leftJd + _projectionScanStepDays, toJd);
    while (rightJd <= toJd + _jdEpsilon) {
      if (rightJd <= leftJd + _jdEpsilon) break;
      final rightLon =
          _jupiterLongitude(rightJd, model, jupiterSiderealLongitude);
      final rightSign = _rashiIndex(rightLon);
      final motion = _signedAngularDelta(rightLon, leftLon);
      final forwardSignDistance = ((rightSign - leftSign) % 12 + 12) % 12;
      if (motion > 0.0 && forwardSignDistance == 1) {
        final targetLongitude = rightSign * 30.0;
        final rootJd = _refineLongitudeCrossing(
          leftJd,
          rightJd,
          targetLongitude,
          model,
          jupiterSiderealLongitude,
        );
        final beforeLon = _jupiterLongitude(
          rootJd - (2.0 / 86400.0),
          model,
          jupiterSiderealLongitude,
        );
        final afterLon = _jupiterLongitude(
          rootJd + (2.0 / 86400.0),
          model,
          jupiterSiderealLongitude,
        );
        if (_signedAngularDelta(afterLon, beforeLon) > 0.0) {
          candidates[rootJd.toStringAsFixed(7)] = {
            'jd': rootJd,
            'rashi_index': rightSign.toDouble(),
          };
        }
      }
      leftJd = rightJd;
      leftLon = rightLon;
      leftSign = rightSign;
      if (rightJd >= toJd - _jdEpsilon) break;
      rightJd = _minDouble(rightJd + _projectionScanStepDays, toJd);
    }
    return candidates.values.toList();
  }

  static double _refineLongitudeCrossing(
    double leftJd,
    double rightJd,
    double targetLongitude,
    String model,
    double Function(double jd)? jupiterSiderealLongitude,
  ) {
    var leftValue = _signedLongitudeFromTarget(
      _jupiterLongitude(leftJd, model, jupiterSiderealLongitude),
      targetLongitude,
    );
    var rightValue = _signedLongitudeFromTarget(
      _jupiterLongitude(rightJd, model, jupiterSiderealLongitude),
      targetLongitude,
    );
    if (leftValue > 0.0 || rightValue < 0.0) {
      throw StateError(
        "Jupiter ingress root is not bracketed for '$model'.",
      );
    }
    while ((rightJd - leftJd) > _projectionRootToleranceDays) {
      final midJd = (leftJd + rightJd) / 2.0;
      final midValue = _signedLongitudeFromTarget(
        _jupiterLongitude(midJd, model, jupiterSiderealLongitude),
        targetLongitude,
      );
      if (midValue >= 0.0) {
        rightJd = midJd;
        rightValue = midValue;
      } else {
        leftJd = midJd;
        leftValue = midValue;
      }
    }
    return (leftJd + rightJd) / 2.0;
  }

  static double _jupiterLongitude(
    double jd,
    String model,
    double Function(double jd)? jupiterSiderealLongitude,
  ) {
    switch (model) {
      case modelGrahalaghava:
        return _grahalaghavaMeanJupiterLongitude(jd);
      case modelMakaranda:
        return _makarandaMeanJupiterLongitude(jd);
      case modelModernEphemeris:
        final longitude = jupiterSiderealLongitude?.call(jd);
        if (longitude == null || !longitude.isFinite) {
          throw StateError(
            'modern_ephemeris Brihaspati needs a sidereal Jupiter longitude.',
          );
        }
        return _normalizeDegrees(longitude);
      default:
        throw ArgumentError("'$model' is not a Jupiter-ingress model.");
    }
  }

  static double _grahalaghavaMeanJupiterLongitude(double jd) {
    final elapsed = jd - _grahalaghavaEpochJd;
    var cakra = (elapsed / _grahalaghavaCakraDays).floor();
    var within = elapsed - (cakra * _grahalaghavaCakraDays);
    if (within < 0.0) {
      cakra--;
      within += _grahalaghavaCakraDays;
    } else if (within >= _grahalaghavaCakraDays) {
      cakra++;
      within -= _grahalaghavaCakraDays;
    }
    final completedDays = within.floor();
    final fractionalDay = within - completedDays;
    final longitude = _grahalaghavaKsepakaDegrees -
        (cakra * _grahalaghavaDhruvaDegrees) +
        (completedDays * _grahalaghavaAharganaDegreesPerDay) +
        (fractionalDay * _grahalaghavaIntradayDegreesPerDay);
    return _normalizeDegrees(longitude);
  }

  static double _makarandaMeanJupiterLongitude(double jd) {
    final elapsedDays = jd - _makarandaKaliEpochJd;
    return _normalizeDegrees(elapsedDays *
        360.0 *
        _makarandaJupiterRevolutions /
        _mahAyugaCivilDays);
  }

  static int _rashiIndex(double longitude) => rashiIndex(longitude);

  static double _normalizeDegrees(double degrees) {
    final normalized = degrees % 360.0;
    return normalized < 0.0 ? normalized + 360.0 : normalized;
  }

  static double _signedAngularDelta(double to, double from) {
    final delta = _normalizeDegrees(to - from);
    return delta > 180.0 ? delta - 360.0 : delta;
  }

  static double _signedLongitudeFromTarget(double longitude, double target) {
    final delta = _normalizeDegrees(longitude - target);
    return delta >= 180.0 ? delta - 360.0 : delta;
  }

  static double _minDouble(double a, double b) => a < b ? a : b;

  /// Full regional Saṃvatsara block for Hindu_Calendar payloads (11.0.0 parity).
  static Map<String, dynamic> buildSamvatsaraCalendarFields({
    required int vikramSamvat,
    required int sakaSamvat,
    required int gujaratiSamvat,
    DateTime? date,
    String? model,
    double Function(double jd)? jupiterSiderealLongitude,
  }) {
    var brihaspatiModel =
        (model ?? defaultBrihaspatiModel).trim().toLowerCase();
    if (brihaspatiModel.isEmpty ||
        brihaspatiModel == 'classical' ||
        brihaspatiModel == 'ss' ||
        brihaspatiModel == 'default') {
      brihaspatiModel = modelClassicalSs;
    }
    final south = getSamvatsaraSouth(vikramSamvat);
    final north = getSamvatsaraNorth(vikramSamvat);
    final gujarati = getSamvatsaraGujarati(gujaratiSamvat);
    final brihaspati = date != null
        ? getSamvatsaraBrihaspati(
            date,
            model: brihaspatiModel,
            jupiterSiderealLongitude: jupiterSiderealLongitude,
          )
        : null;
    final northDisplay = brihaspati == null || north == brihaspati
        ? north
        : '$north / $brihaspati';

    var modelStatus = statusCanonical;
    var modelFamily = familyTraditionalBarhaspatya;
    if (brihaspatiModel == modelMakaranda ||
        brihaspatiModel == modelGrahalaghava) {
      modelStatus = statusExperimental;
      modelFamily = familyTraditionalMeanJupiter;
    } else if (brihaspatiModel == modelModernEphemeris) {
      modelStatus = statusAstronomicalComparator;
      modelFamily = familyModernEphemeris;
    }

    return {
      'Samvatsara': south,
      'Samvatsara_South': south,
      'Samvatsara_South_Prefix': 'South',
      'Samvatsara_North': north,
      'Samvatsara_Brihaspati': brihaspati,
      'Samvatsara_Brihaspati_Model': brihaspatiModel,
      'Samvatsara_Brihaspati_Model_Status': modelStatus,
      'Samvatsara_North_Display': northDisplay,
      'Samvatsara_Gujarati': gujarati,
      'Samvatsara_Systems': {
        'south_shaka': {
          'region': 'South',
          'era': 'Shaka',
          'era_year': sakaSamvat,
          'name': south,
          'system': 'south_lunisolar_continuous',
        },
        'north_vikram': {
          'region': 'North',
          'era': 'Vikram_Chaitradi',
          'era_year': vikramSamvat,
          'name': north,
          'system': 'north_lunisolar',
        },
        'north_brihaspati': {
          'region': 'North/Classical',
          'era': 'Barhaspatya_Mean_Sign',
          'era_year': null,
          'name': brihaspati,
          'system': 'barhaspatya_mean_sign',
          'model': brihaspatiModel,
          'model_status': modelStatus,
          'model_family': modelFamily,
        },
        'gujarati_vikram': {
          'region': 'Gujarat',
          'era': 'Gujarati_Vikram',
          'era_year': gujaratiSamvat,
          'name': gujarati,
          'system': 'gujarati_lunisolar',
        },
      },
    };
  }

  static String getAyana(double sunLon) {
    if (sunLon >= 90.0 && sunLon < 270.0) {
      return 'Dakshinayana';
    } else {
      return 'Uttarayana';
    }
  }

  static String getRitu(double sunLon) {
    final normalized = sunLon % 360.0;
    final longitude = normalized < 0.0 ? normalized + 360.0 : normalized;
    final rituIndex = (((longitude + 30.0) % 360.0) / 60.0).floor();
    switch (rituIndex) {
      case 0:
        return 'Vasanta';
      case 1:
        return 'Grishma';
      case 2:
        return 'Varsha';
      case 3:
        return 'Sharad';
      case 4:
        return 'Hemanta';
      case 5:
        return 'Shishira';
      default:
        return '';
    }
  }
}
