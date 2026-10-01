import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:nirnay_flutter/src/core/localization.dart';
import 'package:nirnay_flutter/src/settings/app_settings.dart';
import 'package:nirnay_flutter/src/settings/app_settings_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    required this.controller,
    super.key,
  });

  final AppSettingsController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = controller.settings;
    final location = LatLng(settings.latitude, settings.longitude);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        _SectionCard(
          title: 'Location',
          subtitle: 'Pinned map location drives all calculations in the app.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  height: 220,
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: location,
                      initialZoom: 9,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.none,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.hindualmanac.nirnay',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: location,
                            width: 52,
                            height: 52,
                            child: Icon(
                              Icons.location_on_rounded,
                              color: theme.colorScheme.primary,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Latitude ${settings.latitude.toStringAsFixed(6)} · '
                'Longitude ${settings.longitude.toStringAsFixed(6)}',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () async {
                  final picked = await Navigator.of(context).push<LatLng>(
                    MaterialPageRoute(
                      builder: (_) =>
                          LocationPickerScreen(initialLocation: location),
                    ),
                  );
                  if (picked != null) {
                    await controller.setLocation(
                        picked.latitude, picked.longitude);
                  }
                },
                icon: const Icon(Icons.edit_location_alt_rounded),
                label: const Text('Pick on OpenStreetMap'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SectionCard(
          title: 'Calendar Logic',
          subtitle:
              'These settings control how month and year labels are interpreted.',
          child: Column(
            children: [
              const _SettingLabel(title: 'Month type'),
              const SizedBox(height: 10),
              SegmentedButton<CalendarMonthType>(
                showSelectedIcon: false,
                segments: CalendarMonthType.values
                    .map(
                      (type) => ButtonSegment<CalendarMonthType>(
                        value: type,
                        label: Text(type.label),
                      ),
                    )
                    .toList(),
                selected: {settings.monthType},
                onSelectionChanged: (selection) {
                  unawaited(controller.setMonthType(selection.first));
                },
              ),
              const SizedBox(height: 18),
              const _SettingLabel(title: 'Year type'),
              const SizedBox(height: 10),
              DropdownMenu<CalendarYearType>(
                initialSelection: settings.yearType,
                width: double.infinity,
                onSelected: (value) {
                  if (value != null) {
                    unawaited(controller.setYearType(value));
                  }
                },
                dropdownMenuEntries: CalendarYearType.values
                    .map(
                      (type) => DropdownMenuEntry<CalendarYearType>(
                        value: type,
                        label: type.label,
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SectionCard(
          title: 'Timezone',
          subtitle: 'The app reads timezone from the mobile device.',
          child: Row(
            children: [
              Expanded(
                child: Text(
                  settings.timezone,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              OutlinedButton.icon(
                onPressed: controller.refreshDeviceTimezone,
                icon: const Icon(Icons.sync_rounded),
                label: const Text('Refresh'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SectionCard(
          title: 'Language',
          subtitle:
              'English, Hindi, and Gujarati labels from the panchang-core dictionary.',
          child: SegmentedButton<PanchangLocale>(
            showSelectedIcon: false,
            segments: PanchangLocale.values
                .map(
                  (locale) => ButtonSegment<PanchangLocale>(
                    value: locale,
                    label: Text(locale.label),
                  ),
                )
                .toList(),
            selected: {settings.locale},
            onSelectionChanged: (selection) {
              unawaited(controller.setLocale(selection.first));
            },
          ),
        ),
        const SizedBox(height: 16),
        _SectionCard(
          title: 'Theme',
          subtitle: 'Choose how the app should behave in light and dark mode.',
          child: SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: ThemeMode.values
                .map(
                  (mode) => ButtonSegment<ThemeMode>(
                    value: mode,
                    label: Text(mode.label),
                    icon: Icon(_iconForThemeMode(mode)),
                  ),
                )
                .toList(),
            selected: {settings.themeMode},
            onSelectionChanged: (selection) {
              unawaited(controller.setThemeMode(selection.first));
            },
          ),
        ),
      ],
    );
  }

  IconData _iconForThemeMode(ThemeMode mode) => switch (mode) {
        ThemeMode.system => Icons.brightness_auto_rounded,
        ThemeMode.light => Icons.light_mode_rounded,
        ThemeMode.dark => Icons.dark_mode_rounded,
      };
}

class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({
    required this.initialLocation,
    super.key,
  });

  final LatLng initialLocation;

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  late final MapController _mapController;
  late LatLng _selectedLocation;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _selectedLocation = widget.initialLocation;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick Location'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(_selectedLocation),
            child: const Text('Use this'),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selectedLocation,
              initialZoom: 9,
              onTap: (_, point) {
                setState(() {
                  _selectedLocation = point;
                });
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.hindualmanac.nirnay',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _selectedLocation,
                    width: 60,
                    height: 60,
                    child: Icon(
                      Icons.location_on_rounded,
                      color: theme.colorScheme.primary,
                      size: 42,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: theme.colorScheme.outlineVariant),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.shadow.withValues(alpha: 0.09),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Tap anywhere on the map to place the pin.',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Lat ${_selectedLocation.latitude.toStringAsFixed(6)} · '
                    'Lon ${_selectedLocation.longitude.toStringAsFixed(6)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(subtitle, style: theme.textTheme.bodySmall),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _SettingLabel extends StatelessWidget {
  const _SettingLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      );
}
