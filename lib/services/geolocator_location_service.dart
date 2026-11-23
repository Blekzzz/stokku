import 'dart:async';

import 'package:geolocator/geolocator.dart';

import 'location_service.dart';
import 'service_exceptions.dart';

/// Implementasi [LocationService] memakai package `geolocator`.
class GeolocatorLocationService implements LocationService {
  @override
  Future<LocationAccess> ensureAccess() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocationAccess.serviceDisabled;
      }
      var permission = await Geolocator.checkPermission(); // tanpa dialog
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission(); // dialog sistem
      }
      return switch (permission) {
        LocationPermission.always ||
        LocationPermission.whileInUse =>
          LocationAccess.granted,
        LocationPermission.deniedForever => LocationAccess.deniedForever,
        LocationPermission.denied ||
        LocationPermission.unableToDetermine =>
          LocationAccess.denied,
      };
    } on PermissionDefinitionsNotFoundException {
      throw const DeviceException(
        'Izin lokasi belum dideklarasikan di aplikasi (AndroidManifest.xml / Info.plist).',
        code: 'not_declared',
      );
    }
  }

  @override
  Future<GeoPoint> getCurrent() async {
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15), // jangan menunggu selamanya
        ),
      );
      return GeoPoint(
        latitude: p.latitude,
        longitude: p.longitude,
        accuracyMeters: p.accuracy,
      );
    } on TimeoutException {
      throw const DeviceException(
        'Lokasi belum didapat. Coba lagi di tempat yang lebih terbuka.',
        code: 'timeout',
      );
    } on LocationServiceDisabledException {
      throw const DeviceException(
        'Layanan lokasi (GPS) sedang mati. Nyalakan lokasi di perangkat Anda.',
        code: 'service_disabled',
      );
    } on PermissionDeniedException {
      throw const DeviceException(
        'Izin lokasi ditolak.',
        code: 'denied',
      );
    }
  }

  @override
  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }

  @override
  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }
}
