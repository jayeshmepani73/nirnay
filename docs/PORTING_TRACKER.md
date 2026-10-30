# Astrology to nirnay porting tracker

Source: `jayeshmepani/astrology` at `dc50701` (main) (Python). Target: this app (Dart). The port is 1:1: same logic, conditions, formulas, constants and outputs, with Python semantics reproduced exactly (see `lib/astrology/core/py_compat.dart`).

## Status values

- **not started**
- **in progress**: partly ported; the range is given
- **ported**: complete, parity tests not yet passing
- **parity-verified**: complete, and the parity tests match Python bit for bit
- **existing nirnay port**: the panchanga side that nirnay already had before this port (ported from panchang-core). It is kept as is; its parity against astrology is checked file by file later
- **deduplicated**: panchang functionality that `lib/src` already implements; `lib/src` is checked against panchang-core PHP output and the astrology copy was removed
- **adapter over lib/src**: the astrology module re-exports the `lib/src` implementation
- **not ported (UI/CLI)**: the command-line, exporters and web server, which the Flutter UI replaces

## Progress

- Files in scope: 143 Python files, 98,267 lines (tests, scripts and outputs excluded).
- Parity-verified, deduplicated onto lib/src, or adapters over lib/src: 78 files, 59,874 lines.
- Lines ported: 59,874 of 98,267 (60.93%).

## How parity is checked

1. `tool/astrology_parity/gen_base_goldens.py` runs the real astrology code (jmeph-ffi 2.0.0, its default `data/de440.bsp`) and writes `test/fixtures/astrology/base_goldens.json.gz`. Floats are stored as their Python `repr`, which round-trips exactly.
2. `test/astrology/base_parity_test.dart` runs the same inputs through Dart and compares doubles by their bit pattern, and strings, ints and structures (including dict key order) exactly. Where Python raises, Dart must throw.
3. The JME group needs `de440.bsp`: it looks at `JME_KERNEL_PATH`, `../astrology/data/de440.bsp`, then `assets/kernels/de440.bsp`, and is skipped with a message when none exists.

4. `tool/astrology_parity/gen_layer2_goldens.py` writes `test/fixtures/astrology/layer2_goldens.json.gz` for `constants.py`, `utils.py`, `horoscope/divisional.py`, `horoscope/aspects.py` and `knowledge/*`, checked by `test/astrology/layer2_parity_test.dart`. Every data constant (247 names over 5 modules) is compared value for value, including dict key order.
5. `tool/astrology_parity/gen_layer3_goldens.py` writes `test/fixtures/astrology/layer3_goldens.json.gz` for `astronomy/sun_times.py`, `horoscope/points.py`, `advanced_transit_dasha.py` and `constants.calculate_varnada_dasha` (needs `de440.bsp`), checked by `test/astrology/layer3_parity_test.dart`. Births cover DST gaps and overlaps, LMT offsets, altitude and elevation, births before sunrise, polar day and night (the Sun event search raises), and dates whose previous sunrise falls outside the kernel.
6. `tool/astrology_parity/gen_layer4_goldens.py` writes `test/fixtures/astrology/layer4_goldens.json.gz` for `astronomy/surya_siddhanta.py`, Python `float()` text parsing and `panchanga/muhurta_chintamani.py` (no kernel needed), and for `astronomy/service.py` and `astronomy/retro_combust.py` (need `de440.bsp`), checked by `test/astrology/layer4_parity_test.dart`.
7. `tool/astrology_parity/gen_layer5_goldens.py` writes `test/fixtures/astrology/layer5_goldens.json.gz` for `dasha_transit_integration.py`, `doshas/engine.py`, `horoscope/varga_deities.py`, `horoscope/vastu_math.py`, `ashtakavarga/engine.py`, `horoscope/relationships.py`, `strengths/combustion.py`, `horoscope/horoscope.py`, `planetary_status.py` and `rashmi/engine.py` (no kernel needed), including inputs that raise in Python; `test/astrology/layer5_parity_test.dart` checks them.
8. Panchang functionality (festivals, vrats, tithi/nakshatra windows, muhurta, doshas, residences, special yogas, Shraddha, Ekadashi parana, Sankranti, Kala Nirnaya, Chandra Yallop) is implemented once in `lib/src` and checked against real panchang-core PHP output in `test/fixtures/reference/` (generated with `PANCHANG_JME_MODE=jpl`) by `test/panchang_service_test.dart` and `test/observance_parity_test.dart`. The astrology copies of those modules were removed.
9. DE440s: `test/fixtures/astrology/base_goldens_de440s.json.gz` is the base golden set produced by astrology running on `de440s.bsp` (`JME_KERNEL_PATH=.../de440s.bsp`, see "DE440 vs DE440s" below).
10. Kernel edges: the `jme_kernel_edges` and `ephemeris_kernel_edges` cases sample dates on both sides of DE440 (1550-2650) and DE440s (1849-2150). Out of range, Python raises `EphemerisRangeError` and Dart must throw `EphemerisRangeError` with the identical message (kernel name, JD and calendar coverage, engine text). `test/astrology/base_parity_de440s_test.dart` runs the base checks against these goldens with `assets/kernels/de440s.bsp` in every full `flutter test test/astrology` run, and fails if the kernel is missing.
11. `tool/astrology_parity/gen_layer6_goldens.py` writes `test/fixtures/astrology/layer6_goldens.json.gz` for `horoscope/bhava_chalit.py` `strengths/shadbala.py` and `dasha/mudda.py` from real JME house cusps, ayanamsa, positions, declinations, sunrise/sunset and equation of time on `data/de440.bsp` (including charts where Python raises); `test/astrology/layer6_parity_test.dart` checks them and fails if the kernel is missing.
12. `tool/astrology_parity/gen_text_goldens.py` writes `test/fixtures/astrology/text_goldens.json.gz`: Python `str.upper()` over every code point, `str.strip()` and the `jme_compat._house_system` key lookup; `test/astrology/text_parity_test.dart` checks `pyUpper`, `pyStrip` and `houseSystemCode`.
13. `tool/astrology_parity/gen_layer7_goldens.py` writes `test/fixtures/astrology/layer7_goldens.json.gz` for `strengths/avasthas.py` (Sayanaadi uses real sunrise on `data/de440.bsp`, including naive dates and polar charts where Python raises); `test/astrology/layer7_parity_test.dart` checks them.
14. `tool/astrology_parity/gen_layer8_goldens.py` writes `test/fixtures/astrology/layer8_goldens.json.gz` for `jaimini/engine.py` (karakas with degree ties, arudhas, argala and the sign dashas, including NaN, infinite and missing longitudes); `test/astrology/layer8_parity_test.dart` checks them.
15. `tool/astrology_parity/gen_yoga_engine_goldens.py` writes `test/fixtures/astrology/yoga_engine_goldens.json.gz` for the ported sections of `yogas/engine.py` (the `verify_chart` context is captured from Python, then each check runs on it); `test/astrology/yoga_engine_parity_test.dart` checks them.

