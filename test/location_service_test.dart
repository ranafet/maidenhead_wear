import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maidenhead_wear/services/location_service.dart';

void main() {
  group('LocationService', () {
    test(
      'reports a disabled location service without requesting a fix',
      () async {
        final platform = _FakeLocationPlatform(enabled: false);
        final service = LocationService(platform: platform);

        await expectLater(
          service.currentPosition(),
          throwsA(
            isA<LocationAccessException>().having(
              (error) => error.message,
              'message',
              contains('turned off'),
            ),
          ),
        );
        expect(platform.requestCount, 0);
      },
    );

    test('requests permission then reports a user denial', () async {
      final platform = _FakeLocationPlatform(
        permission: LocationPermission.denied,
        requestedPermission: LocationPermission.denied,
      );
      final service = LocationService(platform: platform);

      await expectLater(
        service.currentPosition(),
        throwsA(
          isA<LocationAccessException>().having(
            (error) => error.message,
            'message',
            contains('denied'),
          ),
        ),
      );
      expect(platform.requestCount, 1);
    });

    test('explains permanently denied permission', () async {
      final service = LocationService(
        platform: _FakeLocationPlatform(
          permission: LocationPermission.deniedForever,
        ),
      );
      await expectLater(
        service.currentPosition(),
        throwsA(
          isA<LocationAccessException>().having(
            (error) => error.message,
            'message',
            contains('system settings'),
          ),
        ),
      );
    });
  });
}

class _FakeLocationPlatform implements LocationPlatform {
  _FakeLocationPlatform({
    this.enabled = true,
    this._permission = LocationPermission.whileInUse,
    this.requestedPermission = LocationPermission.whileInUse,
  });

  final bool enabled;
  final LocationPermission _permission;
  final LocationPermission requestedPermission;
  int requestCount = 0;

  @override
  Future<bool> get serviceEnabled async => enabled;
  @override
  Future<LocationPermission> get permission async => _permission;
  @override
  Future<LocationPermission> requestPermission() async {
    requestCount++;
    return requestedPermission;
  }

  @override
  Future<Position> currentPosition() => throw UnimplementedError();
  @override
  Stream<Position> positionStream() => const Stream.empty();
  @override
  Future<LocationAccuracyStatus> get accuracyStatus async =>
      LocationAccuracyStatus.precise;
}
