enum LocationAccess { granted, denied, deniedForever, serviceDisabled }

extension LocationAccessX on LocationAccess {
  bool get isGranted => this == LocationAccess.granted;
}

class GeoPoint {
  const GeoPoint({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
  });

  final double latitude;
  final double longitude;
  final double? accuracyMeters;
}

abstract class LocationService {
  Future<LocationAccess> ensureAccess();

  Future<GeoPoint> getCurrent();

  Future<void> openAppSettings();

  Future<void> openLocationSettings();
}

String explainAccess(LocationAccess access) => switch (access) {
      LocationAccess.granted => '',
      LocationAccess.denied =>
        'Izin lokasi ditolak, jadi alamat tidak bisa diisi otomatis. Anda tetap bisa mencari alamat secara manual.',
      LocationAccess.deniedForever =>
        'Izin lokasi ditolak permanen. Buka Pengaturan lalu izinkan lokasi untuk StokKu, atau cari alamat secara manual.',
      LocationAccess.serviceDisabled =>
        'Layanan lokasi (GPS) sedang mati. Nyalakan lokasi di perangkat Anda, atau cari alamat secara manual.',
    };