Regenerate after changing astrology:

```sh
ASTROLOGY_DIR=../astrology python tool/astrology_parity/gen_base_goldens.py
ASTROLOGY_DIR=../astrology JME_KERNEL_PATH=$PWD/assets/kernels/de440s.bsp GOLDENS_OUT=test/fixtures/astrology/base_goldens_de440s.json.gz python tool/astrology_parity/gen_base_goldens.py
ASTROLOGY_DIR=../astrology python tool/astrology_parity/gen_layer2_goldens.py
ASTROLOGY_DIR=../astrology python tool/astrology_parity/gen_layer3_goldens.py
ASTROLOGY_DIR=../astrology python tool/astrology_parity/gen_layer4_goldens.py
ASTROLOGY_DIR=../astrology python tool/astrology_parity/gen_layer5_goldens.py
ASTROLOGY_DIR=../astrology python tool/astrology_parity/gen_layer6_goldens.py
ASTROLOGY_DIR=../astrology python tool/astrology_parity/gen_layer7_goldens.py
ASTROLOGY_DIR=../astrology python tool/astrology_parity/gen_layer8_goldens.py
ASTROLOGY_DIR=../astrology python tool/astrology_parity/gen_yoga_engine_goldens.py
ASTROLOGY_DIR=../astrology python tool/astrology_parity/gen_text_goldens.py
python tool/astrology_parity/export_pytz_data.py > lib/astrology/core/pytz_data.dart && dart format lib/astrology/core/pytz_data.dart
flutter test test/astrology
```

## DE440 vs DE440s (measured)

astrology accepts `de440s.bsp` through `JME_KERNEL_PATH` (its size check is per kernel: 100 MB for `de440.bsp`, 30 MB for `de440s.bsp`). Kernel: NAIF `de440s.bsp`, 32,726,016 bytes, sha256 `c1c7feea…`. `tool/astrology_parity/compare_kernels.py` does the dense comparison.

- Inside the DE440s span (about 1849-12-26 00:37 UT to 2150-01-21 23:26 UT) every output is bit-identical to DE440. That covers 180,000 `calc_ut` calls (9 bodies, 5 flag sets, 4,000 random dates 1850-2149, True Citra sidereal), 4,000 True Citra ayanamsas, 2,400 Sun and Moon rise and set times at Bhuj, and 1,500 `ephemeris.calculate_planets` charts. The base golden set also matches in every value whose date is in range. DE440s carries the same Chebyshev records as DE440, only cut to a shorter span.
- Outside the loaded kernel's span the engine returns an error, and both astrology and the port raise `EphemerisRangeError` naming the kernel and its coverage. This covers `calc_ut` (so `ephemeris.calculate_planets`, `get_planets` and every other caller), `time_equ`, rise/set and transit searches, and eclipse searches. No 0.0 longitude or NaN is returned. A rise/set or eclipse search with the kernel in range that finds no event (polar day or night, no visible eclipse) still returns its negative code, as before. Mean and true nodes, houses and ayanamsas do not read the kernel and still answer out of range.
- `calc_ut` errors that are not range errors raise `EphemerisError` (for example the heliocentric Sun, which previously came back as six 0.0 values).
- The Dart port reproduces the DE440s behaviour too: `base_parity_test.dart` passes 17/17 against `base_goldens_de440s.json.gz` with `de440s.bsp`.

## Known limits

- Longitudes with |lon| / 30 >= 2**63 (|lon| >= about 2.77e20 degrees). Python's `int()` gives an arbitrary-precision int there, but Dart's int is 64-bit, so `pyInt` throws `UnsupportedError` rather than saturating. In `divisional` this affects only the 1e22 test input; the test asserts the throw.

## Supporting Dart files (no Python counterpart)

| Dart file | Purpose |
|---|---|
| `lib/astrology/core/py_compat.dart` | Python semantics: float `%` and `//`, `int()`, `round()` (half to even), `int / int` correctly rounded, `repr(float)`, `.Nf`, `.Ne`, `.Ng`, `timedelta` construction from floats, naive and aware `datetime`, `strftime`, `isoformat`, `timestamp()` (naive values via the C library `localtime`, as CPython; see `lib/astrology/core/py_localtime.dart`) and datetime comparison |
| `lib/astrology/core/py_tz.dart` | pytz `localize` and `astimezone`, including its whole-minute rounding of historical offsets |
| `lib/astrology/core/pytz_data.dart` | Generated: pytz 2026.5 transition tables (tzdata 2026e) |

## Files


### Layer 1 Base

