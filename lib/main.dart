import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:jpl_moshier_ephemeris_dart/jpl_moshier_ephemeris_dart.dart';
import 'package:nirnay_flutter/src/services/kernel_asset.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/src/settings/app_settings.dart';
import 'package:nirnay_flutter/src/settings/app_settings_controller.dart';
import 'package:nirnay_flutter/src/services/today_cache.dart';
import 'package:nirnay_flutter/src/services/view_cache_store.dart';
import 'package:nirnay_flutter/ui/screens/home_screen.dart';
import 'package:nirnay_flutter/ui/theme/app_theme.dart';
import 'package:nirnay_flutter/ui/screens/more_menu_screen.dart';
import 'package:nirnay_flutter/ui/widgets/twilight_phases_card.dart';
import 'package:nirnay_flutter/ui/widgets/solar_transits_card.dart';
import 'package:nirnay_flutter/ui/astro/kundli_controller.dart';
import 'package:nirnay_flutter/ui/astro/screens/birth_form_screen.dart';
import 'package:nirnay_flutter/ui/astro/screens/kundli_hub_screen.dart';
import 'package:nirnay_flutter/ui/astro/electional_controller.dart';
import 'package:nirnay_flutter/ui/astro/screens/electional_screen.dart';
import 'package:nirnay_flutter/ui/astro/muhurta_activities/muhurta_activities_controller.dart';
import 'package:nirnay_flutter/ui/astro/screens/match_screen.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

// Bump when yearly observance payloads change or stale empty caches must die.
const String _festivalCacheNamespace = 'observances_festivals_v9';
const String _vratCacheNamespace = 'observances_vrats_v9';
const String _monthCacheNamespace = 'calendar_months_v4';
const String _todayCacheNamespace = 'today_v2';

/// The native engine and kernel, prepared after the first frame.
class EngineBoot {
  const EngineBoot(this.service, this.kernelPath);
  final PanchangService? service;
  final String? kernelPath;
}

Future<EngineBoot> _bootEngine() async {
  final sw = Stopwatch()..start();
  try {
    final kernelPath = await extractJplKernel();
    // The engine is opened on the engine isolate, the only place that
    // calls it; the UI isolate makes no native engine call.
    try {
      await PanchangService.computeTask<bool>('init', const {}, kernelPath);
    } catch (e) {
      throw StateError('JPL engine initialization failed: $e');
    }
    final jme = JmeEph();
    print('Startup: engine ready in ${sw.elapsedMilliseconds} ms');
    return EngineBoot(PanchangService(jme), kernelPath);
  } on Object catch (e, st) {
    print('Failed to initialize PanchangService: $e');
    print(st);
    return const EngineBoot(null, null);
  }
}

/// Milliseconds since main() started, for startup logs.
final Stopwatch startupClock = Stopwatch();

void main() async {
  startupClock.start();
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  AppSettingsController? settingsController;
  try {
    settingsController = await AppSettingsController.load();
  } on Object catch (e, st) {
    print('Failed to load AppSettingsController: $e');
    print(st);
  }

  // The splash only covers the first frame; the engine and every
  // calculation start behind a real screen.
  widgetsBinding.addPostFrameCallback((_) {
    FlutterNativeSplash.remove();
    print('Startup: first frame at ${startupClock.elapsedMilliseconds} ms');
  });

  runApp(
    NirnayApp(
      boot: _bootEngine(),
      settingsController: settingsController,
    ),
  );
}

class NirnayApp extends StatelessWidget {
  const NirnayApp({
    required this.boot,
    required this.settingsController,
    super.key,
  });
  final Future<EngineBoot> boot;
  final AppSettingsController? settingsController;

  @override
  Widget build(BuildContext context) {
    if (settingsController == null) {
      FlutterNativeSplash.remove();
      return const MaterialApp(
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
      builder: (context, _) => MaterialApp(
        title: 'Nirnay',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: settingsController!.settings.themeMode,
        home: FutureBuilder<EngineBoot>(
          future: boot,
          builder: (context, snap) => snap.hasData
              ? MainDashboard(
                  panchangService: snap.data!.service,
                  settingsController: settingsController!,
                  jplKernelPath: snap.data!.kernelPath,
                )
              : const BootShell(),
        ),
      ),
    );
  }
}

class MainDashboard extends StatefulWidget {
  const MainDashboard({
    required this.panchangService,
    required this.settingsController,
    super.key,
    this.jplKernelPath,
  });
  final PanchangService? panchangService;
  final AppSettingsController settingsController;
  final String? jplKernelPath;

  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  int _currentIndex = 0;
  late final KundliController _kundli =
      KundliController(kernelPath: widget.jplKernelPath);

