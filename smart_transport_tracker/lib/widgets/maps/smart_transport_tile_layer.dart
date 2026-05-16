import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../core/constants/app_constants.dart';
import '../../maps/cached_osm_tile_provider.dart';

/// OSM tiles with on-disk caching for offline reuse.
class SmartTransportTileLayer extends StatelessWidget {
  const SmartTransportTileLayer({
    super.key,
    required this.userAgentPackageName,
  });

  final String userAgentPackageName;

  @override
  Widget build(BuildContext context) {
    return TileLayer(
      urlTemplate: AppConstants.mapTileUrl,
      userAgentPackageName: userAgentPackageName,
      tileProvider: CachedOsmTileProvider(),
    );
  }
}
