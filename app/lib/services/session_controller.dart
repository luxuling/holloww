import 'dart:async';

import 'package:flutter/foundation.dart';

import '../database/app_database.dart';
import 'api_client.dart';
import 'auth_service.dart';
import 'content_service.dart';
import 'library_service.dart';
import 'session_storage.dart';
import 'sync_controller.dart';
import 'sync_service.dart';

sealed class SessionState {
  const SessionState();
}

class SessionLoading extends SessionState {
  const SessionLoading();
}

class SessionUnavailable extends SessionState {
  const SessionUnavailable(this.error);

  final Object error;
}

class SignedOut extends SessionState {
  const SignedOut({this.expiredEmail});

  final String? expiredEmail;
}

class SignedIn extends SessionState {
  const SignedIn({required this.userId, required this.email, required this.library, required this.sync});

  final String userId;
  final String email;
  final LibraryService library;
  final SyncController sync;
}

abstract interface class UserDatabases {
  AppDatabase open(String userId);
  Future<void> delete(String userId);
}

class SessionController extends ValueNotifier<SessionState> {
  SessionController({required this._api, required this._databases, required this._storage})
    : auth = AuthService(_api),
      content = ContentService(_api),
      super(const SessionLoading()) {
    _api.onSessionExpired = () => unawaited(_expire());
  }

  final ApiClient _api;
  final UserDatabases _databases;
  final SessionStorage _storage;
  final AuthService auth;
  final ContentService content;

  AppDatabase? _database;

  Future<void> restore() async {
    value = const SessionLoading();

    try {
      final session = await _storage.read();
      session == null ? value = const SignedOut() : _open(session);
    } on SecureStorageException catch (error) {
      value = SessionUnavailable(error);
    }
  }

  Future<void> signIn(String email, String password) async {
    final session = await auth.signIn(email, password);
    await _storage.write(session);
    _open(session);
  }

  Future<void> finishWithCode(String email, String code, String password) async {
    await auth.setPassword(email, code, password);
    await signIn(email, password);
  }

  // Signing out must work offline, so a failed request does not stop it. The local data stays for the next sign-in.
  Future<void> signOut() async {
    await _storage.clear();
    final revoked = _revokeToken();
    _api.token = null;
    await _close(const SignedOut());
    await revoked;
  }

  Future<void> _revokeToken() async {
    try {
      await auth.signOut();
    } on ApiException catch (error) {
      debugPrint('could not revoke the session: $error');
    }
  }

  Future<void> deleteAccount(String password) async {
    if (value case SignedIn(:final userId)) {
      await auth.deleteAccount(password);
      await _storage.clear();
      _api.token = null;
      await _close(const SignedOut());
      await _databases.delete(userId);
    }
  }

  void _open(Session session) {
    final database = _databases.open(session.userId);
    _database = database;
    _api.token = session.token;
    final library = LibraryService(database);
    value = SignedIn(
      userId: session.userId,
      email: session.email,
      library: library,
      sync: SyncController(SyncService(_api, database), library),
    );
  }

  Future<void> _expire() async {
    if (value case SignedIn(:final email)) {
      _api.token = null;
      await _close(SignedOut(expiredEmail: email));
      await _storage.clear();
    }
  }

  Future<void> _close(SessionState next) async {
    final database = _database;
    _database = null;
    if (value case SignedIn(:final sync)) sync.close();
    value = next;
    await database?.close();
  }
}