  /// Created on first visit to the Muhurta tab.
  late final ElectionalController _electional =
      ElectionalController(kernelPath: widget.jplKernelPath);

  /// The Muhurta tab's activity verdicts (created on first visit).
  late final MuhurtaActivitiesController _activities =
      MuhurtaActivitiesController(kernelPath: widget.jplKernelPath);
  Map<String, dynamic>? _todayDataCache;
  DateTime? _lastCacheTime;
  String? _todayLoadError;
  bool _hasStartedBackgroundWarmup = false;

  static const _titles = [
    'Today',
    'Calendar',
    'Muhurta & Electional',
    'Kundli',
    'Matchmaking',
    'More',
  ];

  bool _isTodayLoading = false;

  /// The panchang day for [time] (it starts at sunrise), from the engine
  /// isolate: the native engine is only called there.
  Future<String> _todayCacheKey(AppSettings settings, DateTime time) =>
      TodayCache(viewCacheStore, widget.jplKernelPath).key(settings, time);

  /// Points the disk cache at the current place and calendar settings.
  void _syncCacheScope(AppSettings settings) {
    viewCacheStore.scope = ViewCacheStore.scopeFor([
      settings.latitude,
      settings.longitude,
      settings.timezone,
      settings.monthType.name,
      settings.yearType.name,
    ]);
  }