| # | Python file | Lines | Imports (in-project) | Target Dart file | Status | Parity test |
|---|---|---:|---|---|---|---|
| 1 | `astrology/core.py` | 174 | - | `lib/astrology/core/core.dart` | parity-verified | `test/astrology/base_parity_test.dart` group "core.py" |
| 2 | `astrology/enums.py` | 771 | - | `lib/astrology/core/enums.dart` | parity-verified | `test/astrology/base_parity_test.dart` group "enums.py" |
| 3 | `astrology/horoscope/divisional.py` | 550 | - | `lib/astrology/horoscope/divisional.dart` | parity-verified | `test/astrology/layer2_parity_test.dart` "divisional" |
| 4 | `astrology/knowledge/houses.py` | 3,005 | - | `lib/astrology/knowledge/houses.dart` | parity-verified | `test/astrology/layer2_parity_test.dart` "data constants" (generated by `tool/astrology_parity/py_to_dart_data.py`) |
| 5 | `astrology/knowledge/nakshatras.py` | 4,124 | - | `lib/astrology/knowledge/nakshatras.dart` | parity-verified | `test/astrology/layer2_parity_test.dart` "data constants" (generated by `tool/astrology_parity/py_to_dart_data.py`) |
| 6 | `astrology/knowledge/planets.py` | 3,262 | - | `lib/astrology/knowledge/planets.dart` | parity-verified | `test/astrology/layer2_parity_test.dart` "data constants" (generated by `tool/astrology_parity/py_to_dart_data.py`) |
| 7 | `astrology/knowledge/signs.py` | 2,555 | - | `lib/astrology/knowledge/signs.dart` | parity-verified | `test/astrology/layer2_parity_test.dart` "data constants" (generated by `tool/astrology_parity/py_to_dart_data.py`) |
| 8 | `astrology/runtime_clock.py` | 68 | - | `lib/astrology/core/runtime_clock.dart` | parity-verified | `test/astrology/base_parity_test.dart` group "runtime_clock.py" |
| 9 | `astronomy/__init__.py` | 0 | - | `-` | n/a (package marker) | - |
| 10 | `astronomy/jme_compat.py` | 837 | - | `lib/astrology/astronomy/jme_compat.dart` | parity-verified | `test/astrology/base_parity_test.dart` group "jme_compat.py + ephemeris.py + config.py" |
| 11 | `astrology/__init__.py` | 33 | `astrology/core.py` | `-` | n/a (package marker) | - |
| 12 | `astrology/divisional.py` | 3 | `astrology/horoscope/divisional.py` | `lib/astrology/divisional.dart` | parity-verified | re-export of `horoscope/divisional.dart` |
| 13 | `astrology/knowledge/__init__.py` | 6 | `astrology/knowledge/houses.py`, `astrology/knowledge/nakshatras.py`, `astrology/knowledge/planets.py`, `astrology/knowledge/signs.py` | `-` | n/a (package marker) | - |
| 14 | `astronomy/ephemeris.py` | 146 | `astrology/constants.py`, `astrology/core.py`, `astronomy/__init__.py`, `astronomy/jme_compat.py`, `config.py` | `lib/astrology/astronomy/ephemeris.dart` | parity-verified | `test/astrology/base_parity_test.dart` group "jme_compat.py + ephemeris.py + config.py" |
| 15 | `astrology/utils.py` | 1,183 | `astrology/constants.py`, `astrology/core.py`, `astrology/enums.py`, `astrology/horoscope/aspects.py`, `astrology/horoscope/divisional.py`, `astrology/panchanga/electional_evaluator.py`, `astrology/panchanga/kala_nirnaya.py` | `lib/astrology/utils.dart` | parity-verified | `test/astrology/layer2_parity_test.dart` "utils", "utils: panchanga and electional helpers" |
| 16 | `astrology/constants.py` | 6,654 | `astrology/__init__.py`, `astrology/core.py`, `astrology/dasha/engine.py`, `astrology/horoscope/divisional.py`, `astrology/horoscope/points.py`, `astrology/utils.py`, `astronomy/__init__.py`, `astronomy/jme_compat.py` | `lib/astrology/core/constants.dart` | parity-verified | `test/astrology/layer2_parity_test.dart` "data constants", "constants.py dasha functions"; `layer3_parity_test.dart` (`calculate_varnada_dasha`); `base_parity_test.dart` (SIDM_MAP, JME_PLANET_IDS) |
| 17 | `config.py` | 86 | `astrology/constants.py`, `astronomy/__init__.py`, `astronomy/ephemeris.py`, `astronomy/jme_compat.py` | `lib/astrology/core/config.dart` | parity-verified | `test/astrology/base_parity_test.dart` group "jme_compat.py + ephemeris.py + config.py" |

### Layer 2 Astronomy services

