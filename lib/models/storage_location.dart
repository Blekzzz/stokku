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

  Map<String, dynamic> toJson() => {
        'alamat': alamat,
        'latitude': latitude,
        'longitude': longitude,
      };

  factory StorageLocation.fromJson(Map<String, dynamic> json) =>
      StorageLocation(
        alamat: json['alamat'] as String? ?? '',
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
      );
}
