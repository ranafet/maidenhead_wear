import 'package:flutter_test/flutter_test.dart';
import 'package:maidenhead_wear/services/maidenhead.dart';

void main() {
  group('Maidenhead conversions', () {
    test('encodes a known London reference at supported precisions', () {
      expect(Maidenhead.encode(51.5074, -0.1278, precision: 2), 'IO');
      expect(Maidenhead.encode(51.5074, -0.1278, precision: 4), 'IO91');
      expect(Maidenhead.encode(51.5074, -0.1278, precision: 6), 'IO91wm');
      expect(Maidenhead.encode(51.5074, -0.1278, precision: 8), 'IO91wm41');
    });

    test('locator length and case reflect the requested precision', () {
      for (final precision in Maidenhead.supportedPrecisions) {
        final locator = Maidenhead.encode(
          37.7749,
          -122.4194,
          precision: precision,
        );
        expect(locator, hasLength(precision));
        expect(
          locator,
          Maidenhead.encode(37.7749, -122.4194, precision: precision),
        );
      }
    });

    test('round-trips the center of cells at every precision', () {
      for (final precision in Maidenhead.supportedPrecisions) {
        final locator = Maidenhead.encode(
          37.7749,
          -122.4194,
          precision: precision,
        );
        final cell = Maidenhead.decode(locator);
        expect(
          Maidenhead.encode(
            cell.centerLatitude,
            cell.centerLongitude,
            precision: precision,
          ),
          locator,
        );
      }
    });

    test('handles outer edges and exact subdivision boundaries', () {
      expect(Maidenhead.encode(-90, -180, precision: 8), 'AA00aa00');
      expect(Maidenhead.encode(90, 180, precision: 8), 'RR99xx99');
      expect(Maidenhead.encode(0, 0, precision: 8), 'JJ00aa00');
      expect(() => Maidenhead.encode(90.01, 0), throwsArgumentError);
      expect(() => Maidenhead.encode(double.nan, 0), throwsArgumentError);
    });

    test('decodes exact geographic boundaries', () {
      final field = Maidenhead.decode('JN');
      expect(field.west, 0);
      expect(field.south, 40);
      expect(field.east, 20);
      expect(field.north, 50);

      final square = Maidenhead.decode('JN47');
      expect(square.west, 8);
      expect(square.south, 47);
      expect(square.east, 10);
      expect(square.north, 48);

      expect(() => Maidenhead.decode('JN4'), throwsArgumentError);
      expect(() => Maidenhead.decode('JN4X'), throwsArgumentError);
    });
  });
}
