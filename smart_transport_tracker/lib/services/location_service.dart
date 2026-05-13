import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../config/env_config.dart';
import '../core/errors/failures.dart';
import '../core/utils/app_logger.dart';
import '../core/utils/result.dart';

class LocationService {
  LocationService._();
  static final LocationService instance = LocationService._();

  LatLng get fallback => LatLng(EnvConfig.defaultLat, EnvConfig.defaultLng);

  Future<Result<LatLng>> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return Success(fallback);
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return Success(fallback);
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 8),
      );
      return Success(LatLng(pos.latitude, pos.longitude));
    } catch (e, st) {
      AppLogger.w('Location lookup failed: $e');
      AppLogger.d(st);
      return const FailureResult(LocationFailure());
    }
  }

  Stream<LatLng> watchPosition() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).map((p) => LatLng(p.latitude, p.longitude));
  }
}
