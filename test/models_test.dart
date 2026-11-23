import 'package:flutter_test/flutter_test.dart';
import 'package:stokku/models/geo_place.dart';
import 'package:stokku/models/item.dart';
import 'package:stokku/models/storage_location.dart';

void main() {
  group('Item JSON', () {
    final tanggal = DateTime(2026, 11, 12);

    test('round-trip dengan lokasi', () {
      final item = Item(
        id: '1',
        nama: 'Laptop',
        kategori: 'Elektronik',
        jumlah: 3,
        tanggalMasuk: tanggal,
        status: 'Tersedia',
        lokasi: const StorageLocation(
          alamat: 'Jalan Raya Sesetan, Denpasar',
          latitude: -8.69,
          longitude: 115.21,
        ),
      );
      final copy = Item.fromJson(item.toJson());
      expect(copy.nama, 'Laptop');
      expect(copy.lokasi, isNotNull);
      expect(copy.lokasi!.alamat, 'Jalan Raya Sesetan, Denpasar');
      expect(copy.lokasi!.latitude, -8.69);
    });

    test('data Tugas 1 tanpa field lokasi tetap terbaca', () {
      final legacy = <String, dynamic>{
        'id': '9',
        'nama': 'Spidol',
        'kategori': 'Alat Tulis',
        'jumlah': 10,
        'tanggalMasuk': tanggal.toIso8601String(),
        'status': 'Tersedia',
      };
      final item = Item.fromJson(legacy);
      expect(item.lokasi, isNull);
      expect(item.toJson().containsKey('lokasi'), isFalse);
    });
  });

  group('GeoPlace.fromJson (format jsonv2 Nominatim)', () {
    // Fixture rekaan mengikuti struktur dokumentasi, bukan response asli.
    final reverseJson = <String, dynamic>{
      'place_id': 1234,
      'lat': '-8.6781',
      'lon': '115.2625',
      'category': 'highway',
      'addresstype': 'road',
      'display_name':
          'Jalan Danau Tamblingan, Sanur Kauh, Denpasar, Bali, 80228, Indonesia',
      'address': {
        'road': 'Jalan Danau Tamblingan',
        'suburb': 'Sanur Kauh',
        'city': 'Denpasar',
        'state': 'Bali',
        'postcode': '80228',
        'country': 'Indonesia',
      },
    };

    test('koordinat string diubah menjadi double', () {
      final place = GeoPlace.fromJson(reverseJson);
      expect(place.latitude, -8.6781);
      expect(place.longitude, 115.2625);
    });

    test('alamatRingkas menyusun jalan, kelurahan, kota, provinsi', () {
      final place = GeoPlace.fromJson(reverseJson);
      expect(
        place.alamatRingkas,
        'Jalan Danau Tamblingan, Sanur Kauh, Denpasar, Bali',
      );
    });

    test('tanpa rincian alamat memakai display_name', () {
      final place = GeoPlace.fromJson(<String, dynamic>{
        'lat': '-8.6',
        'lon': '115.2',
        'display_name': 'Suatu tempat',
      });
      expect(place.alamatRingkas, 'Suatu tempat');
    });

    test('lat bukan angka melempar FormatException', () {
      expect(
        () => GeoPlace.fromJson(<String, dynamic>{
          'lat': 'bukan-angka',
          'lon': '115.2',
        }),
        throwsFormatException,
      );
    });
  });
}
