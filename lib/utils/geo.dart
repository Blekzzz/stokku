import 'dart:math' as math;

const double _earthRadiusMeters = 6371000;

/// Jarak dua koordinat (meter) dengan rumus Haversine.
double distanceMeters(double lat1, double lon1, double lat2, double lon2) {
  double rad(double degree) => degree * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return 2 * _earthRadiusMeters * math.asin(math.min(1.0, math.sqrt(a)));
}

/// Membulatkan koordinat ke 5 desimal (sekitar 1 meter): cukup untuk
/// membedakan gudang, tanpa menyimpan presisi mentah GPS.
double roundCoord(double value) => (value * 100000).round() / 100000;

/// "850 m" atau "2,4 km" (format Indonesia).
String formatJarak(double meters) {
  if (meters < 1000) return '${meters.round()} m';
  return '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
}

/// Tautan OpenStreetMap untuk membuka titik di aplikasi peta/browser.
Uri mapUri(double latitude, double longitude) => Uri.parse(
      'https://www.openstreetmap.org/?mlat=$latitude&mlon=$longitude'
      '#map=17/$latitude/$longitude',
    );
