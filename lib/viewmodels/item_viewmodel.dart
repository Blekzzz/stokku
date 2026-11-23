import 'package:flutter/foundation.dart';

import '../models/item.dart';
import '../repositories/item_repository.dart';
import '../services/location_service.dart';
import '../services/service_exceptions.dart';
import '../utils/geo.dart';

class ItemViewModel extends ChangeNotifier {
  ItemViewModel(this._repo, {LocationService? locationService})
      : _location = locationService;

  final ItemRepository _repo;
  final LocationService? _location;
  List<Item> _items = [];
  String _query = '';

  // Tugas 2: mode "terdekat" memakai posisi GPS saat ini.
  // Posisi hanya disimpan di memori dan dibuang saat mode dimatikan.
  GeoPoint? _current;
  bool _nearestMode = false;
  bool _locating = false;
  String? _nearbyMessage;
  LocationAccess? _nearbyAccess;

  bool get nearestMode => _nearestMode;
  bool get locating => _locating;
  String? get nearbyMessage => _nearbyMessage;
  LocationAccess? get nearbyAccess => _nearbyAccess;

  /// Jarak (meter) dari posisi saat ini ke lokasi barang; null bila tidak ada.
  double? distanceTo(Item item) {
    final here = _current;
    final lokasi = item.lokasi;
    if (here == null || lokasi == null) return null;
    return distanceMeters(
      here.latitude,
      here.longitude,
      lokasi.latitude,
      lokasi.longitude,
    );
  }

  int _byName(Item a, Item b) =>
      a.nama.toLowerCase().compareTo(b.nama.toLowerCase());

  /// Daftar barang yang sudah difilter pencarian. Urutan: nama, atau
  /// jarak terdekat (barang tanpa lokasi di akhir) saat mode terdekat aktif.
  List<Item> get items {
    final q = _query.toLowerCase();
    final result = _items
        .where((e) =>
            e.nama.toLowerCase().contains(q) ||
            e.kategori.toLowerCase().contains(q))
        .toList();
    if (_nearestMode && _current != null) {
      result.sort((a, b) {
        final da = distanceTo(a);
        final db = distanceTo(b);
        if (da == null && db == null) return _byName(a, b);
        if (da == null) return 1;
        if (db == null) return -1;
        final byDistance = da.compareTo(db);
        return byDistance != 0 ? byDistance : _byName(a, b);
      });
    } else {
      result.sort(_byName);
    }
    return result;
  }

  int get totalJenis => _items.length;
  int get totalStok => _items.fold(0, (sum, e) => sum + e.jumlah);

  Future<void> load() async {
    _items = await _repo.getAll();
    notifyListeners();
  }

  Future<void> add(Item item) async {
    await _repo.add(item);
    await load();
  }

  Future<void> update(Item item) async {
    await _repo.update(item);
    await load();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await load();
  }

  void setQuery(String value) {
    _query = value.trim();
    notifyListeners();
  }

  /// Menyalakan/mematikan mode terdekat. Saat dinyalakan: izin -> GPS.
  /// Bila gagal, daftar tetap berurutan nama dan pesan ditampilkan.
  Future<void> toggleNearest() async {
    if (_locating) return;
    if (_nearestMode) {
      _nearestMode = false;
      _current = null;
      notifyListeners();
      return;
    }
    final service = _location;
    if (service == null) return;
    _locating = true;
    _nearbyMessage = null;
    _nearbyAccess = null;
    notifyListeners();
    try {
      final access = await service.ensureAccess();
      if (!access.isGranted) {
        _nearbyAccess = access;
        _nearbyMessage = explainAccess(access);
        return;
      }
      _current = await service.getCurrent();
      _nearestMode = true;
    } on DeviceException catch (e) {
      _nearbyMessage = e.message;
    } on Exception {
      _nearbyMessage = 'Terjadi kesalahan saat mengambil lokasi. Coba lagi.';
    } finally {
      _locating = false;
      notifyListeners();
    }
  }

  Future<void> openAppSettings() async => _location?.openAppSettings();

  Future<void> openLocationSettings() async =>
      _location?.openLocationSettings();
}
