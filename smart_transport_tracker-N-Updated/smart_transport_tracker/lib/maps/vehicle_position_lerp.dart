import 'dart:ui' show lerpDouble;

import 'package:flutter/animation.dart';
import 'package:latlong2/latlong.dart';

import '../models/vehicle.dart';

/// Smoothly interpolates vehicle GPS updates for map markers.
class VehiclePositionLerper {
  VehiclePositionLerper({this.duration = const Duration(milliseconds: 900)});

  final Duration duration;

  final Map<String, LatLng> _start = {};
  final Map<String, LatLng> _end = {};
  final Map<String, int> _startMs = {};

  bool needsTickAt(int nowMs) {
    for (final id in _end.keys) {
      final t0 = _startMs[id];
      if (t0 == null) continue;
      if (nowMs - t0 < duration.inMilliseconds) return true;
    }
    return false;
  }

  void sync(List<Vehicle> vehicles, int nowMs) {
    final ids = <String>{};
    for (final v in vehicles) {
      ids.add(v.id);
      final target = LatLng(v.latitude, v.longitude);
      if (!_end.containsKey(v.id)) {
        _start[v.id] = target;
        _end[v.id] = target;
        _startMs[v.id] = nowMs;
        continue;
      }
      final prev = _end[v.id]!;
      if (prev.latitude == target.latitude &&
          prev.longitude == target.longitude) {
        continue;
      }
      _start[v.id] = positionForId(v.id, nowMs);
      _end[v.id] = target;
      _startMs[v.id] = nowMs;
    }
    _start.removeWhere((k, _) => !ids.contains(k));
    _end.removeWhere((k, _) => !ids.contains(k));
    _startMs.removeWhere((k, _) => !ids.contains(k));
  }

  LatLng positionForId(String id, int nowMs) {
    final a = _start[id];
    final b = _end[id];
    if (a == null || b == null) {
      return b ?? const LatLng(0, 0);
    }
    final t0 = _startMs[id] ?? nowMs;
    var t = (nowMs - t0) / duration.inMilliseconds;
    if (t >= 1) return b;
    if (t <= 0) return a;
    t = Curves.easeOutCubic.transform(t);
    return LatLng(
      lerpDouble(a.latitude, b.latitude, t)!,
      lerpDouble(a.longitude, b.longitude, t)!,
    );
  }

  LatLng positionFor(Vehicle v, int nowMs) => positionForId(v.id, nowMs);
}
