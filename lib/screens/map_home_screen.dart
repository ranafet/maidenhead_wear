import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../map/maidenhead_grid_layer.dart';
import '../map/map_provider.dart';
import '../models/app_settings.dart';
import '../services/location_service.dart';
import '../services/maidenhead.dart';
import 'settings_screen.dart';

class MapHomeScreen extends StatefulWidget {
  const MapHomeScreen({super.key, this.locationService});

  final LocationService? locationService;

  @override
  State<MapHomeScreen> createState() => _MapHomeScreenState();
}

enum _GpsState { loading, ready, approximate, unavailable }

class _MapHomeScreenState extends State<MapHomeScreen>
    with WidgetsBindingObserver {
  static const _defaultCenter = LatLng(0, 0);
  final _mapController = MapController();
  late final LocationService _locationService =
      widget.locationService ?? LocationService();
  final _provider = MapProvider(
    apiKey: const String.fromEnvironment('MAPTILER_API_KEY'),
  );

  AppSettings _settings = const AppSettings();
  Position? _position;
  LatLng _mapCenter = _defaultCenter;
  StreamSubscription<Position>? _locationSubscription;
  Timer? _staleFixTimer;
  _GpsState _gpsState = _GpsState.loading;
  String? _gpsMessage;
  bool _precisePermission = false;
  double _zoom = 13;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSettings();
    _acquireLocation(centerMap: true);
  }

  Future<void> _loadSettings() async {
    final settings = await AppSettings.load();
    if (!mounted) return;
    setState(() {
      _settings = settings;
    });
  }

  Future<void> _acquireLocation({required bool centerMap}) async {
    if (mounted) {
      setState(() {
        _gpsState = _GpsState.loading;
        _gpsMessage = null;
      });
    }
    try {
      final fix = await _locationService.currentPosition();
      if (!mounted) return;
      final accuracyStatus = await _locationService.accuracyStatus;
      if (!mounted) return;
      final location = LatLng(fix.latitude, fix.longitude);
      setState(() {
        _position = fix;
        _precisePermission = accuracyStatus == LocationAccuracyStatus.precise;
        _gpsState = !_precisePermission || fix.accuracy > 1000
            ? _GpsState.approximate
            : _GpsState.ready;
        _gpsMessage = null;
        if (centerMap) _mapCenter = location;
      });
      _scheduleStaleWarning(fix);
      if (centerMap) _mapController.move(location, _zoom);
      _startLocationStream();
    } on LocationAccessException catch (error) {
      if (!mounted) return;
      setState(() {
        _gpsState = _GpsState.unavailable;
        _gpsMessage = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _gpsState = _GpsState.unavailable;
        _gpsMessage = 'Unable to get a location fix.';
      });
      debugPrint('Location acquisition failed: $error');
    }
  }

  void _startLocationStream() {
    _locationSubscription?.cancel();
    _locationSubscription = _locationService.positionStream().listen(
      (fix) {
        if (!mounted) return;
        setState(() {
          _position = fix;
          _gpsState = !_precisePermission || fix.accuracy > 1000
              ? _GpsState.approximate
              : _GpsState.ready;
          _gpsMessage = null;
        });
        _scheduleStaleWarning(fix);
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _gpsState = _GpsState.unavailable;
          _gpsMessage = 'GPS signal temporarily unavailable.';
        });
        debugPrint('Location stream failed: $error');
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _locationSubscription?.cancel();
      _locationSubscription = null;
      _staleFixTimer?.cancel();
    } else if (state == AppLifecycleState.resumed && _position != null) {
      _scheduleStaleWarning(_position!);
      _startLocationStream();
    } else if (state == AppLifecycleState.resumed && _position == null) {
      _acquireLocation(centerMap: true);
    }
  }

  void _scheduleStaleWarning(Position fix) {
    _staleFixTimer?.cancel();
    final staleIn = fix.timestamp
        .add(const Duration(minutes: 2))
        .difference(DateTime.now());
    _staleFixTimer = Timer(staleIn.isNegative ? Duration.zero : staleIn, () {
      if (!mounted || _position?.timestamp != fix.timestamp) return;
      setState(() {
        _gpsState = _GpsState.unavailable;
        _gpsMessage = 'Last GPS fix is stale; waiting for a fresh fix.';
      });
    });
  }

  void _onPositionChanged(MapCamera camera, bool hasGesture) {
    _mapCenter = camera.center;
    _zoom = camera.zoom;
    if (_settings.showMapCenterLocator && mounted) setState(() {});
  }

  Future<void> _chooseLayer() async {
    final layer = await showModalBottomSheet<MapLayer>(
      context: context,
      backgroundColor: const Color(0xFF17212B),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('MAP LAYER', style: _eyebrowStyle),
              for (final layer in MapLayer.values)
                ListTile(
                  dense: true,
                  leading: Icon(
                    _iconForLayer(layer),
                    color: Colors.lightBlueAccent,
                  ),
                  title: Text(layer.label),
                  trailing: _settings.layer == layer
                      ? const Icon(Icons.check, color: Colors.lightBlueAccent)
                      : null,
                  onTap: () => Navigator.pop(context, layer),
                ),
            ],
          ),
        ),
      ),
    );
    if (layer == null || !mounted) return;
    final updated = _settings.copyWith(layer: layer);
    setState(() => _settings = updated);
    await updated.save();
  }

  Future<void> _openSettings() async {
    final updated = await Navigator.of(context).push<AppSettings>(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(initialSettings: _settings),
      ),
    );
    if (updated != null && mounted) setState(() => _settings = updated);
  }

  Future<void> _handleGpsTap() async {
    if (_gpsMessage?.contains('system settings') ?? false) {
      await Geolocator.openAppSettings();
      return;
    }
    await _acquireLocation(centerMap: false);
  }

  void _zoomBy(double amount) {
    final next = (_zoom + amount).clamp(2.0, 19.0);
    _mapController.move(_mapCenter, next);
  }

  String? _locatorFor(LatLng point) {
    try {
      final longitude = ((point.longitude + 180) % 360 + 360) % 360 - 180;
      final latitude = point.latitude.clamp(-90.0, 90.0);
      return Maidenhead.encode(
        latitude,
        longitude,
        precision: _settings.precision,
      );
    } on ArgumentError {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentLocator = _position == null
        ? null
        : _locatorFor(LatLng(_position!.latitude, _position!.longitude));
    final centerLocator = _locatorFor(_mapCenter);

    return Scaffold(
      backgroundColor: const Color(0xFF09131B),
      body: Stack(
        fit: StackFit.expand,
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _defaultCenter,
              initialZoom: _zoom,
              minZoom: 2,
              maxZoom: 19,
              onPositionChanged: _onPositionChanged,
            ),
            children: [
              if (_provider.isConfigured)
                _provider.buildLayer(
                  _settings.layer,
                  darkStreetMap: _settings.darkStreetMap,
                )
              else
                const ColoredBox(color: Color(0xFF14232C)),
              if (_settings.showGrid)
                Builder(
                  builder: (context) => MaidenheadGridLayer(
                    camera: MapCamera.of(context),
                    precision: _settings.precision,
                  ),
                ),
              if (_position != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(_position!.latitude, _position!.longitude),
                      width: 30,
                      height: 30,
                      child: _LocationMarker(
                        stale: _gpsState == _GpsState.unavailable,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          if (!_provider.isConfigured)
            const Positioned(
              left: 22,
              right: 22,
              top: 76,
              child: _ProviderNotice(),
            ),
          Positioned(
            top: 8,
            left: 8,
            right: 8,
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  _GpsStatusChip(
                    state: _gpsState,
                    position: _position,
                    message: _gpsMessage,
                    onTap: _handleGpsTap,
                  ),
                  const Spacer(),
                  _RoundButton(
                    icon: _iconForLayer(_settings.layer),
                    label: _settings.layer.label,
                    onTap: _chooseLayer,
                  ),
                  const SizedBox(width: 5),
                  _RoundButton(
                    icon: Icons.tune,
                    label: 'Settings',
                    onTap: _openSettings,
                  ),
                ],
              ),
            ),
          ),
          if (_gpsMessage != null)
            Positioned(
              left: 22,
              right: 22,
              bottom: 82,
              child: SafeArea(
                top: false,
                child: Material(
                  color: const Color(0xED3A2020),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _handleGpsTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      child: Text(
                        _gpsMessage!,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            right: 8,
            top: 0,
            bottom: 0,
            child: SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _RoundButton(
                    icon: Icons.add,
                    label: 'Zoom in',
                    onTap: () => _zoomBy(1),
                  ),
                  const SizedBox(height: 8),
                  _RoundButton(
                    icon: Icons.remove,
                    label: 'Zoom out',
                    onTap: () => _zoomBy(-1),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: SafeArea(
              top: false,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _LocatorPanel(
                    locator: currentLocator,
                    centerLocator: _settings.showMapCenterLocator
                        ? centerLocator
                        : null,
                    precision: _settings.precision,
                    lastFixTime: _position?.timestamp,
                    lastFixStale: _gpsState == _GpsState.unavailable,
                    refreshing:
                        _gpsState == _GpsState.loading && _position != null,
                    gridVisible: _settings.showGrid,
                    onToggleGrid: () {
                      final updated = _settings.copyWith(
                        showGrid: !_settings.showGrid,
                      );
                      setState(() => _settings = updated);
                      updated.save();
                    },
                  ),
                  const Spacer(),
                  _RoundButton(
                    icon: Icons.my_location,
                    label: 'Recenter',
                    onTap: () => _acquireLocation(centerMap: true),
                  ),
                ],
              ),
            ),
          ),
          if (_position == null && _gpsState == _GpsState.loading)
            const Center(
              child: SizedBox(
                width: 27,
                height: 27,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ),
          if (_provider.isConfigured)
            Positioned(
              right: 8,
              bottom: 54,
              child: SafeArea(
                child: Text(
                  '© MapTiler · © OpenStreetMap',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 8,
                    shadows: const [Shadow(blurRadius: 3, color: Colors.black)],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _locationSubscription?.cancel();
    _staleFixTimer?.cancel();
    _mapController.dispose();
    super.dispose();
  }
}

IconData _iconForLayer(MapLayer layer) => switch (layer) {
  MapLayer.street => Icons.map_outlined,
  MapLayer.topographic => Icons.terrain,
  MapLayer.satellite => Icons.satellite_alt,
};

class _ProviderNotice extends StatelessWidget {
  const _ProviderNotice();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xE6192730),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.white24),
    ),
    child: const Padding(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Text(
        'Set MAPTILER_API_KEY to load map tiles',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 10, color: Colors.white),
      ),
    ),
  );
}

class _GpsStatusChip extends StatelessWidget {
  const _GpsStatusChip({
    required this.state,
    required this.position,
    required this.message,
    required this.onTap,
  });

  final _GpsState state;
  final Position? position;
  final String? message;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      _GpsState.loading => Colors.amber,
      _GpsState.ready => Colors.lightGreenAccent,
      _GpsState.approximate => Colors.orangeAccent,
      _GpsState.unavailable => Colors.redAccent,
    };
    final title = switch (state) {
      _GpsState.loading => 'GPS…',
      _GpsState.ready => 'GPS',
      _GpsState.approximate => 'APPROX',
      _GpsState.unavailable => 'NO GPS',
    };
    return Semantics(
      button: true,
      label: message ?? title,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 116),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xE6192730),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.55)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (state == _GpsState.loading)
                SizedBox(
                  width: 11,
                  height: 11,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: color,
                  ),
                )
              else
                Icon(Icons.gps_fixed, size: 13, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  position == null || state == _GpsState.unavailable
                      ? title
                      : '$title · ${position!.accuracy.round()}m',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Material(
      color: const Color(0xE6192730),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 18, color: Colors.white),
        ),
      ),
    ),
  );
}

