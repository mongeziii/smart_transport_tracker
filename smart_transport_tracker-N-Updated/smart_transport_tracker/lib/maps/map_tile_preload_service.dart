import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';

import '../core/constants/app_constants.dart';
import 'cached_osm_tile_provider.dart';

/// Pre-downloads OSM tiles into [osmMapTileCacheManager] for offline commute areas.
class MapTilePreloadService {
  MapTilePreloadService._();
  static final MapTilePreloadService instance = MapTilePreloadService._();

  static int _lon2tileX(double lon, int z) {
    final n = 1 << z;
    return ((lon + 180) / 360 * n).floor().clamp(0, n - 1);
  }

  static int _lat2tileY(double lat, int z) {
    final latRad = lat * math.pi / 180;
    final n = 1 << z;
    final y = (1 -
            (math.log(math.tan(latRad) + 1 / math.cos(latRad)) / math.pi)) /
        2 *
        n;
    return y.floor().clamp(0, n - 1);
  }

  /// Iterates tile URLs covering [bounds] at zoom levels in `[minZoom, maxZoom]`.
  static Iterable<String> tileUrlsForBounds(
    LatLngBounds bounds, {
    int minZoom = 13,
    int maxZoom = 15,
    String urlTemplate = AppConstants.mapTileUrl,
  }) sync* {
    final sw = bounds.southWest;
    final ne = bounds.northEast;
    for (var z = minZoom; z <= maxZoom; z++) {
      final x0 = math.min(_lon2tileX(sw.longitude, z), _lon2tileX(ne.longitude, z));
      final x1 = math.max(_lon2tileX(sw.longitude, z), _lon2tileX(ne.longitude, z));
      final yN = math.min(_lat2tileY(ne.latitude, z), _lat2tileY(sw.latitude, z));
      final yS = math.max(_lat2tileY(ne.latitude, z), _lat2tileY(sw.latitude, z));
      const maxTilesPerZoom = 48;
      var count = 0;
      for (var x = x0; x <= x1 && count < maxTilesPerZoom; x++) {
        for (var y = yN; y <= yS && count < maxTilesPerZoom; y++) {
          count++;
          yield urlTemplate
              .replaceAll('{z}', '$z')
              .replaceAll('{x}', '$x')
              .replaceAll('{y}', '$y');
        }
      }
    }
  }

  /// Fire-and-forget preload; failures are ignored per tile.
  Future<void> preloadUrls(Iterable<String> urls) async {
    for (final u in urls) {
      try {
        await osmMapTileCacheManager.downloadFile(u);
      } catch (_) {}
    }
  }
}
