/// Hasil pemeriksaan izin + layanan lokasi.
enum LocationAccess { granted, denied, deniedForever, serviceDisabled }

extension LocationAccessX on LocationAccess {
  bool get isGranted => this == LocationAccess.granted;
}

/// Satu titik koordinat dari GPS.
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

/// Kontrak akses lokasi. Plugin dibungkus di sini (seperti ApiClient membungkus
/// http), sehingga ViewModel dan test tidak bergantung pada plugin.
abstract class LocationService {
  /// Memeriksa layanan lokasi dan izin; meminta izin (dialog sistem) bila
  /// belum pernah ditanyakan. Tidak melempar karena penolakan.
  Future<LocationAccess> ensureAccess();

  /// Posisi saat ini (sekali ambil). Melempar `DeviceException`.
  Future<GeoPoint> getCurrent();

  /// Membuka halaman pengaturan aplikasi (untuk izin ditolak permanen).
  Future<void> openAppSettings();

  /// Membuka pengaturan layanan lokasi (GPS mati).
  Future<void> openLocationSettings();
}

/// Pesan ramah untuk setiap status akses (kosong bila diizinkan).
String explainAccess(LocationAccess access) => switch (access) {
      LocationAccess.granted => '',
      LocationAccess.denied =>
        'Izin lokasi ditolak, jadi alamat tidak bisa diisi otomatis. Anda tetap bisa mencari alamat secara manual.',
      LocationAccess.deniedForever =>
        'Izin lokasi ditolak permanen. Buka Pengaturan lalu izinkan lokasi untuk StokKu, atau cari alamat secara manual.',
      LocationAccess.serviceDisabled =>
        'Layanan lokasi (GPS) sedang mati. Nyalakan lokasi di perangkat Anda, atau cari alamat secara manual.',
    };
