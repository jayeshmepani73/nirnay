import 'package:flutter/material.dart';
import 'package:nirnay_flutter/src/services/panchang_service.dart';
import 'package:nirnay_flutter/src/settings/app_settings_controller.dart';
import 'package:nirnay_flutter/ui/screens/settings_screen.dart';
import 'package:nirnay_flutter/ui/screens/home_screen.dart';
import 'package:nirnay_flutter/ui/theme/app_theme.dart';
import 'package:nirnay_flutter/ui/screens/calendar_spans_screen.dart';
import 'package:nirnay_flutter/ui/screens/classical_karmakala_screen.dart';

class MoreMenuScreen extends StatelessWidget {
  const MoreMenuScreen({
    required this.panchangService,
    required this.settingsController,
    super.key,
    this.jplKernelPath,
    this.todayData,
  });
  final PanchangService panchangService;
  final AppSettingsController settingsController;
  final String? jplKernelPath;
  final Map<String, dynamic>? todayData;

  @override
  Widget build(BuildContext context) {
    final settings = settingsController.settings;
    final lat = settings.latitude;
    final lon = settings.longitude;
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        _sectionLabel(context, 'Day'),
        _buildMenuItem(
          context,
          icon: Icons.date_range_rounded,
          title: 'Calendar spans',
          color: AppTheme.secondaryColor,
          onTap: () async {
            if (jplKernelPath == null) return;
            try {
              final now = DateTime.now();
              final windows =
                  await PanchangService.computeTask<Map<String, dynamic>>(
                'periods',
                {
                  'fromYear': now.year,
                  'fromMonth': now.month,
                  'toYear': now.year,
                  'toMonth': now.month,
                },
                jplKernelPath,
              );
              if (!context.mounted) return;
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (context) => CalendarSpansScreen(
                    windows: windows,
                    dateLabel: '${_monthName(now.month)} ${now.year}',
                    onRefresh: () =>
                        PanchangService.computeTask<Map<String, dynamic>>(
                      'periods',
                      {
                        'fromYear': now.year,
                        'fromMonth': now.month,
                        'toYear': now.year,
                        'toMonth': now.month,
                      },
                      jplKernelPath,
                    ),
                  ),
                ),
              );
            } on Object catch (e) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Calendar spans failed: $e')),
              );
            }
          },
        ),
        _sectionLabel(context, 'Observances'),
        _buildMenuItem(
          context,
          icon: Icons.dark_mode_rounded,
          title: 'Eclipses',
          color: Colors.red,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (context) => Scaffold(
                  appBar: AppBar(title: const Text('Eclipses')),
                  body: YearEclipseView(
                    panchangService: panchangService,
                    latitude: lat,
                    longitude: lon,
                    timezone: settings.timezone,
                    yearType: settings.yearType,
                    jplKernelPath: jplKernelPath,
                  ),
                ),
              ),
            );
          },
        ),
        _buildMenuItem(
          context,
          icon: Icons.celebration_rounded,
          title: 'Festivals',
          color: Colors.pink,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (context) => Scaffold(
                  appBar: AppBar(title: const Text('Festivals')),
                  body: YearObservanceView(
                    title: 'Festivals',
                    emptyTitle: 'No festivals found',
                    accentColor: AppTheme.primaryColor,
                    leadingIcon: Icons.celebration_rounded,
                    panchangService: panchangService,
                    latitude: lat,
                    longitude: lon,
                    yearType: settings.yearType,
                    loader: (service, year, latitude, longitude) =>
                        service.getYearlyFestivals(year, latitude, longitude),
                    jplKernelPath: jplKernelPath,
                  ),
                ),
              ),
            );
          },
        ),
        _buildMenuItem(
          context,
          icon: Icons.local_florist_rounded,
          title: 'Shraddha',
          color: const Color(0xFF8D5B2A),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (context) => Scaffold(
                  appBar: AppBar(title: const Text('Shraddha')),
                  body: YearObservanceView(
                    title: 'Shraddha',
                    emptyTitle: 'No shraddha dates found',
                    accentColor: const Color(0xFF8D5B2A),
                    leadingIcon: Icons.local_florist_rounded,
                    panchangService: panchangService,
                    latitude: lat,
                    longitude: lon,
                    yearType: settings.yearType,
                    loader: (service, year, latitude, longitude) =>
                        service.getYearlyShraddha(year, latitude, longitude),
                    jplKernelPath: jplKernelPath,
                  ),
                ),
              ),
            );
          },
        ),
        _buildMenuItem(
          context,
          icon: Icons.self_improvement_rounded,
          title: 'Vrats',
          color: Colors.teal,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (context) => Scaffold(
                  appBar: AppBar(title: const Text('Vrats')),
                  body: YearObservanceView(
                    title: 'Vrats',
                    emptyTitle: 'No vrats found',
                    accentColor: AppTheme.vratAccent,
                    leadingIcon: Icons.self_improvement_rounded,
                    panchangService: panchangService,
                    latitude: lat,
                    longitude: lon,
                    yearType: settings.yearType,
                    loader: (service, year, latitude, longitude) =>
                        service.getYearlyVrats(year, latitude, longitude),
                    jplKernelPath: jplKernelPath,
                  ),
                ),
              ),
            );
          },
        ),
        _sectionLabel(context, 'Muhurta'),
        _buildMenuItem(
          context,
          icon: Icons.hourglass_bottom_rounded,
          title: 'Classical Karmakala & Special Windows',
          color: Colors.indigo,
          onTap: () async {
            dynamic data =
                (todayData != null) ? todayData!['classical_karmakala'] : null;
            DateTime? baseDate;
            if (todayData != null &&
                todayData!['metadata'] != null &&
                todayData!['metadata']['time'] != null) {
              try {
                baseDate =
                    DateTime.parse(todayData!['metadata']['time'] as String);
              } on Object catch (_) {}
            }

            if (data == null && jplKernelPath != null) {
              // Try to compute a fresh snapshot for "today" to get classical periods
              try {
                final now = DateTime.now();
                baseDate = now;
                final computed =
                    await PanchangService.computeTask<Map<String, dynamic>>(
                  'today',
                  {
                    'latitude': settings.latitude,
                    'longitude': settings.longitude,
                    'time': now.toIso8601String(),
                  },
                  jplKernelPath,
                );
                data = computed['classical_karmakala'];
              } on Object catch (_) {}
            }

            if (data == null) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text(
                          'Karmakala data not available yet. Open Today tab first to load.')),
                );
              }
              return;
            }
            if (context.mounted) {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (context) => ClassicalKarmakalaScreen(
                    karmakalaData: data,
                    baseDate: baseDate,
                    latitude: lat,
                    longitude: lon,
                    jplKernelPath: jplKernelPath,
                  ),
                ),
              );
            }
          },
        ),
        _sectionLabel(context, 'App'),
        _buildMenuItem(
          context,
          icon: Icons.settings_rounded,
          title: 'Settings',
          color: scheme.onSurfaceVariant,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (context) => Scaffold(
                  appBar: AppBar(title: const Text('Settings')),
                  body: SettingsScreen(controller: settingsController),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  String _monthName(int month) => const [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December',
      ][month - 1];

  Widget _sectionLabel(BuildContext context, String label) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                letterSpacing: 0.6,
              ),
        ),
      );

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 24),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
      ),
      trailing:
          Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
      onTap: onTap,
    );
  }
}
