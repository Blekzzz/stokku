/// Lokasi penyimpanan sebuah barang: alamat teks + koordinat.
/// Bersifat opsional pada [Item] (barang lama tetap valid tanpa lokasi).
class StorageLocation {
  const StorageLocation({
    required this.alamat,
    required this.latitude,
    required this.longitude,
  });

  final String alamat;
  final double latitude;
  final double longitude;

  bool get hasAddress => alamat.trim().isNotEmpty;

  StorageLocation copyWith({String? alamat}) => StorageLocation(
        alamat: alamat ?? this.alamat,
        latitude: latitude,
        longitude: longitude,
      );

  /// Object -> Map (untuk dijadikan JSON).
  Map<String, dynamic> toJson() => {
        'alamat': alamat,
        'latitude': latitude,
        'longitude': longitude,
      };

  /// Map (hasil decode JSON) -> Object.
  factory StorageLocation.fromJson(Map<String, dynamic> json) =>
      StorageLocation(
        alamat: json['alamat'] as String? ?? '',
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
      );
}
