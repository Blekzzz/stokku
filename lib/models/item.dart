import 'storage_location.dart';

/// Entitas utama: barang inventaris (6 atribut Tugas 1 + lokasi opsional Tugas 2).
class Item {
  const Item({
    required this.id,
    required this.nama,
    required this.kategori,
    required this.jumlah,
    required this.tanggalMasuk,
    required this.status,
    this.lokasi,
  });

  final String id;
  final String nama;
  final String kategori;
  final int jumlah;
  final DateTime tanggalMasuk;
  final String status;

  /// Tugas 2: lokasi penyimpanan (GPS + alamat dari Nominatim). Boleh kosong.
  final StorageLocation? lokasi;

  static const List<String> kategoriList = [
    'Elektronik',
    'Alat Tulis',
    'Furnitur',
    'Lainnya',
  ];
  static const List<String> statusList = ['Tersedia', 'Dipinjam', 'Rusak'];

  /// Object -> Map (untuk dijadikan JSON).
  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'kategori': kategori,
        'jumlah': jumlah,
        'tanggalMasuk': tanggalMasuk.toIso8601String(),
        'status': status,
        if (lokasi != null) 'lokasi': lokasi!.toJson(),
      };

  /// Map (hasil decode JSON) -> Object.
  /// Data Tugas 1 (tanpa field `lokasi`) tetap terbaca.
  factory Item.fromJson(Map<String, dynamic> json) {
    final rawLokasi = json['lokasi'];
    return Item(
      id: json['id'] as String,
      nama: json['nama'] as String,
      kategori: json['kategori'] as String,
      jumlah: json['jumlah'] as int,
      tanggalMasuk: DateTime.parse(json['tanggalMasuk'] as String),
      status: json['status'] as String,
      lokasi: rawLokasi is Map<String, dynamic>
          ? StorageLocation.fromJson(rawLokasi)
          : null,
    );
  }
}