  Future<void> _refreshTodayCache(
    AppSettings settings, {
    bool force = false,
  }) async {
    if (widget.panchangService == null) return;
    _syncCacheScope(settings);

    final now = DateTime.now();
    if (!force &&
        _todayDataCache != null &&
        _lastCacheTime != null &&
        now.difference(_lastCacheTime!).inMinutes < 1) {
      return;
    }
    if (force) {
      await viewCacheStore.delete(
        _todayCacheNamespace,
        await _todayCacheKey(settings, now),
      );
    }

    if (_isTodayLoading) return;

    final todayCacheKey = await _todayCacheKey(settings, now);
    final cached =
        await viewCacheStore.readMap(_todayCacheNamespace, todayCacheKey);
    if (cached != null) {
      // Computed once per key (day, place, settings): a later open the same
      // day shows it without touching the engine.
      if (mounted) {
        setState(() {
          _todayDataCache = cached;
          _lastCacheTime = now;
          _todayLoadError = null;
        });
      }
      FlutterNativeSplash.remove();
      _startBackgroundWarmup(settings);
      return;
    }

    setState(() {
      _isTodayLoading = true;
    });

    try {
      final params = {
        'latitude': settings.latitude,
        'longitude': settings.longitude,
        'time': now.toIso8601String(),
      };
      // Nothing cached for today: show the day's limbs and timings first;
      // festivals, vrats and eclipses (yearly searches) follow.
      if (cached == null) {
        final sw = Stopwatch()..start();
        final core = await PanchangService.computeTask<Map<String, dynamic>>(
          'todayCore',
          params,
          widget.jplKernelPath,
        );
        print('Startup: today core in ${sw.elapsedMilliseconds} ms '
            '(${startupClock.elapsedMilliseconds} ms since launch)');
        if (mounted) {
          setState(() {
            _todayDataCache = core;
            _lastCacheTime = null;
            _todayLoadError = null;
          });
        }
        FlutterNativeSplash.remove();
        // Month, festival and vrat prefetch queue behind the full today.
        _startBackgroundWarmup(settings);
      }
      // Computed in a worker isolate so the UI stays responsive.
      final sw = Stopwatch()..start();
      final data = await PanchangService.computeTask<Map<String, dynamic>>(
        'today',
        {
          'latitude': settings.latitude,
          'longitude': settings.longitude,
          'time': now.toIso8601String(),
        },
        widget.jplKernelPath,
      );
      print('Startup: today computed in ${sw.elapsedMilliseconds} ms '
          '(${startupClock.elapsedMilliseconds} ms since launch)');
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
          _todayLoadError = null;
        });
      }
      FlutterNativeSplash.remove();
      _startBackgroundWarmup(settings);
    } on Object catch (e) {
      print('Error refreshing today cache: $e');
      try {
        final fallback =
            await PanchangService.computeTask<Map<String, dynamic>>(
          'todayFallback',
          {
            'latitude': settings.latitude,
            'longitude': settings.longitude,
            'time': now.toIso8601String(),
            'error': '$e',
          },
          widget.jplKernelPath,
        );
        if (mounted) {
          setState(() {
            _todayDataCache = fallback;
            _lastCacheTime = now;
            _isTodayLoading = false;
            _todayLoadError = null;
          });
        }
        FlutterNativeSplash.remove();
        _startBackgroundWarmup(settings);
        return;
      } on Object catch (fallbackError) {
        print('Error refreshing today fallback: $fallbackError');
      }
      if (mounted) {
        setState(() {
          _isTodayLoading = false;
          _todayLoadError = 'Unable to calculate today: $e. Pull to retry.';
        });
      }
      FlutterNativeSplash.remove();
    }
  }

  void _startBackgroundWarmup(AppSettings settings) {
    if (_hasStartedBackgroundWarmup || widget.panchangService == null) return;
    _hasStartedBackgroundWarmup = true;

    unawaited(Future<void>(() async {
      await Future<void>.delayed(const Duration(milliseconds: 800));
      final year = DateTime.now().year;
      final nowMonth = DateTime.now();
      final months = [
        DateTime(nowMonth.year, nowMonth.month),
        DateTime(nowMonth.year, nowMonth.month - 1),
        DateTime(nowMonth.year, nowMonth.month + 1),
      ];

      try {
        // Months first: a Month tab opened now waits for at most one
        // month, not the yearly festival scan.
        for (final dt in months) {
          final key =
              '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}';
          if (await viewCacheStore.readMap(_monthCacheNamespace, key) != null) {
            continue;
          }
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
            widget.jplKernelPath,
            background: true,
          );
          await viewCacheStore.writeJson(_monthCacheNamespace, key, computed);
        }
        final haveFestivals = await viewCacheStore.readMap(
                _festivalCacheNamespace, year.toString()) !=
            null;
        final haveVrats = await viewCacheStore.readMap(
                _vratCacheNamespace, year.toString()) !=
            null;
        if (haveFestivals && haveVrats) {
          print('Main: Background pre-calculation complete (cached).');
          return;
        }
        final festivals =
            await PanchangService.computeTask<Map<String, dynamic>>(
          'festivals',
          {
            'year': year,
            'latitude': settings.latitude,
            'longitude': settings.longitude,
          },
          widget.jplKernelPath,
          background: true,
        );
        // Skip caching empty yearly payloads (avoids permanent empty listing).
        final festItems = festivals['items'];
        if (festItems is List && festItems.isNotEmpty) {
          await viewCacheStore.writeJson(
              _festivalCacheNamespace, year.toString(), festivals);
        }

        final vrats = await PanchangService.computeTask<Map<String, dynamic>>(
          'vrats',
          {
            'year': year,
            'latitude': settings.latitude,
            'longitude': settings.longitude,
          },
          widget.jplKernelPath,
          background: true,
        );
        final vratItems = vrats['items'];
        if (vratItems is List && vratItems.isNotEmpty) {
          await viewCacheStore.writeJson(
              _vratCacheNamespace, year.toString(), vrats);
        }

        print('Main: Background pre-calculation complete.');
      } on Object catch (e) {
        print('Main: Background pre-calculation failed: $e');
      }
    }));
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
    if (cachedMonth == null) {
      print('Today moon merge: month cache unavailable for $monthKey');
      return todayData;
    }
    final monthData = cachedMonth;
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
        ...todayData['hindu_calendar'] as Map<String, dynamic>? ?? const {},
        ...todayEntry['hindu_calendar'] as Map<String, dynamic>? ?? const {},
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
    unawaited(_kundli.init());
    _activities.addProfile = _addProfileForEvent;
    _kundli.addListener(_syncProfiles);
    _syncProfiles();
    unawaited(_refreshTodayCache(widget.settingsController.settings));
  }

  @override
  void dispose() {
    _kundli.removeListener(_syncProfiles);
    super.dispose();
  }

  void _syncProfiles() {
    unawaited(_activities.syncProfiles(_kundli.profiles));
  }

  Future<KundliProfile?> _addProfileForEvent(BuildContext context) =>
      Navigator.of(context).push<KundliProfile>(MaterialPageRoute(
          builder: (_) =>
              BirthFormScreen(controller: _kundli, activate: false)));

  @override
  void didUpdateWidget(MainDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    unawaited(_refreshTodayCache(widget.settingsController.settings));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.panchangService == null) {
      FlutterNativeSplash.remove();
      return Scaffold(
        appBar: AppBar(title: const Text('Initialization Error')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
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
        _syncCacheScope(settings);

        return Scaffold(
          appBar: AppBar(
            title: Text(_titles[_currentIndex]),
            actions: [
              if (_currentIndex == 0)
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: _isTodayLoading
                      ? null
                      : () => _refreshTodayCache(settings, force: true),
                  icon: _isTodayLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded),
                ),
            ],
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
                  icon: Icon(Icons.wb_sunny_rounded), label: 'Today'),
              NavigationDestination(
                  icon: Icon(Icons.calendar_month_rounded), label: 'Month'),
              NavigationDestination(
                  icon: Icon(Icons.schedule_rounded), label: 'Muhurta'),
              NavigationDestination(
                  icon: Icon(Icons.auto_graph_rounded), label: 'Kundli'),
              NavigationDestination(
                  icon: Icon(Icons.favorite_border_rounded), label: 'Match'),
              NavigationDestination(
                  icon: Icon(Icons.more_horiz_rounded), label: 'More'),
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
        if (_todayDataCache == null && _todayLoadError == null) {
          return const TodaySkeleton();
        }
        if (_todayDataCache == null) {
          return RefreshIndicator(
            onRefresh: () => _refreshTodayCache(settings, force: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(height: MediaQuery.of(context).size.height * 0.28),
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isTodayLoading)
                        CircularProgressIndicator(color: scheme.primary)
                      else
                        Icon(
                          Icons.refresh_rounded,
                          size: 42,
                          color: scheme.primary,
                        ),
                      const SizedBox(height: 24),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          _todayLoadError ??
                              'Calculating Celestial Alignment...',
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: scheme.secondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                        ),
                      ),
                    ],
                  ),
                )
              ],
            ),
          );
        }
        final todayData = _todayDataCache!;
        final dateStr = (todayData['metadata']['time'] as String).split('T')[0];
        final date = DateTime.tryParse(dateStr);
        final formattedDate = date != null
            ? DateFormat('EEEE, MMMM d, yyyy').format(date)
            : dateStr;

        return RefreshIndicator(
          onRefresh: () => _refreshTodayCache(settings, force: true),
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
                      twilightData:
                          todayData['twilight_phases'] as Map<String, dynamic>),
                const SizedBox(height: 16),
                if (todayData['solar_transits'] != null)
                  SolarTransitsCard(
                      transitsData:
                          todayData['solar_transits'] as Map<String, dynamic>),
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
        _electional.setPlace(lat, lon, settings.timezone);
        _activities.configure(
          latitude: lat,
          longitude: lon,
          timezone: settings.timezone,
          masaSystem: settings.monthType.name,
        );
        return ElectionalScreen(
            controller: _electional, activities: _activities);
      case 3:
        return KundliHubScreen(controller: _kundli);
      case 4:
        return MatchScreen(controller: _kundli);
      case 5:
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

