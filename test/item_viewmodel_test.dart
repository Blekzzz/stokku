import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stokku/models/item.dart';
import 'package:stokku/models/storage_location.dart';
import 'package:stokku/repositories/item_repository.dart';
import 'package:stokku/services/location_service.dart';
import 'package:stokku/viewmodels/item_viewmodel.dart';

import 'fakes.dart';

Item _item(String id, String nama, {StorageLocation? lokasi}) => Item(
      id: id,
      nama: nama,
      kategori: 'Elektronik',
      jumlah: 1,
      tanggalMasuk: DateTime(2026, 11, 12),
      status: 'Tersedia',
      lokasi: lokasi,
    );

void main() {
  late FakeLocationService gps;
  late ItemViewModel vm;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    gps = FakeLocationService(); // posisi: sekitar (-8.65, 115.2167)
    vm = ItemViewModel(ItemRepository(prefs), locationService: gps);
    await vm.load();
    // Zebra dekat, Alpha jauh, Beta tanpa lokasi.
    await vm.add(_item('1', 'Zebra',
        lokasi: const StorageLocation(
            alamat: 'dekat', latitude: -8.651, longitude: 115.217)));
    await vm.add(_item('2', 'Alpha',
        lokasi: const StorageLocation(
            alamat: 'jauh', latitude: -8.80, longitude: 115.10)));
    await vm.add(_item('3', 'Beta'));
  });

  test('default: diurutkan berdasarkan nama', () {
    expect(vm.items.map((e) => e.nama), ['Alpha', 'Beta', 'Zebra']);
    expect(vm.distanceTo(vm.items.first), isNull); // posisi belum diketahui
  });

  test('mode terdekat: urut jarak, barang tanpa lokasi di akhir', () async {
    await vm.toggleNearest();

    expect(vm.nearestMode, isTrue);
    expect(vm.items.map((e) => e.nama), ['Zebra', 'Alpha', 'Beta']);
    final zebra = vm.items.first;
    expect(vm.distanceTo(zebra), lessThan(500));
    expect(vm.distanceTo(vm.items.last), isNull);
  });

  test('mematikan mode terdekat membuang posisi dan kembali urut nama',
      () async {
    await vm.toggleNearest();
    await vm.toggleNearest();

    expect(vm.nearestMode, isFalse);
    expect(vm.items.map((e) => e.nama), ['Alpha', 'Beta', 'Zebra']);
    expect(vm.distanceTo(vm.items.last), isNull);
  });

  test('izin ditolak: pesan tampil, daftar tetap urut nama, tidak crash',
      () async {
    gps.access = LocationAccess.denied;
    await vm.toggleNearest();

    expect(vm.nearestMode, isFalse);
    expect(vm.nearbyMessage, contains('ditolak'));
    expect(vm.items.map((e) => e.nama), ['Alpha', 'Beta', 'Zebra']);
  });

  test('ditolak permanen: status tersedia untuk tombol Buka pengaturan',
      () async {
    gps.access = LocationAccess.deniedForever;
    await vm.toggleNearest();

    expect(vm.nearbyAccess, LocationAccess.deniedForever);
    await vm.openAppSettings();
    expect(gps.appSettingsOpened, 1);
  });

  test('lokasi tersimpan bersama barang di SharedPreferences', () async {
    final prefs = await SharedPreferences.getInstance();
    final reloaded = ItemViewModel(ItemRepository(prefs));
    await reloaded.load();
    final zebra = reloaded.items.firstWhere((e) => e.nama == 'Zebra');
    expect(zebra.lokasi, isNotNull);
    expect(zebra.lokasi!.alamat, 'dekat');
  });
}
