import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nirnay_flutter/main.dart';
import 'package:nirnay_flutter/src/settings/app_settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('shows fallback screen when service is unavailable',
      (WidgetTester tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    const timezoneChannel = MethodChannel('flutter_timezone');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(timezoneChannel, (call) async {
      if (call.method == 'getLocalTimezone') {
        return 'Asia/Kolkata';
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(timezoneChannel, null);
    });

    final settingsController = await AppSettingsController.load();

    await tester.pumpWidget(
      MaterialApp(
        home: MainDashboard(
          panchangService: null,
          settingsController: settingsController,
        ),
      ),
    );

    expect(find.textContaining('Failed to load Native'), findsOneWidget);
  });
}
