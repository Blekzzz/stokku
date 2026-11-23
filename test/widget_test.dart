import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stokku/main.dart';
import 'package:stokku/repositories/auth_repository.dart';
import 'package:stokku/repositories/item_repository.dart';
import 'package:stokku/services/location_service.dart';
import 'package:stokku/viewmodels/auth_viewmodel.dart';
import 'package:stokku/viewmodels/item_viewmodel.dart';
import 'package:stokku/viewmodels/location_picker_viewmodel.dart';
import 'package:stokku/views/widgets/location_section.dart';

import 'fakes.dart';

Widget _host(LocationPickerViewModel vm) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(child: LocationSection(viewModel: vm)),
        ),
      ),
    );

void main() {
  testWidgets('menampilkan halaman login saat aplikasi dibuka', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      StokKuApp(
        authVm: AuthViewModel(AuthRepository()),
        itemVm: ItemViewModel(ItemRepository(prefs)),
        pickerFactory: (initial) => LocationPickerViewModel(
          FakeLocationService(),
          FakeGeocodingService(),
          initial: initial,
        ),
      ),
    );

    expect(find.text('Masuk'), findsOneWidget);
  });

  group('LocationSection', () {
    testWidgets('izin diberikan: alamat dari API terisi di form',
        (tester) async {
      final vm = LocationPickerViewModel(
        FakeLocationService(),
        FakeGeocodingService(),
      );
      await tester.pumpWidget(_host(vm));

      await tester.tap(find.text('Pakai lokasi saya'));
      await tester.pumpAndSettle();

      expect(
        find.text('Jalan Danau Tamblingan, Sanur Kauh, Denpasar, Bali'),
        findsOneWidget,
      );
      expect(find.text('Hapus lokasi'), findsOneWidget);
    });

    testWidgets('izin ditolak: pesan ramah dan tidak crash', (tester) async {
      final vm = LocationPickerViewModel(
        FakeLocationService(access: LocationAccess.denied),
        FakeGeocodingService(),
      );
      await tester.pumpWidget(_host(vm));

      await tester.tap(find.text('Pakai lokasi saya'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Izin lokasi ditolak'), findsOneWidget);
      expect(vm.selected, isNull);
    });

    testWidgets('ditolak permanen: tombol Buka pengaturan muncul',
        (tester) async {
      final gps = FakeLocationService(access: LocationAccess.deniedForever);
      final vm = LocationPickerViewModel(gps, FakeGeocodingService());
      await tester.pumpWidget(_host(vm));

      await tester.tap(find.text('Pakai lokasi saya'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buka pengaturan'));
      await tester.pumpAndSettle();

      expect(gps.appSettingsOpened, 1);
    });
  });
}
