import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'auth_service.dart';

class SecureStorageException implements Exception {
  const SecureStorageException(this.cause);

  final Object cause;

  @override
  String toString() => 'SecureStorageException: $cause';
}

abstract interface class SecretStore {
  Future<String?> read();
  Future<void> write(String secret);
  Future<void> clear();
}

class AndroidSecretStore implements SecretStore {
  const AndroidSecretStore();

  static const _key = 'session';
  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String secret) => _storage.write(key: _key, value: secret);

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

// NOTE: flutter_secure_storage 11 ends the whole app on Linux when the keyring is missing or locked.
class LinuxSecretStore implements SecretStore {
  const LinuxSecretStore();

  static const _channel = MethodChannel('holloww/secret_store');

  @override
  Future<String?> read() => _channel.invokeMethod<String>('read');

  @override
  Future<void> write(String secret) => _channel.invokeMethod<void>('write', secret);

  @override
  Future<void> clear() => _channel.invokeMethod<void>('clear');
}

class SessionStorage {
  SessionStorage([SecretStore? store])
    : _store = store ?? (Platform.isLinux ? const LinuxSecretStore() : const AndroidSecretStore());

  final SecretStore _store;

  Future<Session?> read() async {
    final saved = await _guard(_store.read);
    if (saved == null) return null;

    return switch (jsonDecode(saved)) {
      {'token': final String token, 'userId': final String userId, 'email': final String email} => (
        token: token,
        userId: userId,
        email: email,
      ),
      _ => null,
    };
  }

  Future<void> write(Session session) => _guard(
    () =>
        _store.write(jsonEncode({'token': session.token, 'userId': session.userId, 'email': session.email})),
  );

  Future<void> clear() => _guard(_store.clear);

  static Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on PlatformException catch (error) {
      throw SecureStorageException(error);
    }
  }
}
