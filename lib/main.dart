import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/src/settings/app_settings.dart';
import 'package:nirnay_flutter/src/settings/app_settings_controller.dart';
import 'package:nirnay_flutter/src/services/view_cache_store.dart';
import 'package:nirnay_flutter/ui/screens/home_screen.dart';
import 'package:nirnay_flutter/ui/theme/app_theme.dart';
import 'package:nirnay_flutter/ui/screens/more_menu_screen.dart';
import 'package:nirnay_flutter/ui/widgets/twilight_phases_card.dart';
import 'package:nirnay_flutter/ui/widgets/solar_transits_card.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

const String _festivalCacheNamespace = 'observances_festivals_v8';
const String _vratCacheNamespace = 'observances_vrats_v8';
const String _monthCacheNamespace = 'calendar_months_v4';
const String _todayCacheNamespace = 'today_v2';

Future<String> _extractJplKernel() async {
  final directory = await getApplicationDocumentsDirectory();
  final path = '${directory.path}/de440s.bsp';
  final file = File(path);

  const int expectedSize = 32726016; // de440s.bsp actual byte size

  bool needsExtraction = true;
  if (await file.exists()) {
    final size = await file.length();
    if (size >= expectedSize) {
      needsExtraction = false;
    } else {
      print('Main: Corrupt kernel detected (${size} bytes), re-extracting...');
      await file.delete();
    }
  }

  if (needsExtraction) {
    print('Main: Extracting JPL kernel to local storage...');
    final byteData = await rootBundle.load('assets/kernels/de440s.bsp');
    final buffer = byteData.buffer.asUint8List();
    // Use a temp file for atomic swap
    final tempFile = File('${path}.tmp');
    await tempFile.writeAsBytes(buffer, flush: true);
    await tempFile.rename(path);
    print('Main: Extraction complete.');
  }

  return path;
}

void main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  PanchangService? service;
  String? kernelPath;
  try {
    kernelPath = await _extractJplKernel();
    final jme = JmeEph();
    try {
      jme.configureEngine('JPL', jplFile: kernelPath);
      print('Main: Initialized JPL Engine');
    } catch (e) {
      throw StateError('JPL engine initialization failed: $e');
    }
    service = PanchangService(jme);
  } catch (e, st) {
    print('Failed to initialize PanchangService: $e');
    print(st);
  }

  AppSettingsController? settingsController;
  try {
    settingsController = await AppSettingsController.load();

    // BACKGROUND PRE-CALCULATION (Frees splash screen immediately)
    if (service != null) {
      Future.microtask(() async {
        final settings = settingsController!.settings;
        final year = DateTime.now().year;

        try {
          // 1. Warm up festivals
          final Map<String, dynamic> festivals =
              await PanchangService.computeTask<Map<String, dynamic>>(
            'festivals',
            {
              'year': year,
              'latitude': settings.latitude,
              'longitude': settings.longitude,
            },
            kernelPath,
          );
          await viewCacheStore.writeJson(
              _festivalCacheNamespace, year.toString(), festivals);

          // 2. Warm up vrats
          final Map<String, dynamic> vrats =
              await PanchangService.computeTask<Map<String, dynamic>>(
            'vrats',
            {
              'year': year,
              'latitude': settings.latitude,
              'longitude': settings.longitude,
            },
            kernelPath,
          );
          await viewCacheStore.writeJson(
              _vratCacheNamespace, year.toString(), vrats);

          // 3. Warm up months (prev, current, next)
          final nowMonth = DateTime.now();
          final currentMonth = DateTime(nowMonth.year, nowMonth.month);
          final prevMonth = DateTime(nowMonth.year, nowMonth.month - 1);
          final nextMonth = DateTime(nowMonth.year, nowMonth.month + 1);

          for (final dt in [currentMonth, prevMonth, nextMonth]) {
            final key =
                '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}';
            final computed =
                await PanchangService.computeTask<Map<String, dynamic>>(
              'month',
              {
                'year': dt.year,
                'month': dt.month,
                'latitude': settings.latitude,
                'longitude': settings.longitude,
                'monthType': settings.monthType.name,
                'yearType': settings.yearType.name,
              },
              kernelPath,
            );
            await viewCacheStore.writeJson(_monthCacheNamespace, key, computed);
          }
          print('Main: Background pre-calculation complete.');
        } catch (e) {
          print('Main: Background pre-calculation failed: $e');
        }
      });
    }
  } catch (e, st) {
    print('Failed to load AppSettingsController: $e');
    print(st);
    // Fallback to manual load if possible, or keep it null to show error UI.
  }

  runApp(
    NirnayApp(
      panchangService: service,
      settingsController: settingsController,
      jplKernelPath: kernelPath,
    ),
  );
}

