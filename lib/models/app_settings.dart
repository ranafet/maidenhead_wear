import 'package:shared_preferences/shared_preferences.dart';

import '../map/map_provider.dart';
import '../services/maidenhead.dart';

class AppSettings {
  const AppSettings({
    this.precision = 6,
    this.showGrid = true,
    this.showMapCenterLocator = false,
    this.darkStreetMap = false,
    this.layer = MapLayer.street,
  });

  final int precision;
  final bool showGrid;
  final bool showMapCenterLocator;
  final bool darkStreetMap;
  final MapLayer layer;

  AppSettings copyWith({
    int? precision,
    bool? showGrid,
    bool? showMapCenterLocator,
    bool? darkStreetMap,
    MapLayer? layer,
  }) => AppSettings(
    precision: precision ?? this.precision,
    showGrid: showGrid ?? this.showGrid,
    showMapCenterLocator: showMapCenterLocator ?? this.showMapCenterLocator,
    darkStreetMap: darkStreetMap ?? this.darkStreetMap,
    layer: layer ?? this.layer,
  );

  static Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final precision = prefs.getInt('locator_precision') ?? 6;
    final layerIndex = prefs.getInt('map_layer') ?? 0;
    return AppSettings(
      precision: Maidenhead.supportedPrecisions.contains(precision)
          ? precision
          : 6,
      showGrid: prefs.getBool('show_grid') ?? true,
      showMapCenterLocator: prefs.getBool('map_center_locator') ?? false,
      darkStreetMap: prefs.getBool('dark_street_map') ?? false,
      layer: MapLayer.values[layerIndex.clamp(0, MapLayer.values.length - 1)],
    );
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('locator_precision', precision);
    await prefs.setInt('map_layer', layer.index);
    await prefs.setBool('show_grid', showGrid);
    await prefs.setBool('map_center_locator', showMapCenterLocator);
    await prefs.setBool('dark_street_map', darkStreetMap);
  }
}
