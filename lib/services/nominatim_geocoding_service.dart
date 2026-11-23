import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;

import 'package:http/http.dart' as http;

import '../models/geo_place.dart';
import 'geocoding_service.dart';
import 'service_exceptions.dart';

/// Implementasi [GeocodingService] memakai Nominatim (OpenStreetMap).
///
/// Mengikuti kebijakan pemakaian layanan publik:
/// - User-Agent yang mengidentifikasi aplikasi (kontak opsional lewat
///   `--dart-define=NOMINATIM_CONTACT=email@contoh.com`, tidak ditulis di kode),
/// - paling banyak 1 request per detik ([minInterval]),
/// - tanpa key; atribusi "© OpenStreetMap contributors" ditampilkan di UI.
class NominatimGeocodingService implements GeocodingService {
  NominatimGeocodingService({
    http.Client? client,
    String? userAgent,
    this.host = 'nominatim.openstreetmap.org',
    this.timeout = const Duration(seconds: 10),
    this.minInterval = const Duration(seconds: 1),
  })  : _client = client ?? http.Client(),
        userAgent = userAgent ?? buildUserAgent();

  final http.Client _client;
  final String userAgent;
  final String host;
  final Duration timeout;
  final Duration minInterval;

  DateTime? _lastRequestAt;

  /// User-Agent aplikasi. Kontak diambil dari `--dart-define` bila ada.
  static String buildUserAgent() {
    const contact = String.fromEnvironment('NOMINATIM_CONTACT');
    const base = 'StokKu/2.0 (Tugas 2 TI253304, ITB STIKOM Bali';
    return contact.isEmpty ? '$base)' : '$base; kontak: $contact)';
  }

  @override
  Future<GeoPlace> reverse(double latitude, double longitude) async {
    final uri = Uri.https(host, '/reverse', {
      'format': 'jsonv2',
      'lat': latitude.toString(),
      'lon': longitude.toString(),
      'zoom': '18',
      'addressdetails': '1',
      'accept-language': 'id',
    });
    final json = await _getJson(uri);
    if (json is! Map<String, dynamic>) {
      throw const ApiException(ApiErrorKind.badData);
    }
    // Koordinat di area tanpa data OSM: HTTP 200 dengan {"error": "..."}.
    if (json.containsKey('error')) {
      throw const ApiException(ApiErrorKind.notFound);
    }
    return _parse(() => GeoPlace.fromJson(json));
  }

  @override
  Future<List<GeoPlace>> search(String query) async {
    final uri = Uri.https(host, '/search', {
      'q': query.trim(),
      'format': 'jsonv2',
      'limit': '5',
      'addressdetails': '1',
      'countrycodes': 'id',
      'accept-language': 'id',
    });
    final json = await _getJson(uri);
    if (json is! List<dynamic>) {
      throw const ApiException(ApiErrorKind.badData);
    }
    return _parse(
      () => json
          .map((e) => GeoPlace.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Menjaga jarak antar request minimal [minInterval] (batas 1 req/detik).
  Future<void> _throttle() async {
    final last = _lastRequestAt;
    if (last != null) {
      final wait = minInterval - DateTime.now().difference(last);
      if (wait > Duration.zero) await Future<void>.delayed(wait);
    }
    _lastRequestAt = DateTime.now();
  }

  /// GET + validasi status + decode JSON. Semua kegagalan menjadi [ApiException].
  Future<Object?> _getJson(Uri uri) async {
    await _throttle();
    final http.Response response;
    try {
      response = await _client.get(
        uri,
        headers: {'User-Agent': userAgent, 'Accept': 'application/json'},
      ).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(ApiErrorKind.timeout);
    } on SocketException {
      throw const ApiException(ApiErrorKind.noConnection);
    } on http.ClientException {
      throw const ApiException(ApiErrorKind.noConnection);
    }

    final code = response.statusCode;
    if (code == 429) {
      throw ApiException(ApiErrorKind.rateLimited, statusCode: code);
    }
    if (code >= 500) {
      throw ApiException(ApiErrorKind.server, statusCode: code);
    }
    if (code != 200) {
      throw ApiException(ApiErrorKind.client, statusCode: code);
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const ApiException(ApiErrorKind.badData);
    }
  }

  T _parse<T>(T Function() build) {
    try {
      return build();
    } on FormatException {
      throw const ApiException(ApiErrorKind.badData);
    } on TypeError {
      throw const ApiException(ApiErrorKind.badData);
    }
  }
}
