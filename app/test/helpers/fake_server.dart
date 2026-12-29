import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:holloww/database/app_database.dart';
import 'package:holloww/services/api_client.dart';
import 'package:holloww/services/session_controller.dart';
import 'package:holloww/services/session_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqlite3/sqlite3.dart';

class _User {
  _User(this.id, this.password);

  final String id;
  String password;
  bool verified = false;
  int seq = 0;
  final rows = <String, ({int seq, String table, Map<String, Object?> row})>{};
}

class FakeServer {
  static const code = '123456';

  final _users = <String, _User>{};
  final _tokens = <String, String>{};
  final requests = <String>[];
  Completer<void>? _gate;
  bool offline = false;
  bool signupOpen = true;

  final content = <String, http.Response Function(Map<String, String> query)>{};
  final contentRequests = <Uri>[];

  late final client = MockClient(_handle);

  void addUser(String email, String password) =>
      _users[email] = _User('id-${email.split('@').first}', password)..verified = true;

  bool hasUser(String email) => _users.containsKey(email);

  Completer<void> pause() => _gate = Completer<void>();

  void expireSessions() => _tokens.clear();

  Future<http.Response> _handle(http.Request request) async {
    if (offline) throw http.ClientException('offline');

    requests.add(request.url.path);
    await _gate?.future;
    if (request.url.path == '/sync') await duringSync?.call();
    if (request.url.path.startsWith('/sources')) return _content(request);

    final body = request.body.isEmpty
        ? const <String, Object?>{}
        : jsonDecode(request.body) as Map<String, Object?>;
    final email = body['email'] as String? ?? _tokens[request.headers['Authorization']?.split(' ').last];
    final user = _users[email];

    return switch (request.url.path) {
      '/auth/sign-up/email' when !signupOpen => _fail(400, 'EMAIL_PASSWORD_SIGN_UP_DISABLED'),
      '/auth/sign-up/email' => _signUp(email!, body['password']! as String),
      '/auth/email-otp/request-password-reset' => _ok(),
      '/auth/email-otp/reset-password' when user == null || body['otp'] != code => _fail(400, 'INVALID_OTP'),
      '/auth/email-otp/reset-password' => _setPassword(user!, body['password']! as String),
      '/auth/sign-in/email' when user == null || user.password != body['password'] => _fail(
        401,
        'INVALID_EMAIL_OR_PASSWORD',
      ),
      '/auth/sign-in/email' when !user!.verified => _fail(403, 'EMAIL_NOT_VERIFIED'),
      '/auth/sign-in/email' => _signIn(email!, user!),
      _ when user == null => _fail(401, 'UNAUTHORIZED'),
      '/sync' => _sync(user, body),
      '/auth/delete-user' when user.password != body['password'] => _fail(400, 'INVALID_PASSWORD'),
      '/auth/delete-user' => _delete(email!),
      _ => _ok(),
    };
  }

  http.Response _content(http.Request request) {
    contentRequests.add(request.url);
    final token = request.headers['Authorization']?.split(' ').last;
    if (!_tokens.containsKey(token)) return _fail(401, 'UNAUTHORIZED');

    final respond = content[Uri.decodeFull(request.url.path)];
    return respond == null
        ? http.Response('{"error":"not-found"}', 404)
        : respond(request.url.queryParameters);
  }

  http.Response _signUp(String email, String password) {
    _users.putIfAbsent(email, () => _User('id-${email.split('@').first}', password));
    return _ok();
  }

  http.Response _setPassword(_User user, String password) {
    user
      ..password = password
      ..verified = true;
    return _ok();
  }

  http.Response _signIn(String email, _User user) {
    final token = 'token-${_tokens.length}-${user.id}';
    _tokens[token] = email;

    return http.Response(
      jsonEncode({
        'token': 'unsigned',
        'user': {'id': user.id, 'email': email},
      }),
      200,
      headers: {'set-auth-token': token},
    );
  }

  // Called before a sync answers, to change something while the request is on its way.
  Future<void> Function()? duringSync;
  int syncStatus = 200;
  int syncPageSize = 500;

  // Same rules as server/src/services/sync.ts.
  http.Response _sync(_User user, Map<String, Object?> body) {
    if (syncStatus != 200) return _fail(syncStatus, 'SYNC');

    final now = DateTime.now().millisecondsSinceEpoch;
    final changes = body['changes']! as Map<String, Object?>;
    for (final table in ['library', 'progress']) {
      for (final sent in (changes[table]! as List<Object?>).cast<Map<String, Object?>>()) {
        final key = jsonEncode([table, sent['sourceId'], sent['mangaKey'], sent['chapterKey']]);
        final row = {...sent, 'updatedAt': min(sent['updatedAt']! as int, now)};
        final stored = user.rows[key]?.row['updatedAt'] as int?;
        user.seq++;
        if (stored == null || (row['updatedAt']! as int) > stored) {
          user.rows[key] = (seq: user.seq, table: table, row: row);
        }
      }
    }

    final cursor = body['cursor']! as int;
    final unseen = user.rows.values.where((item) => item.seq > cursor).toList()
      ..sort((a, b) => a.seq.compareTo(b.seq));
    final page = unseen.take(syncPageSize).toList();

    return http.Response.bytes(
      utf8.encode(
        jsonEncode({
          'cursor': page.lastOrNull?.seq ?? cursor,
          'hasMore': unseen.length > page.length,
          'changes': {
            for (final table in ['library', 'progress'])
              table: [
                for (final item in page)
                  if (item.table == table) item.row,
              ],
          },
        }),
      ),
      200,
    );
  }

  http.Response _delete(String email) {
    _users.remove(email);
    return _ok();
  }

  String? get lastToken => _tokens.keys.lastOrNull;

  static http.Response _ok() => http.Response('{"success":true}', 200);
  static http.Response _fail(int status, String code) => http.Response(jsonEncode({'code': code}), status);
}

// Like files on a device, the data stays when the app closes a database.
class MemoryDatabases implements UserDatabases {
  final _files = <String, Database>{};

  @override
  AppDatabase open(String userId) => AppDatabase(
    DatabaseConnection(
      NativeDatabase.opened(_files.putIfAbsent(userId, sqlite3.openInMemory), closeUnderlyingOnClose: false),
      closeStreamsSynchronously: true,
    ),
  );

  @override
  Future<void> delete(String userId) async => _files.remove(userId)?.close();

  bool has(String userId) => _files.containsKey(userId);
}

class MemorySecretStore implements SecretStore {
  String? secret;

  @override
  Future<String?> read() async => secret;

  @override
  Future<void> write(String secret) async => this.secret = secret;

  @override
  Future<void> clear() async => secret = null;
}

class MissingKeyring implements SecretStore {
  static Never _fail() => throw PlatformException(code: 'unavailable');

  @override
  Future<String?> read() async => _fail();

  @override
  Future<void> write(String secret) async => _fail();

  @override
  Future<void> clear() async => _fail();
}

SessionController createSession(FakeServer server, UserDatabases databases, SecretStore secrets) =>
    SessionController(
      api: ApiClient(server.client, Uri.parse('http://api.test')),
      databases: databases,
      storage: SessionStorage(secrets),
    );
