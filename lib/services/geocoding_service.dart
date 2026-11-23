import '../models/geo_place.dart';

/// Kontrak layanan geocoding. UI/ViewModel tidak tahu bahwa implementasinya
/// Nominatim; test memakai fake (lihat test/fakes.dart).
abstract class GeocodingService {
  /// Koordinat -> alamat (satu hasil).
  Future<GeoPlace> reverse(double latitude, double longitude);

  /// Teks alamat -> daftar kandidat (maksimal beberapa hasil).
  Future<List<GeoPlace>> search(String query);
}
