/// Panchang facts for the activity-rule engine, from nirnay's JME stack.
///
/// Port of `astrology/panchanga/muhurta/activity_rules/panchang_facts.py`.
/// Only facts that are astronomical computations at the evaluation instant
/// are derived here; facts whose reckoning the texts do not state are never
/// filled with a default: they are derived only when the caller names the
/// convention (the app passes the user's settings), otherwise they are
/// reported in `not_derived` and stay missing, so the engine returns
/// UNKNOWN / MISSING_FACT for the checks that need them.
///
/// Derived from the ephemeris (sidereal, True Citra ayanamsa as everywhere
/// in nirnay): `tithi.ordinal`, `paksha`, `tithi.is_purnima`,
/// `tithi.is_amavasya` (input_fields.json `tithi_input`: n <= 15 Shukla
/// ordinal n, else Krishna ordinal n - 15; is_purnima = n == 15,
/// is_amavasya = n == 30), `nakshatra.name`, `yoga.name`, `karana.name`
/// (exact rational arithmetic on the ephemeris longitudes), `vara`
/// (`calculateVara`, weekday from local sunrise), `lagna.sign`,
/// `navamsha.sign` and `lagna.degree_in_sign` (exact
/// `Fraction(ascendant) - 30 * sign`, as numerator / denominator strings).
///
/// Derived only on request: `masa.name` (masaSystem `amanta` or
/// `purnimanta`, nirnay's true Hindu month; left missing in an adhika month)
/// and `sun.sign`, `ayana`, `ritu` (solarReckoning `sidereal`).
///
/// Never derived: `lagna.category`, the civil dates of the day-count
/// records, `time.named_segments`, `time.day_or_night`, `abhijit.active`,
/// `godhuli.active`, `day.is_surya_sankranti` and every `scope.*`,
/// `pregnancy.*`, `birth.*`, `travel.*`, `circumstance.*` field.
library;

import '../../../astronomy/jme_compat.dart' show jmeInstance;

import '../../../../src/engine/hindu_month.dart';
import '../../../../src/engine/sun.dart';
import '../../../astronomy/ephemeris.dart'
    show getAscendant, getJulianDay, getPlanets;
import '../../../core/constants.dart'
    show charaKaranas, sthiraKaranas, yogaNames;
import '../../../core/enums.dart' show Tithi;
import '../../../core/py_compat.dart' show PyValueError, pyIntMod;
import '../../../core/py_fraction.dart';
import '../../../core/zodiac_division.dart'
    show nakshatraIndex, navamsaSign, rashiIndex;
import '../../panchanga.dart' show calculateVara, getAyana, getRitu;
import 'engine.dart' show safeInt;
import 'py_values.dart' show pyEq;
import 'spec_data.dart';

final PyFraction _circle = PyFraction.fromInt(360);
const List<String> masaSystems = ['amanta', 'purnimanta'];
const List<String> solarReckonings = ['sidereal'];

// Repo spellings that differ from the spec's referenced value of the same
// element (input_fields.json yoga.name referenced_values: "Vishkambha").
const Map<String, String> _yogaSpelling = {'Vishkumbha': 'Vishkambha'};
// get_ayana / get_ritu labels -> spec enum (input_fields.json order).
const Map<String, String> _ayana = {
  'Northward Course': 'Uttarayana',
  'Southward Course': 'Dakshinayana',
};
const List<String> _rituOrder = [
  'Spring',
  'Summer',
  'Monsoon',
  'Autumn',
  'Pre-winter',
  'Winter',
];

const Map<String, String> neverDerived = {
  'lagna.category':
      "caller-declared; Raman records keep the caller's category (note 29)",
  'candidate.civil_date': 'day boundary NOT_STATED_IN_TEXTS; caller-declared',
  'birth.civil_date': 'caller-declared event date',
  'travel.previous_departure_civil_date': 'caller-declared event date',
  'travel.return_entry_civil_date': 'caller-declared event date',
  'time.named_segments': 'segment boundaries NOT_STATED_IN_TEXTS',
  'time.day_or_night': 'night boundaries NOT_STATED_IN_TEXTS',
  'abhijit.active': 'Abhijit span NOT_STATED',
  'godhuli.active': 'caller-declared window',
  'day.is_surya_sankranti': 'caller-declared day',
};

