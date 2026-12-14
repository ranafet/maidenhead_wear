import 'package:geolocator/geolocator.dart';
import 'package:maidenhead_wear/maidenhead.dart';

Future<String> getLocator() async {
  bool enabled = await Geolocator.isLocationServiceEnabled();
  if (!enabled) {
    throw Exception('Location service is not enabled');
  }

  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }

  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    throw Exception('Location permission is not granted');
  }

  final qth = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 20),
    ),
  );

  return getMaidenheadSquareNumber(qth.latitude, qth.longitude);
}
