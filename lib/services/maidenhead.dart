/// A Maidenhead locator cell represented by its south/west and north/east edges.
class LocatorCell {
  const LocatorCell({
    required this.south,
    required this.west,
    required this.north,
    required this.east,
  });

  final double south;
  final double west;
  final double north;
  final double east;

  double get centerLatitude => (south + north) / 2;
  double get centerLongitude => (west + east) / 2;
}

/// Conversion utilities for the 2, 4, 6, and 8-character Maidenhead system.
///
/// The subdivision order is longitude then latitude at every pair, with
/// alternating radix 18, 10, 24, 10. Coordinates use the conventional
/// half-open world ranges [-180, 180) and [-90, 90).
abstract final class Maidenhead {
  static const _fields = 'ABCDEFGHIJKLMNOPQR';
  static const _subSquares = 'abcdefghijklmnopqrstuvwx';

  static const supportedPrecisions = <int>[2, 4, 6, 8];

  static String encode(double latitude, double longitude, {int precision = 6}) {
    _validatePrecision(precision);
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      throw ArgumentError('Coordinates must be finite and within the world.');
    }

    // The positive outer edges are exclusive in the grid. Treat them as the
    // nearest representable coordinate inside the final cell.
    var lat = latitude == 90 ? 90 - 1e-12 : latitude;
    var lon = longitude == 180 ? 180 - 1e-12 : longitude;
    lat += 90;
    lon += 180;

    final result = StringBuffer();
    for (var pair = 0; pair < precision ~/ 2; pair++) {
      final radix = switch (pair) {
        0 => 18,
        1 => 10,
        2 => 24,
        _ => 10,
      };
      final alphabet = switch (pair) {
        0 => _fields,
        2 => _subSquares,
        _ => null,
      };
      final lonSpan = switch (pair) {
        0 => 20.0,
        1 => 2.0,
        2 => 2.0 / 24,
        _ => 2.0 / 24 / 10,
      };
      final latSpan = switch (pair) {
        0 => 10.0,
        1 => 1.0,
        2 => 1.0 / 24,
        _ => 1.0 / 24 / 10,
      };

      final lonIndex = (lon / lonSpan).floor().clamp(0, radix - 1);
      final latIndex = (lat / latSpan).floor().clamp(0, radix - 1);
      result
        ..write(alphabet == null ? lonIndex : alphabet[lonIndex])
        ..write(alphabet == null ? latIndex : alphabet[latIndex]);
      lon -= lonIndex * lonSpan;
      lat -= latIndex * latSpan;
    }
    return result.toString();
  }

  /// Returns the exact geographic bounds of a valid 2/4/6/8-character cell.
  static LocatorCell decode(String locator) {
    final value = locator.trim();
    if (value.length.isOdd || value.length < 2 || value.length > 8) {
      throw ArgumentError.value(
        locator,
        'locator',
        'Expected 2, 4, 6 or 8 characters.',
      );
    }
    _validatePrecision(value.length);

    var west = -180.0;
    var south = -90.0;
    var lonSpan = 360.0;
    var latSpan = 180.0;
    for (var pair = 0; pair < value.length ~/ 2; pair++) {
      final lonChar = value[pair * 2];
      final latChar = value[pair * 2 + 1];
      final radix = switch (pair) {
        0 => 18,
        1 => 10,
        2 => 24,
        _ => 10,
      };
      final isLetter = pair == 0 || pair == 2;
      final alphabet = pair == 2 ? _subSquares : _fields;
      final lonIndex = _digit(lonChar, isLetter, alphabet, radix, locator);
      final latIndex = _digit(latChar, isLetter, alphabet, radix, locator);
      lonSpan /= radix;
      latSpan /= radix;
      west += lonIndex * lonSpan;
      south += latIndex * latSpan;
    }
    return LocatorCell(
      south: south,
      west: west,
      north: south + latSpan,
      east: west + lonSpan,
    );
  }

  static int _digit(
    String char,
    bool isLetter,
    String alphabet,
    int radix,
    String locator,
  ) {
    if (isLetter) {
      final normalized = alphabet == _subSquares
          ? char.toLowerCase()
          : char.toUpperCase();
      final index = alphabet.indexOf(normalized);
      if (index < 0 || index >= radix) {
        throw ArgumentError.value(
          locator,
          'locator',
          'Invalid Maidenhead character.',
        );
      }
      return index;
    }
    final index = int.tryParse(char);
    if (index == null || index >= radix) {
      throw ArgumentError.value(
        locator,
        'locator',
        'Invalid Maidenhead digit.',
      );
    }
    return index;
  }

  static void _validatePrecision(int precision) {
    if (!supportedPrecisions.contains(precision)) {
      throw ArgumentError.value(
        precision,
        'precision',
        'Must be 2, 4, 6 or 8.',
      );
    }
  }

  /// Grid step in degrees for each available boundary hierarchy.
  static List<({double longitude, double latitude})> gridSteps(int precision) {
    _validatePrecision(precision);
    const steps = <({double longitude, double latitude})>[
      (longitude: 20, latitude: 10),
      (longitude: 2, latitude: 1),
      (longitude: 2 / 24, latitude: 1 / 24),
      (longitude: 2 / 240, latitude: 1 / 240),
    ];
    return steps.take(precision ~/ 2).toList(growable: false);
  }
}
