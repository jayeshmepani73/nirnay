import 'dart:ffi';
import 'dart:io';

import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';

/// Shared JPL/CALCEPH bootstrap for CLI scripts.
///
/// Kernel preference:
/// 1. explicit override
/// 2. `JME_KERNEL_PATH`
/// 3. `assets/kernels/de440s.bsp`
/// 4. `assets/kernels/de440.bsp`
JmeEph createJplEngine({String? kernelPathOverride}) {
  final projectRoot = Directory.current.path;
  final kernelPath = _resolveKernelPath(kernelPathOverride, projectRoot);
  if (!File(kernelPath).existsSync()) {
    throw StateError(
      'JPL kernel not found at $kernelPath. '
      'Set JME_KERNEL_PATH or place de440s.bsp under assets/kernels/.',
    );
  }

  // Preload desktop runtimes so JME can resolve CALCEPH symbols.
  // Prefer project-bundled copies (synced from jpl_moshier_ephemeris_dart).
  final jmeCandidates = <String>[
    if ((Platform.environment['JME_LIBRARY_PATH'] ?? '').isNotEmpty)
      Platform.environment['JME_LIBRARY_PATH']!,
    '$projectRoot/libs/linux-x64/libjme.so',
    '$projectRoot/linux/libjme.so',
    '$projectRoot/../jpl_moshier_ephemeris_dart/libs/linux-x64/libjme.so',
  ];
  final calcephCandidates = <String>[
    if ((Platform.environment['JME_CALCEPH_LIBRARY_PATH'] ?? '').isNotEmpty)
      Platform.environment['JME_CALCEPH_LIBRARY_PATH']!,
    '$projectRoot/libs/linux-x64/libcalceph.so',
    '$projectRoot/linux/libcalceph.so',
    '$projectRoot/../jpl_moshier_ephemeris_dart/libs/linux-x64/libcalceph.so',
  ];

  String? loadedCalceph;
  for (final path in calcephCandidates) {
    if (File(path).existsSync()) {
      DynamicLibrary.open(path);
      loadedCalceph = path;
      break;
    }
  }
  String? loadedJme;
  for (final path in jmeCandidates) {
    if (File(path).existsSync()) {
      // JmeEph() also opens libjme; pre-open is fine for path validation/logs.
      loadedJme = path;
      break;
    }
  }

  // ignore: avoid_print
  print('JPL bootstrap: libjme=${loadedJme ?? "(loader default)"}');
  // ignore: avoid_print
  print('JPL bootstrap: libcalceph=${loadedCalceph ?? "(loader default)"}');

  final jme = JmeEph();
  jme.configureEngine('JPL', jplFile: File(kernelPath).absolute.path);
  // ignore: avoid_print
  print('JPL bootstrap: ENGINE=JPL kernel=${File(kernelPath).absolute.path}');
  return jme;
}

String _resolveKernelPath(String? override, String projectRoot) {
  if (override != null && override.isNotEmpty) {
    return override;
  }
  final fromEnv = Platform.environment['JME_KERNEL_PATH'];
  if (fromEnv != null && fromEnv.isNotEmpty) {
    return fromEnv;
  }
  final candidates = <String>[
    '$projectRoot/assets/kernels/de440s.bsp',
    '$projectRoot/assets/kernels/de440.bsp',
    '$projectRoot/../jpl_moshier_ephemeris_dart/de440s.bsp',
    '$projectRoot/../jpl_moshier_ephemeris_dart/de440.bsp',
    'assets/kernels/de440s.bsp',
    'assets/kernels/de440.bsp',
  ];
  for (final path in candidates) {
    if (File(path).existsSync()) {
      return path;
    }
  }
  return '$projectRoot/assets/kernels/de440s.bsp';
}