PyFraction _exactAngle(PyFraction x) => x % _circle;

int _segment(PyFraction angle, PyFraction size) =>
    (angle / size).floorDiv(PyFraction.fromInt(1)).toInt();

List<Object?> _enum(String field) =>
    (fields[field]! as Map<String, Object?>)['enum']! as List<Object?>;

/// nirnay's true Hindu month at a Julian day (UT).
typedef TrueHinduMonth = Map<String, dynamic> Function(double jd);

TrueHinduMonth _defaultMonth() =>
    HinduMonthService(SunService(jmeInstance)).getTrueHinduMonth;

/// Panchang facts at [birth] (date, time, timezone, latitude, longitude).
///
/// Returns `{facts, derivation, not_derived}`; `facts` can be merged with
/// the caller's own facts and passed to the engine.
Map<String, Map<String, Object?>> panchangFacts(
  Map<String, Object> birth, {
  String? masaSystem,
  String? solarReckoning,
  TrueHinduMonth? trueHinduMonth,
}) {
  if (masaSystem != null && !masaSystems.contains(masaSystem)) {
    throw PyValueError('masa_system must be one of $masaSystems or None');
  }
  if (solarReckoning != null && !solarReckonings.contains(solarReckoning)) {
    throw PyValueError(
        'solar_reckoning must be one of $solarReckonings or None');
  }
  final planets = getPlanets(birth);
  final sun = planets['Sun']!;
  final moon = planets['Moon']!;
  final sunQ = PyFraction.fromDouble(sun);
  final moonQ = PyFraction.fromDouble(moon);
  final facts = <String, Object?>{};
  final derivation = <String, Object?>{};
  final notDerived = <String, Object?>{...neverDerived};

  final elong = _exactAngle(moonQ - sunQ);
  final tithiIndex = _segment(elong, PyFraction.fromInt(12)) + 1; // 1..30
  final tithi = Tithi.of(tithiIndex);
  facts['paksha'] = tithiIndex <= 15 ? 'Shukla' : 'Krishna';
  facts['tithi.ordinal'] = pyIntMod(tithiIndex - 1, 15) + 1;
  facts['tithi.is_purnima'] = tithiIndex == 15;
  facts['tithi.is_amavasya'] = tithiIndex == 30;
  derivation['tithi.ordinal'] =
      'exact (Moon-Sun) mod 360 / 12 -> tithi $tithiIndex (${tithi.name_})';
  derivation['paksha'] = derivation['tithi.ordinal'];
  derivation['tithi.is_purnima'] = 'input_fields.json tithi_input: n == 15';
  derivation['tithi.is_amavasya'] = 'input_fields.json tithi_input: n == 30';

  final nakIdx = nakshatraIndex(moon);
  facts['nakshatra.name'] = _enum('nakshatra.name')[nakIdx];
  derivation['nakshatra.name'] = 'exact Moon / (360/27) -> index $nakIdx';

  final yogaIdx =
      _segment(_exactAngle(sunQ + moonQ), PyFraction.fromInt(360, 27));
  final yoga = yogaNames[yogaIdx];
  facts['yoga.name'] = _yogaSpelling[yoga] ?? yoga;
  derivation['yoga.name'] = 'exact (Sun+Moon) mod 360 / (360/27) -> $yoga';

  final karanaNum = _segment(elong, PyFraction.fromInt(6)) + 1; // 1..60
  facts['karana.name'] =
      sthiraKaranas[karanaNum] ?? charaKaranas[pyIntMod(karanaNum - 2, 7)];
  derivation['karana.name'] =
      'exact (Moon-Sun) mod 360 / 6 -> karana $karanaNum';

  final vara = calculateVara(birth);
  facts['vara'] = _enum('vara')[vara['index']! as int];
  derivation['vara'] = 'repo calculate_vara (weekday from local sunrise)';

  final asc = getAscendant(birth);
  facts['lagna.sign'] = _enum('lagna.sign')[rashiIndex(asc)];
  facts['navamsha.sign'] = _enum('navamsha.sign')[navamsaSign(asc)];
  final degree = PyFraction.fromDouble(asc) % _circle -
      PyFraction.fromInt(30 * rashiIndex(asc));
  final bound = BigInt.from(safeInt);
  if (degree.numerator.abs() <= bound && degree.denominator <= bound) {
    facts['lagna.degree_in_sign'] = {
      'numerator': '${degree.numerator}',
      'denominator': '${degree.denominator}',
    };
    derivation['lagna.degree_in_sign'] =
        'exact Fraction(ascendant) - 30 * sign index (30-bhaga sign)';
  } else {
    // The exact value of the ephemeris double does not fit the spec's
    // rational bounds; it is left missing rather than rounded.
    notDerived['lagna.degree_in_sign'] =
        "exact value exceeds the spec's safe-integer rational bound";
  }
  derivation['lagna.sign'] = 'repo get_ascendant (sidereal), exact sign index';
  derivation['navamsha.sign'] = 'repo get_ascendant, exact navamsa_sign';

  if (masaSystem == null) {
    notDerived['masa.name'] =
        'month system NOT_STATED_IN_TEXTS; pass masa_system';
  } else {
    final month = (trueHinduMonth ?? _defaultMonth())(getJulianDay(birth));
    final key = masaSystem == 'amanta' ? 'Amanta_Index' : 'Purnimanta_Index';
    final isAdhika = month['Is_Adhika'] == true &&
        (masaSystem == 'amanta' || facts['paksha'] == 'Shukla');
    if (isAdhika) {
      notDerived['masa.name'] =
          "adhika month: the spec's masa.name enum has no adhika value";
    } else {
      facts['masa.name'] = _enum('masa.name')[month[key] as int];
      derivation['masa.name'] = 'repo get_true_hindu_month ($masaSystem)';
    }
  }

  if (solarReckoning == null) {
    for (final f in const ['sun.sign', 'ayana', 'ritu']) {
      notDerived[f] = 'solar reckoning NOT_STATED; pass solar_reckoning';
    }
  } else {
    facts['sun.sign'] = _enum('sun.sign')[rashiIndex(sun)];
    facts['ayana'] = _ayana[getAyana(sun)];
    facts['ritu'] = _enum('ritu')[_rituOrder.indexOf(getRitu(sun))];
    derivation['sun.sign'] = 'repo sidereal Sun, exact sign index';
    derivation['ayana'] = 'repo get_ayana (sidereal Sun)';
    derivation['ritu'] = 'repo get_ritu (sidereal Sun)';
  }
  return {'facts': facts, 'derivation': derivation, 'not_derived': notDerived};
}

/// Computed panchang facts merged with the caller's declared facts.
///
/// A caller fact that contradicts a computed one throws [PyValueError]
/// rather than silently overriding the ephemeris.
Map<String, Map<String, Object?>> factsForInstant(
  Map<String, Object> birth,
  Map<String, Object?> callerFacts, {
  String? masaSystem,
  String? solarReckoning,
  TrueHinduMonth? trueHinduMonth,
}) {
  final computed = panchangFacts(
    birth,
    masaSystem: masaSystem,
    solarReckoning: solarReckoning,
    trueHinduMonth: trueHinduMonth,
  );
  final merged = {...computed['facts']!};
  for (final e in callerFacts.entries) {
    if (merged.containsKey(e.key) && !pyEq(merged[e.key], e.value)) {
      throw PyValueError('caller fact ${e.key}=${e.value} contradicts computed '
          '${merged[e.key]}');
    }
    merged[e.key] = e.value;
  }
  return {...computed, 'facts': merged};
}
