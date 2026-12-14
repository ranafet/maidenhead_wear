import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';

/// Tile endpoints are deliberately replaceable: configure a provider whose
/// terms permit your deployment, expected traffic, and any offline caching.
class MapProvider {
  const MapProvider({required this.apiKey});

  final String apiKey;

  bool get isConfigured => apiKey.trim().isNotEmpty;

  String tileUrl(MapLayer layer, {bool darkStreetMap = false}) {
    final style = switch (layer) {
      MapLayer.street => darkStreetMap ? 'streets-v2-dark' : 'streets-v2',
      MapLayer.topographic => 'topo-v2',
      MapLayer.satellite => 'satellite',
    };
    final extension = layer == MapLayer.satellite ? 'jpg' : 'png';
    return 'https://api.maptiler.com/maps/$style/{z}/{x}/{y}.$extension?key=$apiKey';
  }

  TileLayer buildLayer(MapLayer layer, {bool darkStreetMap = false}) =>
      TileLayer(
        urlTemplate: tileUrl(layer, darkStreetMap: darkStreetMap),
        userAgentPackageName: 'gay.config.maidenhead_wear',
        maxZoom: 20,
        maxNativeZoom: 19,
        keepBuffer: 2,
        errorTileCallback: (_, error, _) =>
            debugPrint('Map tile failed: $error'),
      );
}

enum MapLayer {
  street('Street'),
  topographic('Topo'),
  satellite('Satellite');

  const MapLayer(this.label);
  final String label;
}
