import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// Geographic helpers for sampling positions along route polylines.
class RoutePathInterpolation {
  const RoutePathInterpolation();

  static const _dist = Distance();

  double polylineLengthM(List<LatLng> points) {
    if (points.length < 2) return 0;
    var sum = 0.0;
    for (var i = 0; i < points.length - 1; i++) {
      sum += _dist(points[i], points[i + 1]);
    }
    return sum;
  }

  /// [t] is normalized progress along the path (0 = start, 1 = end).
  LatLng pointAtProgress(List<LatLng> points, double t) {
    if (points.isEmpty) return const LatLng(0, 0);
    if (points.length == 1) return points.first;
    t = t.clamp(0.0, 1.0);
    if (t <= 0) return points.first;
    if (t >= 1) return points.last;

    final total = polylineLengthM(points);
    if (total <= 0) return points.first;

    final target = total * t;
    var walked = 0.0;
    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      final seg = _dist(a, b);
      if (walked + seg >= target) {
        final segT = seg > 0 ? (target - walked) / seg : 0.0;
        return LatLng(
          a.latitude + (b.latitude - a.latitude) * segT,
          a.longitude + (b.longitude - a.longitude) * segT,
        );
      }
      walked += seg;
    }
    return points.last;
  }

  /// Closest normalized progress for a GPS point on the polyline.
  double progressForPosition(List<LatLng> points, LatLng position) {
    if (points.length < 2) return 0;
    final total = polylineLengthM(points);
    if (total <= 0) return 0;

    var bestT = 0.0;
    var bestDist = double.infinity;
    var walked = 0.0;
    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i];
      final b = points[i + 1];
      final seg = _dist(a, b);
      const steps = 12;
      for (var s = 0; s <= steps; s++) {
        final segT = s / steps;
        final sample = LatLng(
          a.latitude + (b.latitude - a.latitude) * segT,
          a.longitude + (b.longitude - a.longitude) * segT,
        );
        final d = _dist(position, sample);
        if (d < bestDist) {
          bestDist = d;
          bestT = (walked + seg * segT) / total;
        }
      }
      walked += seg;
    }
    return bestT.clamp(0.0, 1.0);
  }

  double bearingBetween(LatLng from, LatLng to) {
    final dLon = (to.longitude - from.longitude) * math.pi / 180;
    final lat1 = from.latitude * math.pi / 180;
    final lat2 = to.latitude * math.pi / 180;
    final y = math.sin(dLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  double bearingAtProgress(List<LatLng> points, double t) {
    const eps = 0.002;
    final p = pointAtProgress(points, t);
    final q = pointAtProgress(points, (t + eps).clamp(0.0, 1.0));
    return bearingBetween(p, q);
  }
}
