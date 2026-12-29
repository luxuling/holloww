import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/database/app_database.dart';
import 'package:holloww/services/api_client.dart';
import 'package:holloww/services/auth_service.dart';
import 'package:holloww/services/library_service.dart';
import 'package:holloww/services/sync_service.dart';

import '../helpers/fake_server.dart';

const manga = (sourceId: 'komiku', mangaKey: 'one-piece', title: 'One Piece', coverUrl: null);

ChapterInfo chapter(int number) => (key: '$number', name: 'Chapter $number', number: number.toDouble());

class Device {
  Device(FakeServer server, DateTime Function() clock)
    : api = ApiClient(server.client, Uri.parse('http://api.test')),
      db = AppDatabase(NativeDatabase.memory()) {
    library = LibraryService(db, clock: clock);
    service = SyncService(api, db);
  }

  final ApiClient api;
  final AppDatabase db;
  late final LibraryService library;
  late final SyncService service;

  Future<void> sync() => service.sync();

  Future<int?> page(int number) async => (await library.getProgress(manga, '$number'))?.lastPage;

  Future<List<String>> titles() async => [
    for (final item in await library.watchLibrary().first) item.entry.title,
  ];
}

void main() {
  late FakeServer server;
  late Device phone;
  late Device desktop;
  late DateTime now;

  Future<Device> connect([DateTime Function()? clock]) async {
    final device = Device(server, clock ?? () => now);
    addTearDown(device.db.close);
    device.api.token = (await AuthService(device.api).signIn('ana@example.com', 'password')).token;

    return device;
  }

  void later([Duration time = const Duration(minutes: 1)]) => now = now.add(time);

  setUp(() async {
    now = DateTime.now().subtract(const Duration(days: 1));
    server = FakeServer()..addUser('ana@example.com', 'password');
    phone = await connect();
    desktop = await connect();
  });

  test('a page read on one device is the page on the other, both ways', () async {
    await phone.library.saveProgress(manga, chapter(1), page: 6, read: false);
    await phone.sync();
    await desktop.sync();
    expect(await desktop.page(1), 6);
    expect((await desktop.library.watchHistory().first).single.manga.title, 'One Piece');

    later();
    await desktop.library.saveProgress(manga, chapter(1), page: 9, read: true);
    await desktop.sync();
    await phone.sync();
    expect(await phone.page(1), 9);
    expect((await phone.library.getProgress(manga, '1'))!.read, isTrue);
  });

  test('chapters read offline on both devices end up on both', () async {
    await phone.library.saveProgress(manga, chapter(1), page: 3, read: false);
    await desktop.library.saveProgress(manga, chapter(2), page: 4, read: false);
    await phone.sync();
    await desktop.sync();
    await phone.sync();

    for (final device in [phone, desktop]) {
      expect([await device.page(1), await device.page(2)], [3, 4]);
      expect(await device.library.countUnsynced(), 0);
    }
  });

  test('the newer edit wins, whichever device syncs first', () async {
    await phone.library.saveProgress(manga, chapter(1), page: 3, read: false);
    later();
    await desktop.library.saveProgress(manga, chapter(1), page: 8, read: false);
    await desktop.sync();
    await phone.sync();

    expect([await phone.page(1), await desktop.page(1)], [8, 8]);
  });

  test('a page turned while syncing is kept and sent next time', () async {
    await phone.library.saveProgress(manga, chapter(1), page: 1, read: false);
    server.duringSync = () async {
      server.duringSync = null;
      later();
      await phone.library.saveProgress(manga, chapter(1), page: 2, read: false);
    };
    await phone.sync();
    expect(await phone.page(1), 2);
    expect(await phone.library.countUnsynced(), 1);

    await phone.sync();
    await desktop.sync();
    expect(await desktop.page(1), 2);
  });

  test('an answer that never arrives loses nothing', () async {
    await phone.library.addToLibrary(manga);
    await phone.library.saveProgress(manga, chapter(1), page: 5, read: false);
    server.duringSync = () async => phone.service.stop();
    await phone.sync();
    expect(await phone.library.countUnsynced(), 2);

    server.duringSync = null;
    await SyncService(phone.api, phone.db).sync();
    await desktop.sync();
    expect(await phone.library.countUnsynced(), 0);
    expect(await desktop.page(1), 5);
    expect(await desktop.titles(), ['One Piece']);
  });

  test('reading a manga here does not remove it from the library elsewhere', () async {
    await phone.library.addToLibrary(manga);
    await phone.library.setFavorite(manga, favorite: true);
    await phone.library.setCategories(manga, ['Weekly']);
    await phone.sync();
    later();
    await desktop.library.saveProgress(manga, chapter(1), page: 2, read: false);
    await desktop.library.updateInfo((
      sourceId: 'komiku',
      mangaKey: 'one-piece',
      title: 'New',
      coverUrl: null,
    ));
    await desktop.sync();
    await phone.sync();

    for (final device in [phone, desktop]) {
      final entry = (await device.library.watchLibrary().first).single.entry;
      expect(entry.favorite, isTrue);
      expect(entry.categories, ['Weekly']);
    }
    expect(await phone.page(1), 2);
  });

  test('leaving the library reaches the other device, and its history stays', () async {
    await phone.library.addToLibrary(manga);
    await phone.library.saveProgress(manga, chapter(1), page: 2, read: false);
    await phone.sync();
    await desktop.sync();
    later();
    await desktop.library.removeFromLibrary(manga);
    await desktop.sync();
    await phone.sync();

    expect(await phone.titles(), isEmpty);
    expect(await phone.library.watchHistory().first, hasLength(1));
  });

  test('a device with a fast clock does not get stuck on its own version', () async {
    final fast = await connect(() => DateTime.now().add(const Duration(days: 30)));
    await fast.library.saveProgress(manga, chapter(1), page: 1, read: false);
    await fast.sync();
    await desktop.sync();
    await desktop.library.saveProgress(manga, chapter(1), page: 7, read: false);
    await desktop.sync();
    await fast.sync();

    expect(await fast.page(1), 7);
  });

  test('a large library is sent and received in parts', () async {
    server.syncPageSize = 300;
    await phone.library.markChapters(manga, [for (var i = 0; i < 1300; i++) chapter(i)], read: true);
    await phone.sync();
    expect(await phone.library.countUnsynced(), 0);
    await desktop.sync();

    expect(await desktop.library.getAllProgress(manga), hasLength(1300));
  });

  test('another account starts with its own cursor and data', () async {
    server.addUser('budi@example.com', 'password');
    await phone.library.addToLibrary(manga);
    await phone.sync();
    final other = Device(server, () => now);
    addTearDown(other.db.close);
    other.api.token = (await AuthService(other.api).signIn('budi@example.com', 'password')).token;
    await other.sync();

    expect(await other.titles(), isEmpty);
  });

  test('marks nothing as synced when the server refuses', () async {
    await phone.library.addToLibrary(manga);
    server.syncStatus = 500;
    await expectLater(phone.sync(), throwsA(isA<ApiException>()));

    expect(await phone.library.countUnsynced(), 1);
  });
}
