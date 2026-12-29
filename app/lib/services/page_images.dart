import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

abstract interface class PageImages {
  ImageProvider provide(String url);
  Future<void> preload(String url);
}

class CachedPageImages implements PageImages {
  CachedPageImages._();

  static final instance = CachedPageImages._();

  // Separate from covers, so reading does not push them out of the cache.
  static final _cache = CacheManager(
    Config('pages', stalePeriod: const Duration(days: 7), maxNrOfCacheObjects: 500),
  );

  @override
  ImageProvider provide(String url) => CachedNetworkImageProvider(url, cacheManager: _cache);

  // Only downloads. Decoding pages ahead would hold tens of megabytes for each long one.
  @override
  Future<void> preload(String url) async {
    try {
      await _cache.getSingleFile(url);
    } on Exception catch (error) {
      debugPrint('could not preload $url: $error');
    }
  }
}
