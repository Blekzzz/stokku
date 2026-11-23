import 'package:flutter_test/flutter_test.dart';
import 'package:stokku/services/location_service.dart';
import 'package:stokku/services/service_exceptions.dart';
import 'package:stokku/viewmodels/location_picker_viewmodel.dart';

import 'fakes.dart';

void main() {
  late FakeLocationService gps;
  late FakeGeocodingService api;

  LocationPickerViewModel build() => LocationPickerViewModel(gps, api);

  setUp(() {
    gps = FakeLocationService();
    api = FakeGeocodingService();
  });

  group('useMyLocation', () {
    test('izin diberikan: koordinat dibulatkan, alamat dari API tersimpan',
        () async {
      final vm = build();
      await vm.useMyLocation();

      expect(vm.busy, isFalse);
      expect(vm.issue, LocationIssue.none);
      expect(vm.selected, isNotNull);
      expect(vm.selected!.latitude, -8.65);
      expect(vm.selected!.longitude, 115.2167);
      expect(vm.selected!.alamat,
          'Jalan Danau Tamblingan, Sanur Kauh, Denpasar, Bali');
      expect(api.lastLat, -8.65); // API dipanggil dengan koordinat GPS
      expect(api.reverseCalls, 1);
    });

    test('ditolak: pesan + alternatif, GPS dan API tidak dipanggil', () async {
      gps.access = LocationAccess.denied;
      final vm = build();
      await vm.useMyLocation();

      expect(vm.issue, LocationIssue.denied);
      expect(vm.message, contains('ditolak'));
      expect(vm.message, contains('manual'));
      expect(vm.selected, isNull);
      expect(gps.currentCalls, 0);
      expect(api.reverseCalls, 0);
    });

    test('ditolak permanen: arahkan ke Pengaturan', () async {
      gps.access = LocationAccess.deniedForever;
      final vm = build();
      await vm.useMyLocation();

      expect(vm.issue, LocationIssue.deniedForever);
      expect(vm.message, contains('Pengaturan'));
      await vm.openAppSettings();
      expect(gps.appSettingsOpened, 1);
    });

    test('layanan lokasi mati: tawarkan menyalakan lokasi', () async {
      gps.access = LocationAccess.serviceDisabled;
      final vm = build();
      await vm.useMyLocation();

      expect(vm.issue, LocationIssue.serviceDisabled);
      expect(vm.message, contains('GPS'));
      await vm.openLocationSettings();
      expect(gps.locationSettingsOpened, 1);
    });

    test('GPS timeout: pesan + bisa coba lagi', () async {
      gps.error = const DeviceException(
        'Lokasi belum didapat. Coba lagi di tempat yang lebih terbuka.',
        code: 'timeout',
      );
      final vm = build();
      await vm.useMyLocation();
      expect(vm.issue, LocationIssue.timeout);
      expect(vm.selected, isNull);

      gps.error = null; // coba lagi berhasil
      await vm.useMyLocation();
      expect(vm.issue, LocationIssue.none);
      expect(vm.message, isNull);
      expect(vm.selected, isNotNull);
    });

    test('API gagal: koordinat tetap tersimpan, bisa ulang ambil alamat',
        () async {
      api.reverseError = const ApiException(ApiErrorKind.noConnection);
      final vm = build();
      await vm.useMyLocation();

      expect(vm.issue, LocationIssue.geocodingFailed);
      expect(vm.message, contains('Koordinat tetap tersimpan'));
      expect(vm.selected, isNotNull);
      expect(vm.selected!.hasAddress, isFalse);

      api.reverseError = null;
      await vm.retryAddress();
      expect(vm.issue, LocationIssue.none);
      expect(vm.selected!.hasAddress, isTrue);
      expect(gps.currentCalls, 1); // GPS tidak diambil ulang
    });
  });

  group('search (alternatif tanpa GPS)', () {
    test('menghasilkan daftar kandidat', () async {
      api.searchResults = [sanurPlace, sanurPlace];
      final vm = build();
      await vm.search('Sanur Denpasar');

      expect(vm.searched, isTrue);
      expect(vm.results.length, 2);
      expect(vm.searchMessage, isNull);
      expect(api.lastQuery, 'Sanur Denpasar');
    });

    test('kata kunci terlalu pendek: tidak memanggil API', () async {
      final vm = build();
      await vm.search('ab');
      expect(vm.searchMessage, contains('minimal 3'));
      expect(api.searchCalls, 0);
    });

    test('tidak ada hasil: searched true dan daftar kosong', () async {
      final vm = build();
      await vm.search('zzzzzz');
      expect(vm.searched, isTrue);
      expect(vm.results, isEmpty);
    });

    test('API gagal: pesan ramah', () async {
      api.searchError =
          const ApiException(ApiErrorKind.server, statusCode: 503);
      final vm = build();
      await vm.search('Sanur Denpasar');
      expect(vm.searchMessage, contains('503'));
      expect(vm.results, isEmpty);
    });

    test('memilih kandidat mengisi lokasi dan menghapus pesan lama', () async {
      gps.access = LocationAccess.denied;
      final vm = build();
      await vm.useMyLocation();
      expect(vm.message, isNotNull);

      vm.selectPlace(sanurPlace);
      expect(vm.message, isNull);
      expect(vm.selected!.latitude, -8.6781);
      expect(vm.selected!.alamat,
          'Jalan Danau Tamblingan, Sanur Kauh, Denpasar, Bali');
    });
  });

  test('setManualAddress dan clear', () async {
    final vm = build();
    await vm.useMyLocation();
    vm.setManualAddress('  Gudang Belakang  ');
    expect(vm.selected!.alamat, 'Gudang Belakang');
    expect(vm.selected!.latitude, -8.65); // koordinat tidak berubah

    vm.clear();
    expect(vm.selected, isNull);
  });

  test('notifyListeners dipanggil saat state berubah', () async {
    final vm = build();
    var notified = 0;
    vm.addListener(() => notified++);
    await vm.useMyLocation();
    expect(notified, greaterThanOrEqualTo(2)); // mulai + selesai
  });
}
