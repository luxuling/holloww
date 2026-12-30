import 'dart:io';

import 'package:drift/drift.dart' show Value;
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
    expect((await LibraryService(second).watchLibrary().first).single.entry.title, 'One Piece');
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

  group('organizing', () {
    const second = (sourceId: 'komiku', mangaKey: 'second', title: 'Second', coverUrl: null);

    Future<Map<String, List<String>>> categories() async => {
      for (final item in await library.watchLibrary().first) item.entry.title: item.entry.categories,
    };

    test('favorites and categories mark the manga for sync and survive leaving the library', () async {
      await library.addToLibrary(manga);
      await markSynced();
      await library.setFavorite(manga, favorite: true);
      expect((await savedManga()).dirty, isTrue);

      await markSynced();
      await library.setCategories(manga, ['Action']);
      expect((await savedManga()).dirty, isTrue);

      await library.removeFromLibrary(manga);
      await library.addToLibrary(manga);
      expect((await savedManga()).favorite, isTrue);
      expect((await savedManga()).categories, ['Action']);
    });

    test('renaming into an existing category merges both', () async {
      await library.addToLibrary(manga);
      await library.addToLibrary(second);
      await library.setCategories(manga, ['Action', 'Weekly']);
      await library.setCategories(second, ['Weekly']);
      await library.renameCategory('Weekly', 'Action');

      expect(await categories(), {
        'One Piece': ['Action'],
        'Second': ['Action'],
      });
    });

    test('deleting a category keeps its manga and touches no others', () async {
      await library.addToLibrary(manga);
      await library.addToLibrary(second);
      await library.setCategories(manga, ['Action', 'Weekly']);
      await markSynced();
      await library.deleteCategory('Weekly');

      expect(await categories(), {
        'One Piece': ['Action'],
        'Second': <String>[],
      });
      expect(await library.countUnsynced(), 1);
    });
  });

  group('history', () {
    const next = (key: '901', name: 'Chapter 901', number: 901.0);

    test('has one entry per manga, at the chapter opened last', () async {
      await library.saveProgress(manga, next, page: 2, read: false);
      now = now.add(const Duration(minutes: 1));
      await library.saveProgress(manga, chapter, page: 5, read: false);
      final history = await library.watchHistory().first;

      expect(history.single.progress.chapterKey, chapter.key);
      expect(history.single.progress.lastPage, 5);
      expect(history.single.progress.lastReadAt, now.millisecondsSinceEpoch);
    });

    test('an entry can be removed without marking anything unread', () async {
      await library.saveProgress(manga, chapter, page: 17, read: true);
      await library.saveProgress(manga, next, page: 2, read: false);
      await markSynced();
      await library.removeFromHistory(manga);

      expect(await library.watchHistory().first, isEmpty);
      final saved = await library.watchProgress(manga).first;
      expect(saved[chapter.key]!.read, isTrue);
      expect(saved[next.key]!.lastPage, 2);
      expect(await library.countUnsynced(), 2);
    });

    test('the library knows when each manga was last read', () async {
      await library.addToLibrary(manga);
      expect((await library.watchLibrary().first).single.lastReadAt, isNull);
      await library.saveProgress(manga, chapter, page: 0, read: false);
      expect((await library.watchLibrary().first).single.lastReadAt, now.millisecondsSinceEpoch);
    });

    test('the library knows the chapter read last, not the highest one', () async {
      await library.addToLibrary(manga);
      expect((await library.watchLibrary().first).single.lastChapter, isNull);
      await library.markChapters(manga, [(key: '5', name: 'Chapter 5', number: 5)], read: true);
      expect((await library.watchLibrary().first).single.lastChapter, isNull);

      await library.saveProgress(manga, chapter, page: 0, read: true);
      now = now.add(const Duration(minutes: 1));
      await library.saveProgress(manga, (key: '2', name: 'Chapter 2', number: 2), page: 0, read: false);
      expect((await library.watchLibrary().first).single.lastChapter, 2);
    });

    test('a favorite joins the library', () async {
      await library.saveProgress(manga, chapter, page: 0, read: false);
      await library.addFavorite(manga);

      final item = (await library.watchLibrary().first).single;
      expect(item.entry.favorite, isTrue);
      expect(item.entry.dirty, isTrue);
    });
  });
}
