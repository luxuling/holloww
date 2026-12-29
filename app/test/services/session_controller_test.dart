import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/database/user_database_files.dart';
import 'package:holloww/services/api_client.dart';
import 'package:holloww/services/session_controller.dart';
import 'package:holloww/services/session_storage.dart';

import '../helpers/fake_server.dart';

const manga = (sourceId: 'komiku', mangaKey: 'one-piece', title: 'One Piece', coverUrl: null);
const password = 'a long password';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeServer server;
  late MemoryDatabases databases;
  late MemorySecretStore secrets;
  late SessionController session;

  setUp(() async {
    server = FakeServer()
      ..addUser('ana@example.com', password)
      ..addUser('budi@example.com', password);
    databases = MemoryDatabases();
    secrets = MemorySecretStore();
    session = createSession(server, databases, secrets);
    await session.restore();
  });

  Future<List<String>> libraryTitles() async {
    final account = session.value as SignedIn;

    return [for (final item in await account.library.watchLibrary().first) item.entry.title];
  }

  test('the session survives a restart without contacting the server', () async {
    await session.signIn('ana@example.com', password);
    server.offline = true;

    final restarted = createSession(server, databases, secrets);
    await restarted.restore();

    expect(restarted.value, isA<SignedIn>().having((state) => state.email, 'email', 'ana@example.com'));
  });

  test('uses the signed token from the response header', () async {
    await session.signIn('ana@example.com', password);
    final saved = jsonDecode(secrets.secret!) as Map<String, Object?>;

    expect(saved['token'], server.lastToken);
  });

  test('each user sees only their own library, and finds it again later', () async {
    await session.signIn('ana@example.com', password);
    await (session.value as SignedIn).library.addToLibrary(manga);
    await session.signOut();

    await session.signIn('budi@example.com', password);
    expect(await libraryTitles(), isEmpty);
    await session.signOut();

    await session.signIn('ana@example.com', password);
    expect(await libraryTitles(), ['One Piece']);
  });

  test('an expired session asks for sign-in and keeps unsynced data', () async {
    await session.signIn('ana@example.com', password);
    await (session.value as SignedIn).library.addToLibrary(manga);
    server.expireSessions();

    await expectLater(session.auth.signOut(), throwsA(isA<ApiException>()));
    await pumpEventQueue();
    expect(session.value, isA<SignedOut>().having((state) => state.expiredEmail, 'email', 'ana@example.com'));
    expect(secrets.secret, isNull);

    await session.signIn('ana@example.com', password);
    expect(await libraryTitles(), ['One Piece']);
    expect(await (session.value as SignedIn).library.countUnsynced(), 1);
  });

  test('a wrong password does not end another session', () async {
    await expectLater(session.signIn('ana@example.com', 'wrong'), throwsA(isA<ApiException>()));

    expect(session.value, isA<SignedOut>().having((state) => state.expiredEmail, 'email', isNull));
  });

  test('signing out works offline and forgets the token', () async {
    await session.signIn('ana@example.com', password);
    server.offline = true;
    await session.signOut();

    expect(session.value, isA<SignedOut>());
    expect(secrets.secret, isNull);
  });

  test('deleting the account removes it here and on the server', () async {
    await session.signIn('ana@example.com', password);
    await expectLater(session.deleteAccount('wrong'), throwsA(isA<ApiException>()));
    expect(session.value, isA<SignedIn>());

    await session.deleteAccount(password);
    expect(session.value, isA<SignedOut>());
    expect(server.hasUser('ana@example.com'), isFalse);
    expect(databases.has('id-ana'), isFalse);
    expect(secrets.secret, isNull);
  });

  test('a missing keyring is reported instead of looking signed out', () async {
    final broken = createSession(server, databases, MissingKeyring());
    await broken.restore();
    expect(broken.value, isA<SessionUnavailable>());

    await expectLater(broken.signIn('ana@example.com', password), throwsA(isA<SecureStorageException>()));
    expect(broken.value, isNot(isA<SignedIn>()));
  });

  test('database files are separate per user and deleted completely', () async {
    final directory = await Directory.systemTemp.createTemp('holloww-test');
    addTearDown(() => directory.delete(recursive: true));
    final files = UserDatabaseFiles(() async => directory);

    for (final userId in ['a', 'b']) {
      final database = files.open(userId);
      await database.select(database.library).get();
      await database.close();
    }
    await files.delete('a');

    expect([for (final file in directory.listSync()) file.uri.pathSegments.last], ['user-b.sqlite']);
  });
}
