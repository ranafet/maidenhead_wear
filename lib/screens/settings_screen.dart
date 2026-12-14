import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../services/device_capabilities.dart';
import '../services/maidenhead.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({required this.initialSettings, super.key});

  final AppSettings initialSettings;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late AppSettings _settings = widget.initialSettings;
  late final Future<bool?> _gpsHardware = DeviceCapabilities.hasGpsHardware;

  Future<void> _update(AppSettings settings) async {
    setState(() => _settings = settings);
    await settings.save();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Map settings'),
      leading: IconButton(
        tooltip: 'Back to map',
        icon: const Icon(Icons.arrow_back),
        onPressed: () => Navigator.pop(context, _settings),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        const Text('LOCATOR PRECISION', style: _sectionStyle),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            for (final precision in Maidenhead.supportedPrecisions)
              ChoiceChip(
                label: Text('$precision'),
                selected: _settings.precision == precision,
                onSelected: (_) =>
                    _update(_settings.copyWith(precision: precision)),
              ),
          ],
        ),
        Text(switch (_settings.precision) {
          2 => 'Field · about 2,000 km wide',
          4 => 'Square · about 200 km wide',
          6 => 'Sub-square · about 8 km wide',
          _ => 'Extended · about 800 m wide',
        }, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 16),
        const Text('MAP OVERLAY', style: _sectionStyle),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Maidenhead grid'),
          value: _settings.showGrid,
          onChanged: (value) => _update(_settings.copyWith(showGrid: value)),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show map-centre locator'),
          subtitle: const Text(
            'GPS locator remains available in the status chip.',
          ),
          value: _settings.showMapCenterLocator,
          onChanged: (value) =>
              _update(_settings.copyWith(showMapCenterLocator: value)),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Dark street map'),
          value: _settings.darkStreetMap,
          onChanged: (value) =>
              _update(_settings.copyWith(darkStreetMap: value)),
        ),
        const SizedBox(height: 8),
        FutureBuilder<bool?>(
          future: _gpsHardware,
          builder: (context, snapshot) => Text(switch (snapshot.data) {
            true => 'Watch GNSS: built-in GPS detected.',
            false =>
              'Watch GNSS: no dedicated receiver; Android may use another location source.',
            null => 'Watch GNSS capability unavailable.',
          }, style: Theme.of(context).textTheme.bodySmall),
        ),
        const SizedBox(height: 8),
        Text(
          'GPS updates run only while the map is open. Approximate location '
          'is supported; precise permission provides a more useful locator.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}

const _sectionStyle = TextStyle(
  fontSize: 11,
  letterSpacing: 1.2,
  fontWeight: FontWeight.w700,
  color: Colors.lightBlueAccent,
);
