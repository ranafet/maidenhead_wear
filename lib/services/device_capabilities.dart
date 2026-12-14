import 'package:flutter/services.dart';

/// Optional watch-specific capabilities not exposed by geolocator itself.
class DeviceCapabilities {
  static const _channel = MethodChannel('gay.config.maidenhead_wear/device');

  /// Returns null when the capability cannot be queried on this platform.
  static Future<bool?> get hasGpsHardware async {
    try {
      return await _channel.invokeMethod<bool>('hasGpsHardware');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
