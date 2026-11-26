import '../models/geo_place.dart';

abstract class GeocodingService {
  Future<GeoPlace> reverse(double latitude, double longitude);

  Future<List<GeoPlace>> search(String query);
}
