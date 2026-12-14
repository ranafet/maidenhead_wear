import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:maidenhead_wear/map/maidenhead_grid_layer.dart';
import 'package:maidenhead_wear/map/map_provider.dart';
import 'package:maidenhead_wear/models/app_settings.dart';
import 'package:maidenhead_wear/services/maidenhead.dart';

void main() {
  test('grid polylines use true geographic Maidenhead boundaries', () {
    final visible = LatLngBounds(const LatLng(47, 8), const LatLng(48, 10));
    final grid = MaidenheadGridLayer.buildGridLines(visible, precision: 4);

    expect(grid, isNotEmpty);
    expect(
      grid.any((line) => line.points.every((point) => point.longitude == 8)),
      isTrue,
      reason: 'JN47 west edge must stay at 8°E in geographic coordinates',
    );
    expect(
      grid.any((line) => line.points.every((point) => point.latitude == 47)),
      isTrue,
      reason: 'JN47 south edge must stay at 47°N at every map zoom',
    );
  });

  test('fine grid rendering is capped when zoomed far out', () {
    final world = LatLngBounds(const LatLng(-85, -180), const LatLng(85, 180));
    final grid = MaidenheadGridLayer.buildGridLines(world, precision: 8);
    expect(grid.length, lessThan(100));
  });

  test('switching map layers does not change camera or locator settings', () {
    const before = AppSettings(precision: 8, showGrid: true);
    final after = before.copyWith(layer: MapLayer.satellite);
    expect(after.layer, MapLayer.satellite);
    expect(after.precision, 8);
    expect(after.showGrid, isTrue);
  });

  test('provider creates distinct configured map layer URLs', () {
    const provider = MapProvider(apiKey: 'test-key');
    expect(provider.isConfigured, isTrue);
    expect(provider.tileUrl(MapLayer.street), contains('/streets-v2/'));
    expect(provider.tileUrl(MapLayer.topographic), contains('/topo-v2/'));
    expect(provider.tileUrl(MapLayer.satellite), contains('/satellite/'));
    expect(provider.tileUrl(MapLayer.street), contains('key=test-key'));
    expect(
      provider.tileUrl(MapLayer.street, darkStreetMap: true),
      contains('/streets-v2-dark/'),
    );
  });

  test('locator changes with a new GPS coordinate at selected precision', () {
    expect(Maidenhead.encode(51.5074, -0.1278, precision: 6), 'IO91wm');
    expect(Maidenhead.encode(35.6762, 139.6503, precision: 6), 'PM95tq');
  });
}
