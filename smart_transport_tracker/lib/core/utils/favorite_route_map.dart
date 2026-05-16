import 'package:latlong2/latlong.dart';

import '../constants/app_constants.dart';
import '../../models/transport_models.dart';
import '../../services/demo_data_service.dart';

/// Maps favorite origin/destination labels (same style as route planner)
/// to approximate coordinates using demo stops, with a stable fallback.
class FavoriteRouteMap {
  FavoriteRouteMap._();

  static TransportStop? _matchStop(String text) {
    final q = text.trim().toLowerCase();
    if (q.isEmpty) return null;
    final stops = DemoDataService.instance.stops;
    for (final s in stops) {
      final n = s.name.toLowerCase();
      if (n.contains(q) || q.contains(n)) return s;
    }
    return null;
  }

  /// Primary map anchor: destination stop, else origin, else city centre + hash offset.
  static LatLng anchorForFavorite(FavoriteRoute f) {
    final dest = _matchStop(f.destination);
    if (dest != null) {
      return LatLng(dest.latitude, dest.longitude);
    }
    final origin = _matchStop(f.origin);
    if (origin != null) {
      return LatLng(origin.latitude, origin.longitude);
    }
    final h = f.id.hashCode;
    return LatLng(
      AppConstants.defaultLatitude + (h % 100) / 8000,
      AppConstants.defaultLongitude + (h % 97) / 8000,
    );
  }

  /// Endpoints for a polyline when both ends resolve to stops.
  static List<LatLng> polylineForFavorite(FavoriteRoute f) {
    final o = _matchStop(f.origin);
    final d = _matchStop(f.destination);
    if (o != null && d != null) {
      return [
        LatLng(o.latitude, o.longitude),
        LatLng(d.latitude, d.longitude),
      ];
    }
    final p = anchorForFavorite(f);
    return [p];
  }
}
