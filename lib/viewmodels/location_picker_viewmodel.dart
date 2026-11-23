import 'package:flutter/foundation.dart';

import '../models/geo_place.dart';
import '../models/storage_location.dart';
import '../services/geocoding_service.dart';
import '../services/location_service.dart';
import '../services/service_exceptions.dart';
import '../utils/geo.dart';

/// Penyebab pesan yang sedang tampil; menentukan tombol aksi di UI.
enum LocationIssue {
  none,
  serviceDisabled,
  denied,
  deniedForever,
  timeout,
  geocodingFailed,
}

/// Membuat ViewModel pemilih lokasi untuk sebuah form (lokasi awal opsional).
typedef LocationPickerFactory = LocationPickerViewModel Function(
  StorageLocation? initial,
);

/// State pemilihan lokasi pada form barang:
/// GPS (device) -> koordinat -> Nominatim /reverse (API) -> alamat,
/// atau pencarian manual lewat Nominatim /search bila GPS tidak dipakai.
class LocationPickerViewModel extends ChangeNotifier {
  LocationPickerViewModel(
    this._location,
    this._geocoding, {
    StorageLocation? initial,
  }) : _selected = initial;

  final LocationService _location;
  final GeocodingService _geocoding;

  StorageLocation? _selected;
  bool _busy = false;
  LocationIssue _issue = LocationIssue.none;
  String? _message;

  bool _searching = false;
  bool _searched = false;
  String? _searchMessage;
  List<GeoPlace> _results = const [];

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Respons API/GPS bisa tiba setelah form ditutup; abaikan notifikasinya.
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  StorageLocation? get selected => _selected;
  bool get busy => _busy;
  LocationIssue get issue => _issue;
  String? get message => _message;

  bool get searching => _searching;
  bool get searched => _searched;
  String? get searchMessage => _searchMessage;
  List<GeoPlace> get results => _results;

  /// Tombol "Pakai lokasi saya": izin -> GPS -> alamat dari API.
  Future<void> useMyLocation() async {
    if (_busy) return;
    _busy = true;
    _issue = LocationIssue.none;
    _message = null;
    notifyListeners();
    try {
      final access = await _location.ensureAccess();
      if (!access.isGranted) {
        _issue = switch (access) {
          LocationAccess.serviceDisabled => LocationIssue.serviceDisabled,
          LocationAccess.deniedForever => LocationIssue.deniedForever,
          _ => LocationIssue.denied,
        };
        _message = explainAccess(access);
        return;
      }
      final point = await _location.getCurrent();
      _selected = StorageLocation(
        alamat: '',
        latitude: roundCoord(point.latitude),
        longitude: roundCoord(point.longitude),
      );
      await _fillAddress();
    } on DeviceException catch (e) {
      _issue = switch (e.code) {
        'timeout' => LocationIssue.timeout,
        'service_disabled' => LocationIssue.serviceDisabled,
        'denied' => LocationIssue.denied,
        _ => LocationIssue.none,
      };
      _message = e.message;
    } on Exception {
      _message = 'Terjadi kesalahan saat mengambil lokasi. Coba lagi.';
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Mengulang pengambilan alamat untuk koordinat yang sudah ada
  /// (tanpa mengambil GPS lagi) setelah API gagal.
  Future<void> retryAddress() async {
    if (_busy || _selected == null) return;
    _busy = true;
    _issue = LocationIssue.none;
    _message = null;
    notifyListeners();
    try {
      await _fillAddress();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Koordinat -> alamat. Bila API gagal, koordinat tetap tersimpan.
  Future<void> _fillAddress() async {
    final current = _selected;
    if (current == null) return;
    try {
      final place = await _geocoding.reverse(
        current.latitude,
        current.longitude,
      );
      _selected = current.copyWith(alamat: place.alamatRingkas);
    } on ApiException catch (e) {
      _issue = LocationIssue.geocodingFailed;
      _message = 'Alamat belum bisa diambil. ${e.message} '
          'Koordinat tetap tersimpan; isi alamat manual atau coba lagi.';
    }
  }

  /// Alternatif tanpa GPS: cari alamat (Nominatim /search).
  Future<void> search(String query) async {
    if (_searching) return;
    final q = query.trim();
    if (q.length < 3) {
      _searchMessage = 'Ketik minimal 3 karakter untuk mencari alamat.';
      notifyListeners();
      return;
    }
    _searching = true;
    _searchMessage = null;
    notifyListeners();
    try {
      _results = await _geocoding.search(q);
      _searched = true;
    } on ApiException catch (e) {
      _results = const [];
      _searched = false;
      _searchMessage = e.message;
    } finally {
      _searching = false;
      notifyListeners();
    }
  }

  /// Memilih salah satu kandidat hasil pencarian.
  void selectPlace(GeoPlace place) {
    _selected = StorageLocation(
      alamat: place.alamatRingkas,
      latitude: roundCoord(place.latitude),
      longitude: roundCoord(place.longitude),
    );
    _issue = LocationIssue.none;
    _message = null;
    notifyListeners();
  }

  /// Mengedit alamat secara manual (koordinat tidak berubah).
  void setManualAddress(String text) {
    final current = _selected;
    if (current == null) return;
    _selected = current.copyWith(alamat: text.trim());
    notifyListeners();
  }

  /// Menghapus lokasi dari barang.
  void clear() {
    _selected = null;
    _issue = LocationIssue.none;
    _message = null;
    notifyListeners();
  }

  Future<void> openAppSettings() => _location.openAppSettings();

  Future<void> openLocationSettings() => _location.openLocationSettings();
}
