import 'package:flutter_test/flutter_test.dart';
import 'package:stokku/utils/geo.dart';

void main() {
  group('distanceMeters', () {
    test('titik yang sama berjarak 0', () {
      expect(distanceMeters(-8.65, 115.2167, -8.65, 115.2167), 0);
    });

    test('1 derajat lintang sekitar 111,2 km', () {
      expect(distanceMeters(0, 0, 1, 0), closeTo(111195, 100));
    });

    test('simetris: A ke B sama dengan B ke A', () {
      final ab = distanceMeters(-8.65, 115.2167, -8.7184, 115.1686);
      final ba = distanceMeters(-8.7184, 115.1686, -8.65, 115.2167);
      expect(ab, closeTo(ba, 0.001));
    });
  });

  test('roundCoord membulatkan ke 5 desimal', () {
    expect(roundCoord(-8.6500049), -8.65);
    expect(roundCoord(115.2167049), 115.2167);
  });

  group('formatJarak', () {
    test('di bawah 1 km memakai meter', () {
      expect(formatJarak(850.4), '850 m');
    });
    test('di atas 1 km memakai km dengan koma', () {
      expect(formatJarak(2449), '2,4 km');
    });
  });

  test('mapUri memuat koordinat', () {
    final uri = mapUri(-8.65, 115.2167);
    expect(uri.host, 'www.openstreetmap.org');
    expect(uri.queryParameters['mlat'], '-8.65');
  });
}
