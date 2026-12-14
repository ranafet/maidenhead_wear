import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/maidenhead.dart';

/// Geographic grid boundaries for the selected locator precision. Lines are
/// supplied to flutter_map as lat/lon geometry, never screen-space rectangles.
class MaidenheadGridLayer extends StatelessWidget {
  const MaidenheadGridLayer({
    required this.camera,
    required this.precision,
    super.key,
  });

  final MapCamera camera;
  final int precision;

  @override
  Widget build(BuildContext context) => PolylineLayer(
    polylines: buildGridLines(camera.visibleBounds, precision: precision),
  );

  @visibleForTesting
  static List<Polyline> buildGridLines(
    LatLngBounds bounds, {
    required int precision,
    int maximumLinesPerLevel = 140,
  }) {
    final south = bounds.south.clamp(-90.0, 90.0).toDouble();
    final north = bounds.north.clamp(-90.0, 90.0).toDouble();
    final west = bounds.west.clamp(-180.0, 180.0).toDouble();
    final east = bounds.east.clamp(-180.0, 180.0).toDouble();
    if (north <= south || east <= west) return const [];

    final steps = Maidenhead.gridSteps(precision);
    final colors = <Color>[
      const Color(0xD9FFC857),
      const Color(0xC9FFFFFF),
      const Color(0xA9FF7A59),
      const Color(0x8FFFFFFF),
    ];
    final widths = <double>[1.6, 1.15, 0.9, 0.65];
    final lines = <Polyline>[];

    for (var level = 0; level < steps.length; level++) {
      final step = steps[level];
      final lonCount = ((east - west) / step.longitude).ceil() + 1;
      final latCount = ((north - south) / step.latitude).ceil() + 1;
      if (lonCount + latCount > maximumLinesPerLevel) continue;

      final firstLonIndex = ((west + 180) / step.longitude).ceil();
      final lastLonIndex = ((east + 180) / step.longitude).floor();
      for (var i = firstLonIndex; i <= lastLonIndex; i++) {
        final longitude = -180 + i * step.longitude;
        lines.add(
          Polyline(
            points: [LatLng(south, longitude), LatLng(north, longitude)],
            color: colors[level],
            strokeWidth: widths[level],
          ),
        );
      }

      final firstLatIndex = ((south + 90) / step.latitude).ceil();
      final lastLatIndex = ((north + 90) / step.latitude).floor();
      for (var i = firstLatIndex; i <= lastLatIndex; i++) {
        final latitude = -90 + i * step.latitude;
        lines.add(
          Polyline(
            points: [LatLng(latitude, west), LatLng(latitude, east)],
            color: colors[level],
            strokeWidth: widths[level],
          ),
        );
      }
    }
    return lines;
  }
}

/// Smoothly limits UI map updates while gesture movement is rapid.
bool shouldRefreshGrid(double previousZoom, double nextZoom) =>
    (previousZoom - nextZoom).abs() > math.max(0.02, previousZoom * 0.01);
