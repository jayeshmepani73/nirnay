"""Emit selected class constants of astrology panchanga classes as Dart.

    ASTROLOGY_DIR=../astrology python tool/astrology_parity/gen_class_constants.py
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import py_to_dart_data as g  # noqa: E402
from astrology.panchanga.electional_evaluator import ElectionalEvaluator as E  # noqa: E402
from astrology.panchanga.kala_nirnaya import KalaNirnayaEngine as K  # noqa: E402

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")


def cls(name, obj, attrs, src, out):
    o = [f"// Constants GENERATED from astrology `{src}` by tool/astrology_parity/gen_class_constants.",
         f"/// Port of `{src}`, in progress: only the class constants that",
         "/// `astrology/utils.py` reads are ported so far. The rest of the class is",
         "/// tracked in docs/PORTING_TRACKER.md.",
         "library;", "", f"abstract final class {name} {{"]
    for a in attrs:
        v = getattr(obj, a)
        o.append(f"  static const {g.typ(v)} {g.dart_name(a)} = {g.const_lit(v, 1)};")
        o.append("")
    o.append("}")
    with open(os.path.join(ROOT, out), "w") as fh:
        fh.write("\n".join(o) + "\n")


cls("ElectionalEvaluator", E, ["PANCHAKA_TYPES", "DAGDHA_TITHI_MAP", "BHADRA_ABODES"],
    "astrology/panchanga/electional_evaluator.py", "lib/astrology/panchanga/electional_evaluator.dart")



def data(obj, attrs, src, out):
    o = [f"// GENERATED from astrology `{src}` class constants by tool/astrology_parity/gen_class_constants.py. Do not edit.",
         f"/// Class constants of `{src}`.", "library;", ""]
    for a in attrs:
        v = getattr(obj, a)
        o.append(f"const {g.typ(v)} {g.dart_name(a)} = {g.const_lit(v, 0)};")
        o.append("")
    with open(os.path.join(ROOT, out), "w") as fh:
        fh.write("\n".join(o))


from astrology.panchanga.festival_family_orchestrator import FestivalFamilyOrchestrator as F  # noqa: E402

data(F, ["FESTIVAL_FAMILIES", "EXCEPTION_LOGIC"], "astrology/panchanga/festival_family_orchestrator.py",
     "lib/astrology/panchanga/festival_family_orchestrator_data.dart")

from astrology.panchanga.muhurta.inauspicious_periods_calculator import InauspiciousPeriodsCalculator as IP  # noqa: E402

data(IP, ["PERIOD_GHATIS", "NAKSHATRA_AMRITA_VARJYAM_OFFSETS"],
     "astrology/panchanga/muhurta/inauspicious_periods_calculator.py",
     "lib/astrology/panchanga/muhurta/inauspicious_periods_calculator_data.dart")

from astrology.panchanga.muhurta.panchaka_rahita_table_calculator import PanchakaRahitaTableCalculator as PR  # noqa: E402

data(PR, ["PANCHAKA_DEFS"], "astrology/panchanga/muhurta/panchaka_rahita_table_calculator.py",
     "lib/astrology/panchanga/muhurta/panchaka_rahita_table_calculator_data.dart")

from astrology.panchanga.shraddha.shannavati_catalog import ShannavatiCatalog as SC  # noqa: E402

data(SC, ["NOMINAL_COUNTS", "AMAVASYA_MONTHS", "NITYA_YOGA_WINDOW_INDICES", "SANKRANTIS", "YUGADI_DHARMA_SINDHU",
          "MANVADI_DHARMA_SINDHU", "MANVADI_MODERN_NAMED", "ASHTAKA_MONTHS"],
     "astrology/panchanga/shraddha/shannavati_catalog.py",
     "lib/astrology/panchanga/shraddha/shannavati_catalog_data.dart")

data(K, ["GHATI_IN_MINUTES", "PALA_IN_SECONDS", "GHATIKA_PER_DAY", "ARUNODAYA_GHATIKAS", "ARUNODAYA_MINUTES",
         "ARUNODAYA_MIN_GHATIKAS", "ARUNODAYA_MAX_GHATIKAS",
         "DASHAMI_VEDHA_THRESHOLD_GHATIKAS_FROM_PREVIOUS_SUNRISE",
         "DASHAMI_VEDHA_THRESHOLD_MINUTES_FROM_PREVIOUS_SUNRISE", "SANKRANTI_PUNYA_KAAL", "TITHI_NAMES"],
     "astrology/panchanga/kala_nirnaya.py", "lib/astrology/panchanga/kala_nirnaya_data.dart")
