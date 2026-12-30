import 'package:flutter_cache_manager/flutter_cache_manager.dart';

// The default cache keeps 200 files, so a larger library would lose its covers offline.
final coverCache = CacheManager(
  Config('covers', stalePeriod: const Duration(days: 60), maxNrOfCacheObjects: 2000),
);