class NirnayApp extends StatelessWidget {
  final PanchangService? panchangService;
  final AppSettingsController? settingsController;
  final String? jplKernelPath;

  const NirnayApp({
    super.key,
    required this.panchangService,
    required this.settingsController,
    this.jplKernelPath,
  });

  @override
  Widget build(BuildContext context) {
    if (settingsController == null) {
      FlutterNativeSplash.remove();
      return MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(
              'Failed to initialize application settings.\n'
              'Please check if the app has required permissions.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: settingsController!,
      builder: (context, _) {
        return MaterialApp(
          title: 'Nirnay',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: settingsController!.settings.themeMode,
          home: MainDashboard(
            panchangService: panchangService,
            settingsController: settingsController!,
            jplKernelPath: jplKernelPath,
          ),
        );
      },
    );
  }
}

class MainDashboard extends StatefulWidget {
  final PanchangService? panchangService;
  final AppSettingsController settingsController;
  final String? jplKernelPath;

  const MainDashboard({
    super.key,
    required this.panchangService,
    required this.settingsController,
    this.jplKernelPath,
  });

  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  int _currentIndex = 0;
  Map<String, dynamic>? _todayDataCache;
  DateTime? _lastCacheTime;

  static const _titles = [
    'Today',
    'Calendar',
    'More',
  ];

  bool _isTodayLoading = false;

  String _todayCacheKey(AppSettings settings, DateTime time) {
    final date = DateFormat('yyyy-MM-dd').format(time);
    final lat = settings.latitude.toStringAsFixed(4);
    final lon = settings.longitude.toStringAsFixed(4);
    return [
      date,
      lat,
      lon,
      settings.monthType.name,
      settings.yearType.name,
    ].join('_');
  }

  Future<void> _refreshTodayCache(AppSettings settings) async {
    if (widget.panchangService == null) return;

    final now = DateTime.now();
    // Cache for 1 minute in memory to prevent rapid state changes
    if (_todayDataCache != null &&
        _lastCacheTime != null &&
        now.difference(_lastCacheTime!).inMinutes < 1) {
      return;
    }

    if (_isTodayLoading) return;

    final todayCacheKey = _todayCacheKey(settings, now);
    final cached =
        await viewCacheStore.readMap(_todayCacheNamespace, todayCacheKey);
    if (cached != null && mounted) {
      setState(() {
        _todayDataCache = cached;
        _lastCacheTime = now;
      });
      FlutterNativeSplash.remove();
    }

    setState(() {
      _isTodayLoading = true;
    });

    try {
      final data = await PanchangService.computeTask<Map<String, dynamic>>(
        'today',
        {
          'latitude': settings.latitude,
          'longitude': settings.longitude,
          'time': now.toIso8601String(),
        },
        widget.jplKernelPath,
      );
      final normalizedData = await _mergeTodayMoonDataFromMonth(
        data,
        settings,
        now,
      );
      await viewCacheStore.writeJson(
        _todayCacheNamespace,
        todayCacheKey,
        normalizedData,
      );

      if (mounted) {
        setState(() {
          _todayDataCache = normalizedData;
          _lastCacheTime = now;
          _isTodayLoading = false;
        });
      }
      FlutterNativeSplash.remove();
    } catch (e) {
      print('Error refreshing today cache: $e');
      if (mounted) {
        setState(() {
          _isTodayLoading = false;
        });
      }
      FlutterNativeSplash.remove();
    }
  }

