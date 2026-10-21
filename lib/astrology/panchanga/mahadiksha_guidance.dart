/// Port of `astrology/panchanga/mahadiksha_guidance.py`.
library;

import '../core/py_compat.dart';

abstract final class MahadikshaGuidance {
  static Map<String, Object> rules() => {
        'type': 'ritual_guidance',
        'calendar_event': false,
        'guidance_key': 'mahadiksha',
        'prohibitions': <String>[
          'guru_asta',
          'shukra_asta',
          'adhika_masa',
          'varsha_ritu',
        ],
        'exceptions': <String>[
          'eclipse_exception_for_eclipse_related_diksha',
        ],
        'notes': <String>[
          'This is initiation guidance and is intentionally not emitted as a festival or vrat date.',
          'Use this alongside graha asta, masa, ritu, and eclipse context when a Mahadiksha election is requested.',
        ],
      };

  static Map<String, Object?> evaluate(Map<String, Object?> context) {
    final rules = MahadikshaGuidance.rules();
    var blocking = <String>[];
    for (final key in rules['prohibitions']! as List<String>) {
      if (pyTruthy(context.containsKey(key) ? context[key] : false)) {
        blocking.add(key);
      }
    }

    const exceptionKey = 'eclipse_exception_for_eclipse_related_diksha';
    final hasEclipseException =
        context.containsKey(exceptionKey) ? context[exceptionKey] : false;
    if (pyTruthy(hasEclipseException)) {
      blocking = [
        for (final key in blocking)
          if (key != 'guru_asta' && key != 'shukra_asta') key,
      ];
    }

    return <String, Object?>{
      ...rules,
      'eligible': blocking.isEmpty,
      'blocking_conditions': blocking,
      'exception_applied': hasEclipseException,
    };
  }
}
