import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stokku/services/nominatim_geocoding_service.dart';
import 'package:stokku/services/service_exceptions.dart';

http.Response _json(String body, [int status = 200]) => http.Response(
      body,
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

NominatimGeocodingService _service(
  Future<http.Response> Function(http.Request) handler, {
  Duration minInterval = Duration.zero,
}) =>
    NominatimGeocodingService(
      client: MockClient(handler),
      minInterval: minInterval,
    );

const _reverseBody = '''
{"place_id":1,"lat":"-8.6781","lon":"115.2625","display_name":"Jalan Danau Tamblingan, Sanur Kauh, Denpasar, Bali, Indonesia",
 "address":{"road":"Jalan Danau Tamblingan","suburb":"Sanur Kauh","city":"Denpasar","state":"Bali"}}
''';

Future<ApiException> _catch(Future<Object?> Function() call) async {
  try {
    await call();
  } on ApiException catch (e) {
    return e;
  }
  throw StateError('ApiException tidak dilempar');
}

void main() {
  group('reverse', () {
    test('sukses: parameter benar, User-Agent terkirim, JSON terparse',
        () async {
      late http.Request captured;
      final service = _service((request) async {
        captured = request;
        return _json(_reverseBody);
      });

      final place = await service.reverse(-8.65, 115.2167);

      expect(captured.url.host, 'nominatim.openstreetmap.org');
      expect(captured.url.path, '/reverse');
      expect(captured.url.queryParameters['format'], 'jsonv2');
      expect(captured.url.queryParameters['lat'], '-8.65');
      expect(captured.url.queryParameters['lon'], '115.2167');
      expect(captured.url.queryParameters['zoom'], '18');
      expect(captured.url.queryParameters['accept-language'], 'id');
      expect(captured.headers['User-Agent'], contains('StokKu'));
      expect(place.alamatRingkas,
          'Jalan Danau Tamblingan, Sanur Kauh, Denpasar, Bali');
    });

    test('body berisi "error" (tanpa data OSM) -> notFound', () async {
      final service =
          _service((_) async => _json('{"error":"Unable to geocode"}'));
      final e = await _catch(() => service.reverse(0, 0));
      expect(e.kind, ApiErrorKind.notFound);
    });

    test('status 500 -> server', () async {
      final service = _service((_) async => _json('{}', 503));
      final e = await _catch(() => service.reverse(0, 0));
      expect(e.kind, ApiErrorKind.server);
      expect(e.statusCode, 503);
    });

    test('status 429 -> rateLimited', () async {
      final service = _service((_) async => _json('{}', 429));
      final e = await _catch(() => service.reverse(0, 0));
      expect(e.kind, ApiErrorKind.rateLimited);
    });

    test('status 403 -> client', () async {
      final service = _service((_) async => _json('{}', 403));
      final e = await _catch(() => service.reverse(0, 0));
      expect(e.kind, ApiErrorKind.client);
      expect(e.message, contains('403'));
    });

    test('body bukan JSON -> badData', () async {
      final service = _service((_) async => _json('<html>maaf</html>'));
      final e = await _catch(() => service.reverse(0, 0));
      expect(e.kind, ApiErrorKind.badData);
    });

    test('JSON tidak sesuai skema (lat bukan angka) -> badData', () async {
      final service = _service(
        (_) async => _json('{"lat":"abc","lon":"115.2","display_name":"x"}'),
      );
      final e = await _catch(() => service.reverse(0, 0));
      expect(e.kind, ApiErrorKind.badData);
    });

    test('tanpa koneksi (SocketException) -> noConnection', () async {
      final service =
          _service((_) async => throw const SocketException('offline'));
      final e = await _catch(() => service.reverse(0, 0));
      expect(e.kind, ApiErrorKind.noConnection);
    });

    test('ClientException -> noConnection', () async {
      final service =
          _service((_) async => throw http.ClientException('putus'));
      final e = await _catch(() => service.reverse(0, 0));
      expect(e.kind, ApiErrorKind.noConnection);
    });

    test('TimeoutException -> timeout', () async {
      final service =
          _service((_) async => throw TimeoutException('terlalu lama'));
      final e = await _catch(() => service.reverse(0, 0));
      expect(e.kind, ApiErrorKind.timeout);
    });
  });

  group('search', () {
    test('mengembalikan daftar kandidat dan memakai parameter benar', () async {
      late http.Request captured;
      final service = _service((request) async {
        captured = request;
        return _json('[$_reverseBody, $_reverseBody]');
      });

      final results = await service.search('  Jalan Danau Tamblingan Sanur ');

      expect(results.length, 2);
      expect(captured.url.path, '/search');
      expect(captured.url.queryParameters['q'], 'Jalan Danau Tamblingan Sanur');
      expect(captured.url.queryParameters['limit'], '5');
      expect(captured.url.queryParameters['countrycodes'], 'id');
    });

    test('hasil kosong -> daftar kosong (bukan error)', () async {
      final service = _service((_) async => _json('[]'));
      expect(await service.search('zzzzzz'), isEmpty);
    });

    test('respons bukan daftar -> badData', () async {
      final service = _service((_) async => _json('{"a":1}'));
      final e = await _catch(() => service.search('abc'));
      expect(e.kind, ApiErrorKind.badData);
    });
  });

  test('jeda antar request minimal sesuai minInterval (batas 1 req/detik)',
      () async {
    final service = _service(
      (_) async => _json('[]'),
      minInterval: const Duration(milliseconds: 200),
    );
    final watch = Stopwatch()..start();
    await service.search('abc');
    await service.search('abc');
    expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(190));
  });

  test('User-Agent bawaan mengidentifikasi aplikasi', () {
    expect(NominatimGeocodingService.buildUserAgent(), contains('StokKu/2.0'));
  });
}