  Future<Map<String, dynamic>> _mergeTodayMoonDataFromMonth(
    Map<String, dynamic> todayData,
    AppSettings settings,
    DateTime now,
  ) async {
    final sunrisePanchang =
        todayData['sunrise_panchang'] as Map<String, dynamic>? ?? const {};

    final monthKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}';
    final isoDate = now.toIso8601String().split('T').first;
    final cachedMonth =
        await viewCacheStore.readMap(_monthCacheNamespace, monthKey);
    final monthData = cachedMonth ??
        await PanchangService.computeTask<Map<String, dynamic>>(
          'month',
          {
            'year': now.year,
            'month': now.month,
            'latitude': settings.latitude,
            'longitude': settings.longitude,
            'monthType': settings.monthType.name,
            'yearType': settings.yearType.name,
          },
          widget.jplKernelPath,
        );
    if (cachedMonth == null) {
      await viewCacheStore.writeJson(_monthCacheNamespace, monthKey, monthData);
    }
    final monthEntries =
        monthData[monthKey] as Map<String, dynamic>? ?? const {};
    final todayEntry =
        monthEntries[isoDate] as Map<String, dynamic>? ?? const {};
    if (todayEntry.isEmpty) {
      print('Today moon merge: no month entry for $isoDate in $monthKey');
      return todayData;
    }

    print('Today moon merge: month entry for $isoDate -> '
        'moonrise=${todayEntry['moonrise_iso'] ?? todayEntry['moonrise']} '
        'moonset=${todayEntry['moonset_iso'] ?? todayEntry['moonset']}');

    return {
      ...todayData,
      'hindu_calendar': {
        ...(todayData['hindu_calendar'] as Map<String, dynamic>? ?? const {}),
        ...(todayEntry['hindu_calendar'] as Map<String, dynamic>? ?? const {}),
      },
      'sunrise_panchang': {
        ...sunrisePanchang,
        'moonrise_time': todayEntry['moonrise_iso'] ?? todayEntry['moonrise'],
        'moonset_time': todayEntry['moonset_iso'] ?? todayEntry['moonset'],
      },
    };
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FlutterNativeSplash.remove();
    });
    _refreshTodayCache(widget.settingsController.settings);
  }

  @override
  void didUpdateWidget(MainDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _refreshTodayCache(widget.settingsController.settings);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.panchangService == null) {
      FlutterNativeSplash.remove();
      return Scaffold(
        appBar: AppBar(title: const Text('Initialization Error')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'Failed to load Native Astronomical Engine.\n\n'
              'Please ensure the app has required permissions and enough disk space.\n'
              'Try clearing app data or reinstalling.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: widget.settingsController,
      builder: (context, _) {
        final settings = widget.settingsController.settings;

        return Scaffold(
          appBar: AppBar(
            title: Text(_titles[_currentIndex]),
          ),
          body: _buildBody(settings),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.wb_sunny_rounded),
                label: 'Today',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_rounded),
                label: 'Month',
              ),
              NavigationDestination(
                icon: Icon(Icons.more_horiz_rounded),
                label: 'More',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(AppSettings settings) {
    final lat = settings.latitude;
    final lon = settings.longitude;
    final scheme = Theme.of(context).colorScheme;

    switch (_currentIndex) {
      case 0:
        if (_todayDataCache == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: scheme.primary),
                const SizedBox(height: 24),
                Text(
                  'Calculating Celestial Alignment...',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: scheme.secondary,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ],
            ),
          );
        }
        final todayData = _todayDataCache!;
        final dateStr = todayData['metadata']['time'].split('T')[0];
        final date = DateTime.tryParse(dateStr);
        final formattedDate = date != null
            ? DateFormat('EEEE, MMMM d, yyyy').format(date)
            : dateStr;

        return RefreshIndicator(
          onRefresh: () => _refreshTodayCache(settings),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(
              children: [
                const SizedBox(height: 16),
                Text(
                  formattedDate,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 16),
                PanchangCard(
                    todayData: todayData,
                    settings: widget.settingsController.settings),
                const SizedBox(height: 16),
                if (todayData['twilight_phases'] != null)
                  TwilightPhasesCard(
                      twilightData: todayData['twilight_phases']),
                const SizedBox(height: 16),
                if (todayData['solar_transits'] != null)
                  SolarTransitsCard(transitsData: todayData['solar_transits']),
              ],
            ),
          ),
        );
      case 1:
        return MonthCalendarView(
          key: const ValueKey('calendar'),
          panchangService: widget.panchangService!,
          latitude: lat,
          longitude: lon,
          monthType: settings.monthType,
          yearType: settings.yearType,
          jplKernelPath: widget.jplKernelPath,
        );
      case 2:
        return MoreMenuScreen(
          panchangService: widget.panchangService!,
          settingsController: widget.settingsController,
          jplKernelPath: widget.jplKernelPath,
          todayData: _todayDataCache,
        );
      default:
        return const Center(child: Text('Unknown'));
    }
  }
}
