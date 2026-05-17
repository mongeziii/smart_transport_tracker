import 'package:flutter_test/flutter_test.dart';
import 'package:smart_transport_tracker/core/utils/formatters.dart';
import 'package:smart_transport_tracker/core/utils/geo_utils.dart';
import 'package:smart_transport_tracker/core/utils/validators.dart';
import 'package:smart_transport_tracker/services/routing_service.dart';

void main() {
  group('Validators', () {
    test('rejects invalid emails', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('foo'), isNotNull);
      expect(Validators.email('foo@bar'), isNotNull);
    });

    test('accepts valid emails', () {
      expect(Validators.email('hello@world.com'), isNull);
      expect(Validators.email('a.b+c@x.co.za'), isNull);
    });

    test('password length', () {
      expect(Validators.password(''), isNotNull);
      expect(Validators.password('123'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });

    test('confirm password matches', () {
      expect(Validators.confirmPassword('abc123', 'abc123'), isNull);
      expect(Validators.confirmPassword('abc123', 'xyz789'), isNotNull);
    });
  });

  group('Formatters', () {
    test('distance formatting', () {
      expect(Formatters.distance(450), '450 m');
      expect(Formatters.distance(1500), '1.5 km');
    });

    test('duration formatting', () {
      expect(Formatters.duration(const Duration(seconds: 30)), '< 1 min');
      expect(Formatters.duration(const Duration(minutes: 45)), '45 min');
      expect(Formatters.duration(const Duration(minutes: 90)), '1h 30m');
      expect(Formatters.duration(const Duration(hours: 2)), '2h');
    });

    test('currency formatting', () {
      expect(Formatters.currency(12.5), contains('12.50'));
    });
  });

  group('GeoUtils', () {
    test('haversine distance is close to expected', () {
      // Durban Station -> uShaka should be roughly 1.7-2km
      final d = GeoUtils.haversineMeters(
        -29.8579,
        31.0292,
        -29.8676,
        31.0440,
      );
      expect(d, greaterThan(1500));
      expect(d, lessThan(2500));
    });

    test('bearing is within 0-360', () {
      final b = GeoUtils.bearingDegrees(0, 0, 1, 1);
      expect(b, inInclusiveRange(0, 360));
    });
  });

  group('Fare estimation', () {
    test('basic fare scales with distance', () {
      final f1 = RoutingService.estimateFare(
          distanceKm: 1, transportType: 'taxi');
      final f10 = RoutingService.estimateFare(
          distanceKm: 10, transportType: 'taxi');
      expect(f10, greaterThan(f1));
    });

    test('rapid is more expensive than minibus', () {
      final m = RoutingService.estimateFare(
          distanceKm: 5, transportType: 'minibus');
      final r = RoutingService.estimateFare(
          distanceKm: 5, transportType: 'rapid');
      expect(r, greaterThan(m));
    });
  });
}
