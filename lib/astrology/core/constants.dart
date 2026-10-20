/// Port of `astrology/constants.py` (6,654 lines), in progress.
///
/// Ported so far, verbatim and in Python's order:
/// - `SIDM_MAP` (constants.py:408-421)
/// - `JME_PLANET_IDS` (constants.py:423-432)
///
/// The rest of the file is tracked in docs/PORTING_TRACKER.md.
// ignore_for_file: constant_identifier_names
library;

import '../astronomy/jme_compat.dart' as jme;

const Map<String, int> SIDM_MAP = {
  'LAHIRI': jme.SIDM_LAHIRI,
  'KP': jme.SIDM_KRISHNAMURTI,
  'RAMAN': jme.SIDM_RAMAN,
  'SS_CITRA': jme.SIDM_SS_CITRA,
  'SS_REVATI': jme.SIDM_SS_REVATI,
  'SURYASIDDHANTA': jme.SIDM_SURYASIDDHANTA,
  'SURYA_SIDDHANTA': jme.SIDM_SURYASIDDHANTA,
  'TRUE_CITRA': jme.SIDM_TRUE_CITRA,
  'TRUE_LAHIRI': jme.SIDM_TRUE_CITRA,
  'FAGAN': jme.SIDM_FAGAN_BRADLEY,
  'FAGAN_BRADLEY': jme.SIDM_FAGAN_BRADLEY,
  'TRUE_REVATI': jme.SIDM_TRUE_REVATI,
};

const Map<String, int> JME_PLANET_IDS = {
  'Sun': jme.SUN,
  'Moon': jme.MOON,
  'Mars': jme.MARS,
  'Mercury': jme.MERCURY,
  'Jupiter': jme.JUPITER,
  'Venus': jme.VENUS,
  'Saturn': jme.SATURN,
  'Rahu': jme.MEAN_NODE,
};
