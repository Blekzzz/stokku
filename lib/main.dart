import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/storage_location.dart';
import 'repositories/auth_repository.dart';
import 'repositories/item_repository.dart';
import 'services/geolocator_location_service.dart';
import 'services/nominatim_geocoding_service.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/item_viewmodel.dart';
import 'viewmodels/location_picker_viewmodel.dart';
import 'views/home_page.dart';
import 'views/login_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  // Perakitan dependency: plugin & API dibungkus Service (lib/services).
  final locationService = GeolocatorLocationService();
  final geocodingService = NominatimGeocodingService();

  final authVm = AuthViewModel(AuthRepository());
  final itemVm = ItemViewModel(
    ItemRepository(prefs),
    locationService: locationService,
  );
  await itemVm.load();

  LocationPickerViewModel pickerFactory(StorageLocation? initial) =>
      LocationPickerViewModel(
        locationService,
        geocodingService,
        initial: initial,
      );

  runApp(
    StokKuApp(authVm: authVm, itemVm: itemVm, pickerFactory: pickerFactory),
  );
}

class StokKuApp extends StatelessWidget {
  const StokKuApp({
    super.key,
    required this.authVm,
    required this.itemVm,
    required this.pickerFactory,
  });

  final AuthViewModel authVm;
  final ItemViewModel itemVm;
  final LocationPickerFactory pickerFactory;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StokKu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: ListenableBuilder(
        listenable: authVm,
        builder: (context, _) => authVm.isLoggedIn
            ? HomePage(
                authViewModel: authVm,
                itemViewModel: itemVm,
                pickerFactory: pickerFactory,
              )
            : LoginPage(authViewModel: authVm),
      ),
    );
  }
}
