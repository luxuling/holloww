import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'api_client.dart';
import 'library_service.dart';
import 'sync_service.dart';

class SyncController extends ChangeNotifier {
  SyncController(this._service, this._library);

  static const _changeDelay = Duration(seconds: 5);
  static const _staleAfter = Duration(minutes: 1);
  static const _firstRetry = Duration(seconds: 10);
  static const _lastRetry = Duration(minutes: 5);

  final SyncService _service;
  final LibraryService _library;

  DateTime? lastSyncedAt;
  Object? error;

  AppLifecycleListener? _lifecycle;
  StreamSubscription<bool>? _changes;
  Timer? _timer;
  Duration _retryDelay = _firstRetry;
  DateTime? _lastAttempt;
  Future<void>? _running;
  bool _syncAgain = false;
  bool _closed = false;

  bool get isSyncing => _running != null;

  void start() {
    _lifecycle = AppLifecycleListener(onResume: syncNow, onHide: _syncBeforePause);
    _changes = _library.watchHasUnsynced().listen((hasUnsynced) {
      if (hasUnsynced) _schedule(_changeDelay);
    });
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    unawaited(syncNow());
  }

  void stop() {
    _lifecycle?.dispose();
    _lifecycle = null;
    unawaited(_changes?.cancel());
    _changes = null;
    _timer?.cancel();
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
  }

  void close() {
    _closed = true;
    _service.stop();
    _timer?.cancel();
  }

  // Someone returning to an open window should see what they read elsewhere. This avoids polling an idle app.
  void _onPointer(PointerEvent event) {
    final last = _lastAttempt;
    if (last == null || DateTime.now().difference(last) > _staleAfter) unawaited(syncNow());
  }

  Future<void> _syncBeforePause() async {
    if (await _library.countUnsynced() > 0) await syncNow();
  }

  void _schedule(Duration delay) {
    if (_closed || _lifecycle == null || (_timer?.isActive ?? false)) return;

    _timer = Timer(delay, syncNow);
  }

  // One at a time. A request that arrives meanwhile runs once more afterwards, so its changes are included.
  Future<void> syncNow() {
    if (_closed) return Future.value();
    if (_running case final running?) {
      _syncAgain = true;
      return running;
    }

    return _running = _run();
  }

  Future<void> _run() async {
    // Lets syncNow store this run first, so listeners already see it as running.
    await Future<void>.value();
    _timer?.cancel();
    notifyListeners();

    do {
      _syncAgain = false;
      _lastAttempt = DateTime.now();
      await _attempt();
    } while (_syncAgain && error == null && !_closed);

    _running = null;
    if (_closed) return;

    notifyListeners();
    if (error == null && await _library.countUnsynced() > 0) _schedule(_changeDelay);
  }

  Future<void> _attempt() async {
    try {
      await _service.sync();
      error = null;
      lastSyncedAt = DateTime.now();
      _retryDelay = _firstRetry;
    } on Object catch (caught, stack) {
      if (_closed) return;

      debugPrint('sync failed: $caught\n$stack');
      error = caught;
      if (_canRetry(caught)) _scheduleRetry();
    }
  }

  // The server refusing our data would repeat forever. Losing the connection will not.
  static bool _canRetry(Object error) =>
      error is ApiException && (error.status == null || error.status == 429 || error.status! >= 500);

  void _scheduleRetry() {
    _schedule(_retryDelay);
    final next = _retryDelay * 2;
    _retryDelay = next > _lastRetry ? _lastRetry : next;
  }
}
