import 'services/maidenhead.dart';

/// Backward-compatible six-character Maidenhead conversion helper.
String getMaidenheadSquareNumber(double latitude, double longitude) =>
    Maidenhead.encode(latitude, longitude, precision: 6);
