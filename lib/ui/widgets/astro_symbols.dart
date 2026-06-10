import 'package:flutter/material.dart';

class ObservanceVisual {
  const ObservanceVisual({
    required this.icon,
    required this.foregroundColor,
    required this.backgroundColor,
  });

  final IconData icon;
  final Color foregroundColor;
  final Color backgroundColor;
}

class AstroSymbols {
  static const Map<String, String> zodiacs = {
    'Aries': '♈',
    'Taurus': '♉',
    'Gemini': '♊',
    'Cancer': '♋',
    'Leo': '♌',
    'Virgo': '♍',
    'Libra': '♎',
    'Scorpio': '♏',
    'Sagittarius': '♐',
    'Capricorn': '♑',
    'Aquarius': '♒',
    'Pisces': '♓'
  };

  static IconData getMoonPhaseIcon(int tithiIndex) {
    if (tithiIndex == 15) return Icons.brightness_1_rounded;
    if (tithiIndex == 30) return Icons.brightness_1_rounded;
    if (tithiIndex > 15) {
      if (tithiIndex < 20) return Icons.brightness_4_rounded;
      if (tithiIndex < 25) return Icons.contrast_rounded;
      return Icons.brightness_2_rounded;
    } else {
      if (tithiIndex < 5) return Icons.brightness_3_rounded;
      if (tithiIndex < 10) return Icons.contrast_rounded;
      return Icons.brightness_4_rounded;
    }
  }

  static Color getMoonPhaseColor(BuildContext context, int tithiIndex) {
    final scheme = Theme.of(context).colorScheme;
    if (tithiIndex == 30) {
      return scheme.onSurface;
    }
    if (tithiIndex == 15) {
      return scheme.tertiary;
    }
    return scheme.onSurfaceVariant;
  }

  static Widget buildMoonPhaseBadge(
    BuildContext context,
    int tithiIndex, {
    double size = 30,
    Color? backgroundColor,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size + 14,
      height: size + 14,
      decoration: BoxDecoration(
        color:
            backgroundColor ?? scheme.primaryContainer.withValues(alpha: 0.3),
        shape: BoxShape.circle,
      ),
      child: Icon(
        getMoonPhaseIcon(tithiIndex),
        size: size,
        color: getMoonPhaseColor(context, tithiIndex),
      ),
    );
  }

  static ObservanceVisual getObservanceVisual(
    BuildContext context,
    String name,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final lower = name.toLowerCase();
    if (lower.contains('ekadashi')) {
      return ObservanceVisual(
        icon: Icons.spa_rounded,
        foregroundColor: scheme.tertiary,
        backgroundColor: scheme.tertiaryContainer,
      );
    }
    if (lower.contains('amavas') || lower.contains('amasa')) {
      return ObservanceVisual(
        icon: Icons.dark_mode_rounded,
        foregroundColor: scheme.onInverseSurface,
        backgroundColor: scheme.inverseSurface,
      );
    }
    if (lower.contains('purnima')) {
      return ObservanceVisual(
        icon: Icons.brightness_1_rounded,
        foregroundColor: scheme.primary,
        backgroundColor: scheme.primaryContainer,
      );
    }
    if (lower.contains('jayanti')) {
      return ObservanceVisual(
        icon: Icons.auto_awesome_rounded,
        foregroundColor: scheme.primary,
        backgroundColor: scheme.primaryContainer,
      );
    }
    if (lower.contains('yatra')) {
      return ObservanceVisual(
        icon: Icons.flag_rounded,
        foregroundColor: scheme.error,
        backgroundColor: scheme.errorContainer,
      );
    }
    if (lower.contains('shiv')) {
      return ObservanceVisual(
        icon: Icons.change_history_rounded,
        foregroundColor: scheme.secondary,
        backgroundColor: scheme.secondaryContainer,
      );
    }
    if (lower.contains('ganesh')) {
      return ObservanceVisual(
        icon: Icons.temple_hindu_rounded,
        foregroundColor: scheme.tertiary,
        backgroundColor: scheme.tertiaryContainer,
      );
    }
    if (lower.contains('krishna')) {
      return ObservanceVisual(
        icon: Icons.music_note_rounded,
        foregroundColor: scheme.primary,
        backgroundColor: scheme.primaryContainer,
      );
    }
    if (lower.contains('navratri')) {
      return ObservanceVisual(
        icon: Icons.local_florist_rounded,
        foregroundColor: scheme.error,
        backgroundColor: scheme.errorContainer,
      );
    }
    return ObservanceVisual(
      icon: Icons.auto_awesome_rounded,
      foregroundColor: scheme.secondary,
      backgroundColor: scheme.secondaryContainer,
    );
  }

  static IconData getIconForTab(int index) {
    switch (index) {
      case 0:
        return Icons.wb_sunny_rounded;
      case 1:
        return Icons.calendar_month_rounded;
      case 2:
        return Icons.festival_rounded;
      case 3:
        return Icons.self_improvement_rounded;
      case 4:
        return Icons.dark_mode_rounded;
      default:
        return Icons.home;
    }
  }
}
