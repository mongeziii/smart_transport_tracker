import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../config/env_config.dart';
import '../core/errors/failures.dart';
import '../core/utils/app_logger.dart';
import '../core/utils/result.dart';

class LocationService {
  LocationService._();
  static final LocationService instance = LocationService._();

  static const LocationSettings _settings = LocationSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 10,
  );

  LatLng get fallback => LatLng(EnvConfig.defaultLat, EnvConfig.defaultLng);

  Future<bool> requestPermission() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return false;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      return permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
    } catch (e, st) {
      AppLogger.w('Location permission lookup failed: $e');
      AppLogger.d(st);
      return false;
    }
  }

  Future<Position?> getCurrentPosition() async {
    final granted = await requestPermission();
    if (!granted) return null;
    return Geolocator.getCurrentPosition();
  }

  Future<Result<LatLng>> getCurrentLocation() async {
    try {
      final pos = await getCurrentPosition();
      if (pos == null) {
        return Success(fallback);
      }
      return Success(LatLng(pos.latitude, pos.longitude));
    } catch (e, st) {
      AppLogger.w('Location lookup failed: $e');
      AppLogger.d(st);
      return const FailureResult(LocationFailure());
    }
  }

  Stream<Position> getPositionStream() =>
      Geolocator.getPositionStream(locationSettings: _settings);

  Stream<LatLng> watchPosition() =>
      getPositionStream().map((p) => LatLng(p.latitude, p.longitude));
}
