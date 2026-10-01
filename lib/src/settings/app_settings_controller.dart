import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:nirnay_flutter/src/core/localization.dart';
import 'package:nirnay_flutter/src/settings/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettingsController extends ChangeNotifier {
  AppSettingsController._(this._prefs, this._settings);

  static const _settingsKey = 'nirnay_app_settings_v1';

  final SharedPreferences _prefs;
  AppSettings _settings;

  AppSettings get settings => _settings;

  static Future<AppSettingsController> load() async {
    final prefs = await SharedPreferences.getInstance();
    final rawTimezone = await _resolveTimezone();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) {
      return AppSettingsController._(
        prefs,
        AppSettings.defaults(timezone: rawTimezone),
      );
    }

    try {
      final decoded = _decode(raw);
      if (decoded is! Map) {
        throw const FormatException('Invalid settings payload');
      }
      final map = Map<String, Object?>.from(decoded);
      return AppSettingsController._(
        prefs,
        AppSettings.fromJson(map).copyWith(
          timezone: map['timezone'] as String? ?? rawTimezone,
        ),
      );
    } on Object catch (_) {
      return AppSettingsController._(
        prefs,
        AppSettings.defaults(timezone: rawTimezone),
      );
    }
  }

  static Object _decode(String raw) =>
      const JsonDecoder().convert(raw) as Object;

  static Future<String> _resolveTimezone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      return info.identifier;
    } on Object catch (_) {
      return 'Asia/Kolkata';
    }
  }

  Future<void> refreshDeviceTimezone() async {
    final timezone = await _resolveTimezone();
    await _update(_settings.copyWith(timezone: timezone));
  }

  Future<void> setLocation(double latitude, double longitude) async {
    await _update(_settings.copyWith(
      latitude: latitude,
      longitude: longitude,
    ));
  }

  Future<void> setMonthType(CalendarMonthType monthType) async {
    await _update(_settings.copyWith(monthType: monthType));
  }

  Future<void> setYearType(CalendarYearType yearType) async {
    await _update(_settings.copyWith(yearType: yearType));
  }

  Future<void> setThemeMode(ThemeMode themeMode) async {
    await _update(_settings.copyWith(themeMode: themeMode));
  }

  Future<void> setLocale(PanchangLocale locale) async {
    await _update(_settings.copyWith(locale: locale));
  }

  Future<void> _update(AppSettings next) async {
    _settings = next;
    await _prefs.setString(
      _settingsKey,
      const JsonEncoder().convert(_settings.toJson()),
    );
    notifyListeners();
  }
}