| # | Python file | Lines | Imports (in-project) | Target Dart file | Status | Parity test |
|---|---|---:|---|---|---|---|
| 18 | `astrology/astronomy/surya_siddhanta.py` | 543 | `astrology/runtime_clock.py` | `lib/astrology/astronomy/surya_siddhanta.dart` | parity-verified (the `__main__` CLI block is not ported) | `test/astrology/layer4_parity_test.dart` |
| 19 | `astronomy/chandra_yallop.py` | 507 | `astronomy/jme_compat.py` | `lib/astrology/astronomy/chandra_yallop.dart` (adapter over `lib/src/engine/chandra_yallop.dart`) | adapter over lib/src (panchang-core PHP reference) | `test/dedup/chandra_yallop_compare_test.dart` |
| 20 | `astronomy/service.py` | 237 | `astrology/constants.py`, `astrology/core.py`, `astronomy/jme_compat.py` | `lib/astrology/astronomy/service.dart` | parity-verified (the injectable `jme_lib` module argument is not ported; Dart always uses `jme_compat`) | `test/astrology/layer4_parity_test.dart` |
| 21 | `astronomy/sun_service.py` | 230 | `astrology/core.py`, `astronomy/jme_compat.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 22 | `astronomy/transit.py` | 159 | `astrology/core.py`, `astronomy/jme_compat.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 23 | `astronomy/eclipse_service.py` | 1,442 | `astrology/core.py`, `astronomy/jme_compat.py`, `astronomy/sun_service.py` | `lib/src/engine/eclipse.dart (existing)` | existing nirnay port; parity vs astrology not yet checked | - |
| 24 | `astronomy/interval_tracker.py` | 427 | `astrology/core.py`, `astrology/enums.py`, `astronomy/sun_service.py`, `astronomy/transit.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 25 | `astronomy/retro_combust.py` | 139 | `astrology/constants.py`, `astronomy/__init__.py`, `astronomy/ephemeris.py`, `astronomy/jme_compat.py` | `lib/astrology/astronomy/retro_combust.dart` | parity-verified | `test/astrology/layer4_parity_test.dart` |
| 26 | `astronomy/sun_times.py` | 161 | `astronomy/__init__.py`, `astronomy/ephemeris.py`, `astronomy/jme_compat.py` | `lib/astrology/astronomy/sun_times.dart` | parity-verified | `test/astrology/layer3_parity_test.dart` |

### Layer 3 Panchanga

| # | Python file | Lines | Imports (in-project) | Target Dart file | Status | Parity test |
|---|---|---:|---|---|---|---|
| 27 | `astrology/panchanga/dharma_sindhu.py` | 697 | - | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 28 | `astrology/panchanga/festival_rules.py` | 7,688 | - | `lib/src/engine/festival_data.dart (existing)` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 29 | `astrology/panchanga/kala_nirnaya.py` | 486 | - | `lib/astrology/panchanga/kala_nirnaya.dart` (adapter exporting `lib/src/engine/kala_nirnaya.dart`) | adapter over lib/src (panchang-core PHP reference) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 30 | `astrology/panchanga/mahadiksha_guidance.py` | 50 | - | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 31 | `astrology/panchanga/muhurta_chintamani.py` | 889 | - | `lib/astrology/panchanga/muhurta_chintamani.dart` | parity-verified | `test/astrology/layer4_parity_test.dart` |
| 32 | `astrology/panchanga/pc_string_en.py` | 540 | - | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 33 | `astrology/panchanga/shraddha/shannavati_category.py` | 14 | - | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 34 | `astrology/panchanga/shraddha/shannavati_tradition_profile.py` | 8 | - | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 35 | `astrology/panchanga/shraddha/shraddha_kala_calculator.py` | 56 | - | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 36 | `astrology/panchanga/doshas/bhadra_engine.py` | 132 | `astrology/core.py`, `astrology/enums.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 37 | `astrology/panchanga/electional_evaluator.py` | 467 | `astrology/constants.py`, `astrology/enums.py` | `lib/astrology/panchanga/electional_evaluator.dart` (adapter exporting `lib/src/engine/almanac/electional_engine.dart`) | adapter over lib/src (panchang-core PHP reference) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 38 | `astrology/panchanga/festival_engine.py` | 222 | `astrology/constants.py`, `astrology/enums.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 39 | `astrology/panchanga/festival_family_orchestrator.py` | 583 | `astrology/runtime_clock.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 40 | `astrology/panchanga/muhurta/chogadiya_calculator.py` | 124 | `astrology/core.py`, `astrology/enums.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 41 | `astrology/panchanga/muhurta/daily_periods_calculator.py` | 410 | `astrology/core.py`, `astrology/enums.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 42 | `astrology/panchanga/muhurta/gowri_panchangam_calculator.py` | 340 | `astrology/core.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 43 | `astrology/panchanga/muhurta/hora_calculator.py` | 96 | `astrology/core.py`, `astrology/enums.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 44 | `astrology/panchanga/muhurta/inauspicious_periods_calculator.py` | 241 | `astrology/core.py`, `astrology/enums.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 45 | `astrology/panchanga/muhurta/lagna_table_calculator.py` | 147 | `astrology/core.py`, `astrology/enums.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 46 | `astrology/panchanga/muhurta/panchaka_rahita_table_calculator.py` | 254 | `astrology/core.py`, `astrology/enums.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 47 | `astrology/panchanga/parity_outputs.py` | 139 | `astrology/runtime_clock.py` | `tool/panchang_core_ref/gen_reference_outputs.sh` | not ported (UI/CLI): parity output writer; replaced by the panchang-core reference generator | `test/observance_parity_test.dart` |
| 48 | `astrology/panchanga/shraddha/shannavati_catalog.py` | 419 | `astrology/panchanga/shraddha/shannavati_tradition_profile.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 49 | `astrology/panchanga/doshas/bhadra_calculator.py` | 81 | `astrology/panchanga/doshas/bhadra_engine.py`, `astronomy/transit.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 50 | `astrology/panchanga/muhurta/__init__.py` | 121 | `astrology/constants.py`, `astrology/panchanga/muhurta/chogadiya_calculator.py`, `astrology/panchanga/muhurta/daily_periods_calculator.py`, `astrology/panchanga/muhurta/gowri_panchangam_calculator.py`, `astrology/panchanga/muhurta/hora_calculator.py`, `astrology/panchanga/muhurta/inauspicious_periods_calculator.py`, `astrology/panchanga/muhurta/lagna_table_calculator.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 51 | `astrology/panchanga/muhurta/muhurta_service.py` | 142 | `astrology/panchanga/muhurta/chogadiya_calculator.py`, `astrology/panchanga/muhurta/daily_periods_calculator.py`, `astrology/panchanga/muhurta/gowri_panchangam_calculator.py`, `astrology/panchanga/muhurta/hora_calculator.py`, `astrology/panchanga/muhurta/inauspicious_periods_calculator.py`, `astrology/panchanga/muhurta/lagna_table_calculator.py`, `astrology/panchanga/muhurta/panchaka_rahita_table_calculator.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 52 | `astrology/panchanga/residences/shoola_calculator.py` | 237 | `astrology/enums.py`, `astronomy/sun_service.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 53 | `astrology/panchanga/residences/vaasa_calculator.py` | 382 | `astrology/enums.py`, `astronomy/sun_service.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 54 | `astrology/panchanga/doshas/panchak_calculator.py` | 73 | `astronomy/interval_tracker.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 55 | `astrology/panchanga/panchanga.py` | 703 | `astrology/constants.py`, `astrology/core.py`, `astrology/enums.py`, `astronomy/ephemeris.py`, `astronomy/sun_times.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 56 | `astrology/panchanga/vrata/ekadashi_parana_calculator.py` | 584 | `astrology/core.py`, `astrology/panchanga/kala_nirnaya.py`, `astronomy/interval_tracker.py`, `astronomy/sun_service.py`, `astronomy/transit.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 57 | `astrology/panchanga/yogas/special_yoga_calculator.py` | 830 | `astrology/enums.py`, `astronomy/interval_tracker.py`, `astronomy/sun_service.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 58 | `astrology/panchanga/sankranti.py` | 344 | `astrology/constants.py`, `astrology/panchanga/panchanga.py`, `astronomy/ephemeris.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 59 | `astrology/panchanga/festival_rule_engine.py` | 4,831 | `astrology/enums.py`, `astrology/panchanga/kala_nirnaya.py`, `astrology/utils.py`, `astronomy/chandra_yallop.py`, `astronomy/jme_compat.py`, `config.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 60 | `astrology/panchanga/shraddha/shannavati_resolver.py` | 695 | `astrology/panchanga/festival_rule_engine.py`, `astrology/panchanga/shraddha/shannavati_catalog.py`, `astrology/panchanga/shraddha/shannavati_category.py`, `astrology/panchanga/shraddha/shannavati_tradition_profile.py`, `astrology/panchanga/shraddha/shraddha_kala_calculator.py` | covered by `lib/src` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 61 | `astrology/panchanga/festival_service.py` | 3,003 | `astrology/core.py`, `astrology/enums.py`, `astrology/panchanga/festival_rule_engine.py`, `astrology/panchanga/festival_rules.py`, `astrology/panchanga/pc_string_en.py`, `astrology/panchanga/shraddha/shannavati_catalog.py`, `astrology/panchanga/shraddha/shannavati_resolver.py`, `astrology/panchanga/shraddha/shannavati_tradition_profile.py`, `astrology/runtime_clock.py`, `config.py` | `lib/src/services/panchang_service.dart (existing)` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |
| 62 | `astrology/panchanga/shraddha/__init__.py` | 17 | `astrology/panchanga/shraddha/shannavati_catalog.py`, `astrology/panchanga/shraddha/shannavati_category.py`, `astrology/panchanga/shraddha/shannavati_resolver.py`, `astrology/panchanga/shraddha/shannavati_tradition_profile.py`, `astrology/panchanga/shraddha/shraddha_kala_calculator.py` | `-` | n/a (package marker) | - |
| 63 | `astrology/panchanga/panchang_service.py` | 4,669 | `astrology/core.py`, `astrology/enums.py`, `astrology/panchanga/doshas/bhadra_calculator.py`, `astrology/panchanga/doshas/bhadra_engine.py`, `astrology/panchanga/doshas/panchak_calculator.py`, `astrology/panchanga/electional_evaluator.py`, `astrology/panchanga/festival_rule_engine.py`, `astrology/panchanga/festival_service.py`, `astrology/panchanga/kala_nirnaya.py`, `astrology/panchanga/mahadiksha_guidance.py`, `astrology/panchanga/muhurta/muhurta_service.py`, `astrology/panchanga/panchanga.py`, `astrology/panchanga/residences/shoola_calculator.py`, `astrology/panchanga/residences/vaasa_calculator.py`, `astrology/panchanga/vrata/ekadashi_parana_calculator.py`, `astrology/panchanga/yogas/special_yoga_calculator.py`, `astrology/runtime_clock.py`, `astrology/utils.py`, `astronomy/interval_tracker.py`, `astronomy/jme_compat.py`, `astronomy/service.py`, `astronomy/sun_service.py`, `astronomy/transit.py`, `config.py` | `lib/src/services/panchang_service.dart (existing)` | existing nirnay port; parity vs astrology not yet checked | - |
| 64 | `astrology/panchanga/output_generator.py` | 712 | `astrology/core.py`, `astrology/enums.py`, `astrology/panchanga/festival_rules.py`, `astrology/panchanga/panchang_service.py`, `astrology/runtime_clock.py`, `astronomy/eclipse_service.py`, `config.py` | `lib/src/services/panchang_service.dart`, `lib/src/services/output_formatter.dart (existing)` | deduplicated (lib/src is the implementation, checked against panchang-core PHP output; astrology copy removed) | `test/panchang_service_test.dart`, `test/observance_parity_test.dart` |

### Layer 4 Horoscope core

| # | Python file | Lines | Imports (in-project) | Target Dart file | Status | Parity test |
|---|---|---:|---|---|---|---|
| 65 | `astrology/dasha_transit_integration.py` | 242 | `astrology/constants.py` | `lib/astrology/dasha_transit_integration.dart` | parity-verified | `test/astrology/layer5_parity_test.dart` |
| 66 | `astrology/doshas/engine.py` | 115 | `astrology/constants.py` | `lib/astrology/doshas/engine.dart` | parity-verified | `test/astrology/layer5_parity_test.dart` |
| 67 | `astrology/horoscope/varga_deities.py` | 237 | `astrology/constants.py` | `lib/astrology/horoscope/varga_deities.dart` | parity-verified | `test/astrology/layer5_parity_test.dart` |
| 68 | `astrology/horoscope/vastu_math.py` | 229 | `astrology/constants.py` | `lib/astrology/horoscope/vastu_math.dart` | parity-verified | `test/astrology/layer5_parity_test.dart` |
| 69 | `astrology/ashtakavarga/engine.py` | 364 | `astrology/constants.py`, `astrology/core.py` | `lib/astrology/ashtakavarga/engine.dart` | parity-verified | `test/astrology/layer5_parity_test.dart` |
| 70 | `astrology/doshas/__init__.py` | 9 | `astrology/doshas/engine.py` | `-` | n/a (package marker) | - |
| 71 | `astrology/horoscope/aspects.py` | 211 | `astrology/constants.py`, `astrology/core.py` | `lib/astrology/horoscope/aspects.dart` | parity-verified | `test/astrology/layer2_parity_test.dart` "aspects" |
| 72 | `astrology/horoscope/bhava_chalit.py` | 435 | `astrology/constants.py`, `astrology/core.py`, `astronomy/__init__.py`, `astronomy/jme_compat.py` | `lib/astrology/horoscope/bhava_chalit.dart` | parity-verified | `test/astrology/layer6_parity_test.dart` |
| 73 | `astrology/horoscope/relationships.py` | 95 | `astrology/constants.py`, `astrology/core.py` | `lib/astrology/horoscope/relationships.dart` | parity-verified | `test/astrology/layer5_parity_test.dart` |
| 74 | `astrology/strengths/combustion.py` | 124 | `astrology/constants.py`, `astrology/core.py` | `lib/astrology/strengths/combustion.dart` | parity-verified | `test/astrology/layer5_parity_test.dart` |
| 75 | `astrology/horoscope/horoscope.py` | 449 | `astrology/constants.py`, `astrology/utils.py` | `lib/astrology/horoscope/horoscope.dart` | parity-verified | `test/astrology/layer5_parity_test.dart` |
| 76 | `astrology/horoscope/points.py` | 531 | `astrology/advanced_transit_dasha.py`, `astrology/constants.py`, `astrology/core.py`, `astronomy/__init__.py`, `astronomy/ephemeris.py`, `astronomy/jme_compat.py`, `astronomy/sun_times.py`, `config.py` | `lib/astrology/horoscope/points.dart` | parity-verified | `test/astrology/layer3_parity_test.dart` |
| 77 | `astrology/planetary_status.py` | 182 | `astrology/constants.py`, `astrology/horoscope/relationships.py`, `astrology/strengths/combustion.py`, `astrology/utils.py` | `lib/astrology/planetary_status.dart` | parity-verified | `test/astrology/layer5_parity_test.dart` |
| 78 | `astrology/rashmi/engine.py` | 287 | `astrology/constants.py`, `astrology/core.py`, `astrology/horoscope/divisional.py`, `astrology/horoscope/relationships.py`, `astrology/utils.py` | `lib/astrology/rashmi/engine.dart` | parity-verified | `test/astrology/layer5_parity_test.dart` |
| 79 | `astrology/strengths/shadbala.py` | 1,045 | `astrology/constants.py`, `astrology/core.py`, `astrology/horoscope/bhava_chalit.py`, `astrology/horoscope/divisional.py`, `astrology/horoscope/relationships.py`, `astrology/utils.py`, `astronomy/__init__.py`, `astronomy/jme_compat.py` | `lib/astrology/strengths/shadbala.dart` | parity-verified | `test/astrology/layer6_parity_test.dart` |
| 80 | `astrology/dasha/mudda.py` | 91 | `astrology/constants.py`, `astrology/panchanga/panchanga.py` | `lib/astrology/dasha/mudda.dart` | parity-verified | `test/astrology/layer6_parity_test.dart` (`get_nakshatra_info` from `panchanga.py` ported alongside) |
| 81 | `astrology/points.py` | 3 | `astrology/horoscope/points.py` | `lib/astrology/points.dart` | parity-verified | re-export of `horoscope/points.dart` |
| 82 | `astrology/shadbala.py` | 3 | `astrology/strengths/shadbala.py` | `lib/astrology/shadbala.dart` | parity-verified | re-export of `strengths/shadbala.dart` |
| 83 | `astrology/strengths/avasthas.py` | 560 | `astrology/constants.py`, `astrology/core.py`, `astrology/horoscope/relationships.py`, `astrology/panchanga/panchanga.py`, `astrology/utils.py`, `astronomy/sun_times.py` | `lib/astrology/strengths/avasthas.dart` | parity-verified | `test/astrology/layer7_parity_test.dart` |
| 84 | `astrology/yogas/engine.py` | 8,763 | `astrology/constants.py`, `astrology/core.py`, `astrology/horoscope/aspects.py`, `astrology/horoscope/divisional.py`, `astrology/jaimini/__init__.py`, `astrology/panchanga/panchanga.py`, `astrology/utils.py` | `lib/astrology/yogas/engine.dart` | in progress at 733e3fd: parity-verified for `verify_chart` context (lines 470-560), Mahapurusha and planet-condition helpers (1117-1413), Lakshmi to Kalpadruma (1414-2573), Neechabhanga to Pasha (2574-3578), Maala/Sarpa/Dala and Nabhasa precedence helpers (4822-4981), `_get_arudha_lagna` (6920-6945), `_gh_arudha_sign` (251-313), the BPHS 36 / PD 6 helpers (8524-8760), Khadga to Kalanidhi with the Argala family and Jaimini Raja Yoga (3580-4821, `engine_checks_a.dart`), `_bd_is_day`, Jaimini Kemadruma to Daridra 11th lord with the arishta option table and shashtyamsha helpers (4982-6040, `engine_checks_b1.dart`) and Pravrajya to Jaimini Daridra, including `_check_parajata` and the arishta-bhanga branches (6041-6919, `engine_checks_b2.dart`; Vishti karana from `lib/src/engine/bhadra.dart`); Sreemanta to Gauri, including the Lomasa varga counts, Bhava yogas and the Tajika pair checks, and `_tajika_canonical` over `lib/astrology/tajika/configurations.dart` (6946-8523, `engine_checks_b3.dart`, golden section 9, with targeted charts under which the rarely formed section 8 and 9 checks form); the `_gh_*` helpers (88-250) are in `engine_gh.dart`. Checks removed from Python at 733e3fd are kept in `lib/astrology/yogas/engine_retired.dart` and not dispatched. Not yet ported: `check_library` dispatcher (638-1116) and the `verify_chart` result loop (561-637); yoga JSON descriptions added in 037dcdd | `test/astrology/yoga_engine_parity_test.dart` |
| 85 | `astrology/dasha/engine.py` | 2,420 | `astrology/constants.py`, `astrology/core.py`, `astrology/horoscope/divisional.py`, `astrology/horoscope/points.py`, `astrology/jaimini/engine.py`, `astrology/jaimini/longevity.py`, `astrology/utils.py` | `lib/astrology/dasha/engine.dart` | not started | - |
| 86 | `astrology/dasha/__init__.py` | 115 | `astrology/dasha/engine.py`, `astrology/dasha/mudda.py` | `-` | not started | - |
| 87 | `astrology/chart_generation.py` | 207 | `astrology/horoscope/bhava_chalit.py`, `astrology/horoscope/divisional.py`, `astrology/horoscope/points.py`, `astrology/planetary_status.py`, `astrology/yogas/engine.py`, `astronomy/ephemeris.py`, `astronomy/retro_combust.py`, `exporters/json_exporter.py` | `lib/astrology/chart_generation.dart` | not started | - |
| 88 | `astrology/debug_set.py` | 37 | `main.py` | `lib/astrology/debug_set.dart` | not started | - |

### Layer 5 Systems

| # | Python file | Lines | Imports (in-project) | Target Dart file | Status | Parity test |
|---|---|---:|---|---|---|---|
| 89 | `astrology/bhrigu/__init__.py` | 0 | - | `-` | n/a (package marker) | - |
| 90 | `astrology/jaimini/yogas.py` | 93 | `astrology/constants.py` | `lib/astrology/jaimini/yogas.dart` | not started (no Dart file yet) | - |
| 91 | `astrology/lalkitab/__init__.py` | 0 | - | `-` | n/a (package marker) | - |
| 92 | `astrology/lalkitab/debts.py` | 198 | `astrology/constants.py` | `lib/astrology/lalkitab/debts.dart` | not started | - |
| 93 | `astrology/nadi/panchapakshi.py` | 139 | `astrology/constants.py` | `lib/astrology/nadi/panchapakshi.dart` | not started | - |
| 94 | `astrology/nadi_systems/core.py` | 70 | `astrology/constants.py` | `lib/astrology/nadi_systems/core.dart` | not started | - |
| 95 | `astrology/satyacharya/__init__.py` | 0 | - | `-` | n/a (package marker) | - |
| 96 | `astrology/tajika/patyayini.py` | 84 | - | `lib/astrology/tajika/patyayini.dart` | not started | - |
| 97 | `astrology/tajika/sahams.py` | 150 | - | `lib/astrology/tajika/sahams.dart` | not started | - |
| 98 | `astrology/tajika/yogas.py` | 613 | `astrology/constants.py` | `lib/astrology/tajika/yogas.dart` | not started | - |
| 143 | `astrology/tajika/configurations.py` | 872 | - | `lib/astrology/tajika/configurations.dart` | parity-verified | `test/astrology/tajika_config_parity_test.dart` (kuttha contact lists compared sorted: Python builds them from sets) |
| 99 | `astrology/bhrigu/engine.py` | 136 | `astrology/constants.py`, `astrology/core.py` | `lib/astrology/bhrigu/engine.dart` | not started | - |
| 100 | `astrology/jaimini/lagnas.py` | 212 | `astrology/constants.py`, `astrology/core.py` | `lib/astrology/jaimini/lagnas.dart` | not started | - |
| 101 | `astrology/kp/aspects.py` | 79 | `astrology/core.py`, `astrology/horoscope/aspects.py` | `lib/astrology/kp/aspects.dart` | not started | - |
| 102 | `astrology/nadi_systems/non_sage_nadi.py` | 84 | `astrology/constants.py`, `astrology/nadi_systems/core.py`, `astronomy/ephemeris.py` | `lib/astrology/nadi_systems/non_sage_nadi.dart` | not started | - |
| 103 | `astrology/jaimini/engine.py` | 272 | `astrology/constants.py`, `astrology/utils.py`, `astronomy/ephemeris.py` | `lib/astrology/jaimini/engine.dart` | parity-verified | `test/astrology/layer8_parity_test.dart` |
| 104 | `astrology/nadi/transits.py` | 333 | `astrology/constants.py`, `astrology/utils.py` | `lib/astrology/nadi/transits.dart` | not started | - |
| 105 | `astrology/jaimini/transits.py` | 393 | `astrology/constants.py`, `astrology/jaimini/engine.py`, `astrology/jaimini/longevity.py` | `lib/astrology/jaimini/transits.dart` | not started | - |
| 106 | `astrology/nadi/engine.py` | 66 | `astrology/constants.py`, `astrology/nadi/transits.py` | `lib/astrology/nadi/engine.dart` | parity-verified | `test/astrology/layer5_parity_test.dart` |
| 107 | `astrology/satyacharya/engine.py` | 232 | `astrology/constants.py`, `astrology/core.py`, `astrology/horoscope/divisional.py`, `astrology/panchanga/panchanga.py`, `astrology/rashmi/engine.py`, `astrology/strengths/shadbala.py` | `lib/astrology/satyacharya/engine.dart` | not started | - |
| 108 | `astrology/jaimini/__init__.py` | 54 | `astrology/jaimini/engine.py`, `astrology/jaimini/transits.py` | `-` | not started | - |
| 109 | `astrology/nadi/__init__.py` | 27 | `astrology/nadi/engine.py`, `astrology/nadi/transits.py` | `-` | n/a (package marker) | - |
| 110 | `astrology/jaimini/strength.py` | 156 | `astrology/constants.py`, `astrology/jaimini/__init__.py`, `astrology/utils.py` | `lib/astrology/jaimini/strength.dart` | not started | - |
| 111 | `astrology/jaimini/longevity.py` | 269 | `astrology/constants.py`, `astrology/jaimini/__init__.py`, `astrology/jaimini/strength.py`, `astrology/utils.py` | `lib/astrology/jaimini/longevity.dart` | not started | - |
| 112 | `astrology/kp/engine.py` | 519 | `astrology/constants.py`, `astrology/kp/aspects.py`, `astrology/panchanga/panchanga.py`, `astrology/utils.py`, `astronomy/__init__.py`, `astronomy/ephemeris.py`, `astronomy/jme_compat.py`, `astronomy/sun_times.py`, `config.py` | `lib/astrology/kp/engine.dart` | not started | - |
| 113 | `astrology/nadi/timing.py` | 132 | `astrology/constants.py`, `astronomy/__init__.py`, `astronomy/ephemeris.py`, `astronomy/jme_compat.py`, `config.py` | `lib/astrology/nadi/timing.dart` | not started | - |
| 114 | `astrology/nadi_systems/sage_nadi.py` | 308 | `astrology/constants.py`, `astrology/horoscope/divisional.py`, `astrology/nadi_systems/core.py`, `astrology/panchanga/panchanga.py`, `astrology/utils.py`, `astronomy/ephemeris.py`, `config.py` | `lib/astrology/nadi_systems/sage_nadi.dart` | not started | - |
| 115 | `astrology/tajika/engine.py` | 544 | `astrology/constants.py`, `astrology/core.py`, `astronomy/__init__.py`, `astronomy/jme_compat.py`, `astronomy/sun_times.py`, `config.py` | `lib/astrology/tajika/engine.dart` | not started | - |
| 116 | `astrology/kp/__init__.py` | 24 | `astrology/kp/engine.py` | `-` | n/a (package marker) | - |
| 117 | `astrology/lalkitab/engine.py` | 221 | `astrology/constants.py`, `astrology/core.py`, `astrology/tajika/engine.py`, `astronomy/ephemeris.py` | `lib/astrology/lalkitab/engine.dart` | not started | - |
| 118 | `astrology/nadi_systems/__init__.py` | 85 | `astrology/constants.py`, `astrology/nadi_systems/non_sage_nadi.py`, `astrology/nadi_systems/sage_nadi.py` | `-` | not started | - |
| 119 | `astrology/tajika/__init__.py` | 24 | `astrology/tajika/engine.py` | `-` | n/a (package marker) | - |

### Layer 6 Reports and advanced

| # | Python file | Lines | Imports (in-project) | Target Dart file | Status | Parity test |
|---|---|---:|---|---|---|---|
| 120 | `astrology/advanced_transit_dasha.py` | 1,105 | `astrology/constants.py` | `lib/astrology/advanced_transit_dasha.dart` | parity-verified | `test/astrology/layer3_parity_test.dart` "advanced_transit_dasha.py" |
| 121 | `astrology/divination/anka_yantra.py` | 330 | `astrology/constants.py` | `lib/astrology/divination/anka_yantra.dart` | not started | - |
| 122 | `astrology/divination/numerology.py` | 112 | - | `lib/astrology/divination/numerology.dart` | not started | - |
| 123 | `astrology/divination/prashna.py` | 242 | `astrology/constants.py` | `lib/astrology/divination/prashna.dart` | not started | - |
| 124 | `astrology/medical/samudrika.py` | 132 | `astrology/constants.py` | `lib/astrology/medical/samudrika.dart` | not started | - |
| 125 | `astrology/medical/svara.py` | 262 | `astrology/constants.py` | `lib/astrology/medical/svara.dart` | not started | - |
| 126 | `astrology/mundane/vastu.py` | 200 | `astrology/constants.py` | `lib/astrology/mundane/vastu.dart` | not started | - |
| 127 | `astrology/transit_vedha.py` | 376 | `astrology/constants.py` | `lib/astrology/transit_vedha.dart` | not started | - |
| 128 | `astrology/mundane/samhita.py` | 424 | `astrology/constants.py`, `astrology/runtime_clock.py` | `lib/astrology/mundane/samhita.dart` | not started | - |
| 129 | `astrology/medical/ayurveda.py` | 360 | `astrology/constants.py`, `astrology/core.py`, `astrology/horoscope/aspects.py`, `astrology/horoscope/divisional.py`, `astrology/strengths/combustion.py`, `astrology/utils.py` | `lib/astrology/medical/ayurveda.dart` | not started | - |
| 130 | `astrology/medical/gemology.py` | 216 | `astrology/constants.py`, `astrology/core.py`, `astrology/horoscope/aspects.py`, `astrology/strengths/combustion.py`, `astrology/utils.py` | `lib/astrology/medical/gemology.dart` | not started | - |
| 131 | `astrology/medical/longevity.py` | 577 | `astrology/constants.py`, `astrology/core.py`, `astrology/horoscope/divisional.py`, `astrology/utils.py` | `lib/astrology/medical/longevity.dart` | not started | - |
| 132 | `astrology/mundane/sakuna.py` | 201 | `astrology/constants.py`, `astrology/panchanga/muhurta/__init__.py`, `astrology/panchanga/panchanga.py`, `astronomy/ephemeris.py`, `astronomy/sun_times.py` | `lib/astrology/mundane/sakuna.dart` | not started | - |
| 133 | `astrology/medical/death_prediction.py` | 1,303 | `astrology/constants.py`, `astrology/core.py`, `astrology/doshas/engine.py`, `astrology/horoscope/divisional.py`, `astrology/horoscope/points.py`, `astrology/strengths/avasthas.py`, `astrology/strengths/combustion.py` | `lib/astrology/medical/death_prediction.dart` | not started | - |
| 134 | `astrology/relationship/master_engine.py` | 4,660 | `astrology/constants.py`, `astrology/core.py`, `astrology/horoscope/divisional.py`, `astrology/jaimini/engine.py`, `astrology/knowledge/houses.py`, `astrology/knowledge/nakshatras.py`, `astrology/knowledge/planets.py`, `astrology/knowledge/signs.py`, `astrology/runtime_clock.py`, `astrology/strengths/combustion.py`, `astrology/tajika/engine.py`, `astrology/utils.py`, `astrology/yogas/engine.py`, `astronomy/__init__.py`, `astronomy/jme_compat.py` | `lib/astrology/relationship/master_engine.dart` | not started | - |
| 135 | `astrology/relationship/__init__.py` | 28 | `astrology/relationship/master_engine.py` | `-` | n/a (package marker) | - |
| 140 | `astrology/matchmaking/engine.py` | 1,889 | - (reads `astrology/matchmaking/data/*.csv`) | `lib/astrology/matchmaking/engine.dart` | not started | - |
| 141 | `astrology/matchmaking/chart_input.py` | 65 | `astrology/matchmaking/engine.py`, `astrology/zodiac_division.py` | `lib/astrology/matchmaking/chart_input.dart` | parity-verified | `test/astrology/layer5_parity_test.dart` |
| 142 | `astrology/matchmaking/__init__.py` | 21 | `astrology/matchmaking/chart_input.py`, `astrology/matchmaking/engine.py` | `-` | n/a (package marker) | - |

### Layer 7 App shell (replaced by the Flutter UI)

| # | Python file | Lines | Imports (in-project) | Target Dart file | Status | Parity test |
|---|---|---:|---|---|---|---|
| 136 | `exporters/__init__.py` | 0 | - | `-` | n/a (package marker) | - |
| 137 | `exporters/json_exporter.py` | 405 | `astrology/constants.py`, `astrology/horoscope/bhava_chalit.py`, `astrology/horoscope/divisional.py`, `astrology/knowledge/planets.py`, `astrology/panchanga/panchanga.py`, `astrology/planetary_status.py`, `astronomy/ephemeris.py`, `config.py` | `lib/astrology/exporters/json_exporter.dart` | not ported (UI/CLI) | - |
| 138 | `web_ui/server.py` | 331 | `astrology/chart_generation.py`, `astrology/constants.py`, `astronomy/__init__.py`, `astronomy/jme_compat.py`, `config.py` | `lib/astrology/web_ui/server.dart` | not ported (UI/CLI) | - |
| 139 | `main.py` | 2,879 | `astrology/ashtakavarga/engine.py`, `astrology/astronomy/surya_siddhanta.py`, `astrology/bhrigu/engine.py`, `astrology/constants.py`, `astrology/core.py`, `astrology/dasha/__init__.py`, `astrology/dasha/engine.py`, `astrology/divination/anka_yantra.py`, `astrology/divination/numerology.py`, `astrology/divination/prashna.py`, `astrology/doshas/__init__.py`, `astrology/horoscope/aspects.py`, `astrology/horoscope/bhava_chalit.py`, `astrology/horoscope/divisional.py`, `astrology/horoscope/horoscope.py`, `astrology/horoscope/points.py`, `astrology/horoscope/varga_deities.py`, `astrology/horoscope/vastu_math.py`, `astrology/jaimini/__init__.py`, `astrology/jaimini/engine.py`, `astrology/jaimini/lagnas.py`, `astrology/jaimini/longevity.py`, `astrology/jaimini/yogas.py`, `astrology/kp/__init__.py`, `astrology/kp/aspects.py`, `astrology/kp/engine.py`, `astrology/lalkitab/debts.py`, `astrology/lalkitab/engine.py`, `astrology/medical/ayurveda.py`, `astrology/medical/death_prediction.py`, `astrology/medical/gemology.py`, `astrology/medical/longevity.py`, `astrology/medical/samudrika.py`, `astrology/medical/svara.py`, `astrology/mundane/sakuna.py`, `astrology/mundane/samhita.py`, `astrology/mundane/vastu.py`, `astrology/nadi/__init__.py`, `astrology/nadi/panchapakshi.py`, `astrology/nadi/timing.py`, `astrology/nadi_systems/__init__.py`, `astrology/nadi_systems/core.py`, `astrology/panchanga/dharma_sindhu.py`, `astrology/panchanga/muhurta/__init__.py`, `astrology/panchanga/muhurta_chintamani.py`, `astrology/panchanga/output_generator.py`, `astrology/panchanga/panchang_service.py`, `astrology/panchanga/panchanga.py`, `astrology/panchanga/parity_outputs.py`, `astrology/panchanga/sankranti.py`, `astrology/planetary_status.py`, `astrology/relationship/master_engine.py`, `astrology/runtime_clock.py`, `astrology/satyacharya/engine.py`, `astrology/strengths/avasthas.py`, `astrology/strengths/combustion.py`, `astrology/strengths/shadbala.py`, `astrology/tajika/engine.py`, `astrology/tajika/patyayini.py`, `astrology/tajika/yogas.py`, `astrology/transit_vedha.py`, `astrology/utils.py`, `astrology/yogas/engine.py`, `astronomy/__init__.py`, `astronomy/eclipse_service.py`, `astronomy/ephemeris.py`, `astronomy/jme_compat.py`, `astronomy/retro_combust.py`, `astronomy/sun_times.py`, `config.py`, `exporters/json_exporter.py` | `lib/astrology/main.dart` | not ported (UI/CLI) | - |
