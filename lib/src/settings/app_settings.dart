import 'package:flutter/material.dart';

enum CalendarMonthType { amanta, purnimanta }

enum CalendarYearType {
  vikramSamvat,
  gujaratiSamvat,
  sakaSamvat,
  kaliSamvat,
}

extension CalendarMonthTypeX on CalendarMonthType {
  String get label => switch (this) {
        CalendarMonthType.amanta => 'Amanta',
        CalendarMonthType.purnimanta => 'Purnimanta',
      };
}

extension CalendarYearTypeX on CalendarYearType {
  String get label => switch (this) {
        CalendarYearType.vikramSamvat => 'Vikram Samvat',
        CalendarYearType.gujaratiSamvat => 'Gujarati Samvat',
        CalendarYearType.sakaSamvat => 'Saka Samvat',
        CalendarYearType.kaliSamvat => 'Kali Samvat',
      };
}

extension ThemeModeLabelX on ThemeMode {
  String get label => switch (this) {
        ThemeMode.system => 'System',
        ThemeMode.light => 'Light',
        ThemeMode.dark => 'Dark',
      };
}

class AppSettings {
  const AppSettings({
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.monthType,
    required this.yearType,
    required this.themeMode,
  });

  static const defaultLatitude = 23.2472446;
  static const defaultLongitude = 69.668339;

  final double latitude;
  final double longitude;
  final String timezone;
  final CalendarMonthType monthType;
  final CalendarYearType yearType;
  final ThemeMode themeMode;

  AppSettings copyWith({
    double? latitude,
    double? longitude,
    String? timezone,
    CalendarMonthType? monthType,
    CalendarYearType? yearType,
    ThemeMode? themeMode,
  }) {
    return AppSettings(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timezone: timezone ?? this.timezone,
      monthType: monthType ?? this.monthType,
      yearType: yearType ?? this.yearType,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, Object> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'timezone': timezone,
      'monthType': monthType.name,
      'yearType': yearType.name,
      'themeMode': themeMode.name,
    };
  }

  factory AppSettings.fromJson(Map<String, Object?> json) {
    CalendarMonthType parseMonthType(Object? raw) {
      return CalendarMonthType.values.firstWhere(
        (value) => value.name == raw,
        orElse: () => CalendarMonthType.amanta,
      );
    }

    CalendarYearType parseYearType(Object? raw) {
      return CalendarYearType.values.firstWhere(
        (value) => value.name == raw,
        orElse: () => CalendarYearType.gujaratiSamvat,
      );
    }

    ThemeMode parseThemeMode(Object? raw) {
      return ThemeMode.values.firstWhere(
        (value) => value.name == raw,
        orElse: () => ThemeMode.system,
      );
    }

    return AppSettings(
      latitude: (json['latitude'] as num?)?.toDouble() ?? defaultLatitude,
      longitude: (json['longitude'] as num?)?.toDouble() ?? defaultLongitude,
      timezone: (json['timezone'] as String?) ?? 'Asia/Kolkata',
      monthType: parseMonthType(json['monthType']),
      yearType: parseYearType(json['yearType']),
      themeMode: parseThemeMode(json['themeMode']),
    );
  }

  static AppSettings defaults({required String timezone}) {
    return AppSettings(
      latitude: defaultLatitude,
      longitude: defaultLongitude,
      timezone: timezone,
      monthType: CalendarMonthType.amanta,
      yearType: CalendarYearType.gujaratiSamvat,
      themeMode: ThemeMode.system,
    );
  }
}