/// The first screen while the engine starts: the app bar, a skeleton of
/// the Today cards and the bottom bar, so launch never waits on a splash.
class BootShell extends StatelessWidget {
  const BootShell({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Today')),
        body: const TodaySkeleton(),
        bottomNavigationBar: NavigationBar(
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.wb_sunny_rounded), label: 'Today'),
            NavigationDestination(
                icon: Icon(Icons.calendar_month_rounded), label: 'Month'),
            NavigationDestination(
                icon: Icon(Icons.schedule_rounded), label: 'Muhurta'),
            NavigationDestination(
                icon: Icon(Icons.auto_graph_rounded), label: 'Kundli'),
            NavigationDestination(
                icon: Icon(Icons.favorite_border_rounded), label: 'Match'),
            NavigationDestination(
                icon: Icon(Icons.more_horiz_rounded), label: 'More'),
          ],
        ),
      );
}

/// Placeholder cards with a soft pulse while today's panchang computes.
class TodaySkeleton extends StatefulWidget {
  const TodaySkeleton({super.key});

  @override
  State<TodaySkeleton> createState() => _TodaySkeletonState();
}

class _TodaySkeletonState extends State<TodaySkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget block(double h) => Container(
          height: h,
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
              color: base, borderRadius: BorderRadius.circular(16)),
        );
    return RepaintBoundary(
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.45, end: 1).animate(_pulse),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
                child: Text('Calculating today\'s panchang…',
                    style: Theme.of(context).textTheme.titleSmall)),
            const SizedBox(height: 16),
            block(260),
            block(140),
            block(120),
          ],
        ),
      ),
    );
  }
}
