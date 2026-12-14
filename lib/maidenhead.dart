String getMaidenheadSquareNumber(double latitude, double longitude) {
  latitude = latitude.clamp(-90.0, 89.999999);
  longitude = longitude.clamp(-180.0, 179.999999);

  double lon = longitude + 180;
  double lat = latitude + 90;

  final fieldLon = (lon / 20).floor();
  final fieldLat = (lat / 10).floor();

  lon %= 20;
  lat %= 10;

  final squareLon = (lon * 12).floor();
  final squareLat = (lat * 24).floor();

  lon %= 2;
  lat %= 1;

  final sublon = (lon * 12).floor();
  final sublat = (lat * 24).floor();

  return
    '${String.fromCharCode(65 + fieldLon)}'
    '${String.fromCharCode(65 + fieldLat)}'
    '$squareLon'
    '$squareLat'
    '${String.fromCharCode(97 + sublon)}'
    '${String.fromCharCode(97 + sublat)}';
}
