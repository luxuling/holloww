import 'package:flutter/foundation.dart';

class Loader<T extends Object> extends ChangeNotifier {
  Loader(this._read) {
    load();
  }

  final Future<T> Function() _read;

  T? value;
  Object? error;
  bool _disposed = false;

  Future<void> load() async {
    error = null;
    _notify();

    try {
      value = await _read();
    } on Object catch (caught, stack) {
      debugPrint('$caught\n$stack');
      error = caught;
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

typedef LoadedPage<T> = ({List<T> items, bool hasNextPage});

// Belongs to one query. For another query, dispose it and make a new one, so late answers are dropped.
class PagedLoader<T> extends ChangeNotifier {
  PagedLoader({required this._read, required this._keyOf}) {
    loadNext();
  }

  final Future<LoadedPage<T>> Function(int page) _read;
  final Object Function(T item) _keyOf;
  final _keys = <Object>{};
  final items = <T>[];

  Object? error;
  bool hasNextPage = true;
  bool isLoading = false;
  bool _disposed = false;
  int _nextPage = 1;

  bool get isEmpty => items.isEmpty && !hasNextPage;

  Future<void> loadNext() async {
    if (isLoading || !hasNextPage) return;

    isLoading = true;
    error = null;
    _notify();

    try {
      final page = await _read(_nextPage);
      // Lists shift while someone scrolls, so a later page can repeat earlier items.
      items.addAll(page.items.where((item) => _keys.add(_keyOf(item))));
      hasNextPage = page.hasNextPage;
      _nextPage++;
    } on Object catch (caught, stack) {
      debugPrint('$caught\n$stack');
      error = caught;
    }
    isLoading = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
