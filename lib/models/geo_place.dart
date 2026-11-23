/// Satu hasil geocoding dari Nominatim (format `jsonv2`).
/// Dipakai oleh `/reverse` (satu objek) dan `/search` (daftar objek).
class GeoPlace {
  const GeoPlace({
    required this.displayName,
    required this.latitude,
    required this.longitude,
    this.road,
    this.houseNumber,
    this.suburb,
    this.city,
    this.state,
    this.postcode,
  });

  final String displayName;
  final double latitude;
  final double longitude;
  final String? road;
  final String? houseNumber;
  final String? suburb;
  final String? city;
  final String? state;
  final String? postcode;

  /// Alamat ringkas untuk disimpan/ditampilkan, mis.
  /// "Jalan Danau Tamblingan, Sanur Kauh, Denpasar, Bali".
  /// Bila rincian alamat tidak ada, dipakai `display_name` penuh.
  String get alamatRingkas {
    final jalan =
        (road != null && houseNumber != null) ? '$road No. $houseNumber' : road;
    final text =
        <String?>[jalan, suburb, city, state].whereType<String>().join(', ');
    return text.isEmpty ? displayName : text;
  }

  /// Map (hasil decode JSON Nominatim) -> Object.
  /// Melempar [FormatException]/[TypeError] bila data tidak sesuai;
  /// service yang membungkusnya menjadi pesan ramah.
  factory GeoPlace.fromJson(Map<String, dynamic> json) {
    final rawAddress = json['address'];
    final parts =
        rawAddress is Map<String, dynamic> ? rawAddress : <String, dynamic>{};

    String? text(String key) {
      final value = parts[key];
      return value is String && value.trim().isNotEmpty ? value.trim() : null;
    }

    return GeoPlace(
      displayName: (json['display_name'] as String?) ?? '',
      latitude: _toDouble(json['lat']),
      longitude: _toDouble(json['lon']),
      road: text('road'),
      houseNumber: text('house_number'),
      suburb: text('suburb') ?? text('village') ?? text('neighbourhood'),
      city: text('city') ?? text('town') ?? text('county'),
      state: text('state'),
      postcode: text('postcode'),
    );
  }

  /// Nominatim mengirim koordinat sebagai string ("-8.65").
  static double _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.parse(value as String);
  }
}
