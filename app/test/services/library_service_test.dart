import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/database/app_database.dart';
import 'package:holloww/services/library_service.dart';

const manga = (sourceId: 'komiku', mangaKey: 'one-piece', title: 'One Piece', coverUrl: null);
const chapter = (key: '900.5', name: 'Chapter 900.5', number: 900.5);

void main() {
  late AppDatabase db;
  late LibraryService library;
  var now = DateTime(2026);

  setUp(() {
    now = DateTime(2026);
    db = AppDatabase(NativeDatabase.memory());
    library = LibraryService(db, clock: () => now);
  });

  tearDown(() => db.close());

  Future<LibraryEntry> savedManga() => db.select(db.library).getSingle();
  Future<ChapterProgress> savedProgress() => db.select(db.progress).getSingle();

  Future<void> markSynced() async {
    await db.update(db.library).write(const LibraryCompanion(dirty: Value(false)));
    await db.update(db.progress).write(const ProgressCompanion(dirty: Value(false)));
  }

  test('every write marks its row for sync', () async {
    await library.addToLibrary(manga);
    expect((await savedManga()).dirty, isTrue);

    await markSynced();
    await library.removeFromLibrary(manga);
    expect((await savedManga()).dirty, isTrue);

    await library.saveProgress(manga, chapter, page: 1, read: false);
    await markSynced();
    await library.saveProgress(manga, chapter, page: 2, read: false);
    expect((await savedProgress()).dirty, isTrue);
  });

  test('saving progress does not mark an unchanged manga for sync', () async {
    await library.addToLibrary(manga);
    await markSynced();
    await library.saveProgress(manga, chapter, page: 1, read: false);

    expect((await savedManga()).dirty, isFalse);
  });

  test('an edit stays newer than the version it replaces on a slow clock', () async {
    await library.saveProgress(manga, chapter, page: 1, read: false);
    final before = await savedProgress();

    now = now.subtract(const Duration(hours: 1));
    await library.saveProgress(manga, chapter, page: 2, read: false);

    expect((await savedProgress()).updatedAt, greaterThan(before.updatedAt));
  });

  test('removing a manga hides it but keeps its history', () async {
    await library.addToLibrary(manga);
    await library.saveProgress(manga, chapter, page: 6, read: false);
    await library.removeFromLibrary(manga);

    expect(await library.watchLibrary().first, isEmpty);
    expect((await library.watchHistory().first).single.manga.title, 'One Piece');
  });

  test('reading a manga outside the library adds only history', () async {
    await library.saveProgress(manga, chapter, page: 0, read: false);

    expect(await library.watchLibrary().first, isEmpty);
    expect(await library.watchHistory().first, hasLength(1));
  });

  test('adding again keeps favorite and categories', () async {
    await library.addToLibrary(manga);
    await db
        .update(db.library)
        .write(const LibraryCompanion(favorite: Value(true), categories: Value(['Action', 'Weekly'])));
    await library.addToLibrary(manga);

    final saved = await savedManga();
    expect(saved.favorite, isTrue);
    expect(saved.categories, ['Action', 'Weekly']);
  });

  test('rereading a finished chapter keeps it read', () async {
    await library.saveProgress(manga, chapter, page: 17, read: true);
    await library.saveProgress(manga, chapter, page: 0, read: false);

    expect((await savedProgress()).read, isTrue);
  });

  test('data survives closing and reopening the database file', () async {
    final directory = await Directory.systemTemp.createTemp('holloww-test');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/db.sqlite');

    final first = AppDatabase(NativeDatabase(file));
    await LibraryService(first).addToLibrary(manga);
    await LibraryService(first).saveProgress(manga, chapter, page: 6, read: false);
    await first.close();

    final second = AppDatabase(NativeDatabase(file));
    addTearDown(second.close);
    expect((await LibraryService(second).watchLibrary().first).single.title, 'One Piece');
    expect((await LibraryService(second).watchHistory().first).single.progress.lastPage, 6);
  });

  test('marking chapters changes only what differs and stays out of history', () async {
    const other = (key: '901', name: 'Chapter 901', number: 901.0);
    await library.saveProgress(manga, chapter, page: 4, read: false);
    await library.markChapters(manga, [chapter, other], read: true);
    var saved = await library.watchProgress(manga).first;
    expect([for (final row in saved.values) row.read], [true, true]);
    expect(saved[chapter.key]!.lastPage, 4);
    expect(await library.watchHistory().first, hasLength(1));

    await markSynced();
    await library.markChapters(manga, [chapter, other], read: true);
    expect(await library.countUnsynced(), 0);

    await library.markChapters(manga, [chapter], read: false);
    saved = await library.watchProgress(manga).first;
    expect(saved[chapter.key]!.read, isFalse);
    expect(saved[chapter.key]!.lastPage, 0);
  });

  test('new titles and covers update saved manga only', () async {
    const renamed = (
      sourceId: 'komiku',
      mangaKey: 'one-piece',
      title: 'New',
      coverUrl: 'https://x.test/1.jpg',
    );
    await library.updateInfo(renamed);
    expect(await db.select(db.library).get(), isEmpty);

    await library.addToLibrary(manga);
    await library.updateInfo(renamed);
    expect((await savedManga()).title, 'New');
    expect((await savedManga()).deleted, isFalse);

    await markSynced();
    await library.updateInfo(renamed);
    expect((await savedManga()).dirty, isFalse);
  });
}