class _LocatorPanel extends StatelessWidget {
  const _LocatorPanel({
    required this.locator,
    required this.centerLocator,
    required this.precision,
    required this.lastFixTime,
    required this.lastFixStale,
    required this.refreshing,
    required this.gridVisible,
    required this.onToggleGrid,
  });

  final String? locator;
  final String? centerLocator;
  final int precision;
  final DateTime? lastFixTime;
  final bool lastFixStale;
  final bool refreshing;
  final bool gridVisible;
  final VoidCallback onToggleGrid;

  @override
  Widget build(BuildContext context) => Semantics(
    label: locator == null
        ? 'Maidenhead locator unavailable'
        : 'Locator $locator',
    child: Container(
      constraints: const BoxConstraints(maxWidth: 178),
      padding: const EdgeInsets.fromLTRB(10, 6, 5, 6),
      decoration: BoxDecoration(
        color: const Color(0xE6192730),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  locator ?? '---',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    height: 1,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  centerLocator != null
                      ? 'CENTER $centerLocator'
                      : lastFixStale
                      ? 'LAST FIX · ${_formatFixAge(lastFixTime)}'
                      : refreshing
                      ? 'UPDATING FIX'
                      : locator == null
                      ? 'WAITING FOR FIX'
                      : 'GPS · $precision char',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 8, color: Colors.white70),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 27, height: 32),
            tooltip: gridVisible ? 'Hide grid' : 'Show grid',
            onPressed: onToggleGrid,
            icon: Icon(
              Icons.grid_4x4,
              size: 17,
              color: gridVisible ? Colors.amberAccent : Colors.white54,
            ),
          ),
        ],
      ),
    ),
  );
}

String _formatFixAge(DateTime? timestamp) {
  if (timestamp == null) return 'STALE';
  final age = DateTime.now().difference(timestamp);
  if (age.inDays > 0) return '${age.inDays}d old';
  if (age.inHours > 0) return '${age.inHours}h old';
  return '${age.inMinutes}m old';
}

class _LocationMarker extends StatelessWidget {
  const _LocationMarker({this.stale = false});

  final bool stale;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: (stale ? Colors.blueGrey : Colors.lightBlueAccent).withValues(
            alpha: 0.22,
          ),
          shape: BoxShape.circle,
        ),
      ),
      Container(
        width: 13,
        height: 13,
        decoration: BoxDecoration(
          color: stale ? Colors.blueGrey : Colors.lightBlueAccent,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 4)],
        ),
      ),
    ],
  );
}

const _eyebrowStyle = TextStyle(
  color: Colors.lightBlueAccent,
  fontWeight: FontWeight.w800,
  letterSpacing: 1.5,
  fontSize: 12,
);
