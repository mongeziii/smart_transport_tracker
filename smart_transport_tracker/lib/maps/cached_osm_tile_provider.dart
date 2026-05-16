import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_map/flutter_map.dart';

/// Shared disk cache for OSM raster tiles (survives restarts; supports offline).
final CacheManager osmMapTileCacheManager = CacheManager(
  Config(
    'smart_transport_osm_tiles_v1',
    stalePeriod: const Duration(days: 14),
    maxNrOfCacheObjects: 900,
  ),
);

/// [TileProvider] that reads/writes tiles via [osmMapTileCacheManager].
///
/// When the network and cache both miss, decodes [TileProvider.transparentImage]
/// so the layer fails gracefully (pair with an offline ribbon in the UI).
class CachedOsmTileProvider extends TileProvider {
  CachedOsmTileProvider({
    super.headers,
    CacheManager? cacheManager,
  }) : _cache = cacheManager ?? osmMapTileCacheManager;

  final CacheManager _cache;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return _CachedOsmTileImageProvider(
      url: getTileUrl(coordinates, options),
      fallbackUrl: getTileFallbackUrl(coordinates, options),
      headers: Map<String, String>.from(headers),
      cache: _cache,
    );
  }
}

@immutable
class _CachedOsmTileImageProvider
    extends ImageProvider<_CachedOsmTileImageProvider> {
  const _CachedOsmTileImageProvider({
    required this.url,
    required this.fallbackUrl,
    required this.headers,
    required this.cache,
  });

  final String url;
  final String? fallbackUrl;
  final Map<String, String> headers;
  final CacheManager cache;

  @override
  Future<_CachedOsmTileImageProvider> obtainKey(
    ImageConfiguration configuration,
  ) =>
      SynchronousFuture<_CachedOsmTileImageProvider>(this);

  @override
  ImageStreamCompleter loadImage(
    _CachedOsmTileImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(key, decode),
      scale: 1,
      debugLabel: url,
      informationCollector: () => [
        DiagnosticsProperty('URL', url),
        DiagnosticsProperty('Fallback URL', fallbackUrl),
      ],
    );
  }

  Future<Codec> _loadAsync(
    _CachedOsmTileImageProvider key,
    ImageDecoderCallback decode, {
    bool useFallback = false,
  }) async {
    late final String target;
    if (useFallback) {
      final f = fallbackUrl;
      if (f == null) return _transparent(decode);
      target = f;
    } else {
      target = url;
    }
    try {
      final file = await cache.getSingleFile(target, headers: headers);
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) throw StateError('empty tile');
      return decode(await ImmutableBuffer.fromUint8List(bytes));
    } catch (_) {
      if (!useFallback && fallbackUrl != null) {
        return _loadAsync(key, decode, useFallback: true);
      }
      return _transparent(decode);
    }
  }

  Future<Codec> _transparent(ImageDecoderCallback decode) async {
    return decode(
      await ImmutableBuffer.fromUint8List(TileProvider.transparentImage),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is _CachedOsmTileImageProvider &&
          fallbackUrl == null &&
          other.fallbackUrl == null &&
          url == other.url);

  @override
  int get hashCode => Object.hash(url, fallbackUrl);
}
