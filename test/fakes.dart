import 'package:stokku/models/geo_place.dart';
import 'package:stokku/services/geocoding_service.dart';
import 'package:stokku/services/location_service.dart';
import 'package:stokku/services/service_exceptions.dart';

const denpasarPoint = GeoPoint(
  latitude: -8.6500049,
  longitude: 115.2167049,
  accuracyMeters: 10,
);

/// Fixture rekaan (bukan response asli) untuk test.
const sanurPlace = GeoPlace(
  displayName:
      'Jalan Danau Tamblingan, Sanur Kauh, Denpasar, Bali, 80228, Indonesia',
  latitude: -8.6781,
  longitude: 115.2625,
  road: 'Jalan Danau Tamblingan',
  suburb: 'Sanur Kauh',
  city: 'Denpasar',
  state: 'Bali',
);

/// Pengganti GPS: tanpa hardware, tanpa dialog izin.
class FakeLocationService implements LocationService {
  FakeLocationService({
    this.access = LocationAccess.granted,
    this.point = denpasarPoint,
    this.error,
  });

  LocationAccess access;
  GeoPoint point;
  DeviceException? error;

  int ensureCalls = 0;
  int currentCalls = 0;
  int appSettingsOpened = 0;
  int locationSettingsOpened = 0;

  @override
  Future<LocationAccess> ensureAccess() async {
    ensureCalls++;
    return access;
  }

  @override
  Future<GeoPoint> getCurrent() async {
    currentCalls++;
    final e = error;
    if (e != null) throw e;
    return point;
  }

  @override
  Future<void> openAppSettings() async => appSettingsOpened++;

  @override
  Future<void> openLocationSettings() async => locationSettingsOpened++;
}

/// Pengganti Nominatim: tanpa jaringan.
class FakeGeocodingService implements GeocodingService {
  FakeGeocodingService({
    this.reverseResult = sanurPlace,
    this.reverseError,
    this.searchResults = const [],
    this.searchError,
  });

  GeoPlace reverseResult;
  ApiException? reverseError;
  List<GeoPlace> searchResults;
  ApiException? searchError;

  int reverseCalls = 0;
  int searchCalls = 0;
  double? lastLat;
  double? lastLon;
  String? lastQuery;

  @override
  Future<GeoPlace> reverse(double latitude, double longitude) async {
    reverseCalls++;
    lastLat = latitude;
    lastLon = longitude;
    final e = reverseError;
    if (e != null) throw e;
    return reverseResult;
  }

  @override
  Future<List<GeoPlace>> search(String query) async {
    searchCalls++;
    lastQuery = query;
    final e = searchError;
    if (e != null) throw e;
    return searchResults;
  }
}
