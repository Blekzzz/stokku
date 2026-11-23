/// Jenis kegagalan saat memanggil API eksternal (Nominatim).
enum ApiErrorKind {
  noConnection,
  timeout,
  rateLimited,
  client, // 4xx
  server, // 5xx
  badData,
  notFound,
}

/// Kegagalan API yang sudah diterjemahkan menjadi pesan ramah.
class ApiException implements Exception {
  const ApiException(this.kind, {this.statusCode});

  final ApiErrorKind kind;
  final int? statusCode;

  String get message => switch (kind) {
        ApiErrorKind.noConnection =>
          'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
        ApiErrorKind.timeout =>
          'Layanan peta terlalu lama merespons. Coba lagi sebentar lagi.',
        ApiErrorKind.rateLimited =>
          'Terlalu banyak permintaan ke layanan peta. Tunggu beberapa detik lalu coba lagi.',
        ApiErrorKind.client =>
          'Permintaan ke layanan peta ditolak (kode ${statusCode ?? '-'}).',
        ApiErrorKind.server =>
          'Layanan peta sedang bermasalah (kode ${statusCode ?? '-'}). Coba lagi nanti.',
        ApiErrorKind.badData => 'Data dari layanan peta tidak dapat dibaca.',
        ApiErrorKind.notFound =>
          'Alamat untuk lokasi ini tidak ditemukan di OpenStreetMap.',
      };

  @override
  String toString() => 'ApiException($kind, status: $statusCode)';
}

/// Kegagalan fitur device (GPS) dengan [code] yang stabil untuk logika UI:
/// `timeout`, `service_disabled`, `denied`, `not_declared`.
class DeviceException implements Exception {
  const DeviceException(this.message, {required this.code});

  final String message;
  final String code;

  @override
  String toString() => 'DeviceException($code): $message';
}
