import 'dart:math';

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../models/library_filter.dart';
import '../models/reader_mode.dart';

typedef MangaInfo = ({String sourceId, String mangaKey, String title, String? coverUrl});
typedef ChapterInfo = ({String key, String name, double number});
typedef HistoryItem = ({MangaInfo manga, ChapterProgress progress});
typedef LibraryItem = ({LibraryEntry entry, int? lastReadAt, double? lastChapter});

class LibraryService {
  LibraryService(this._db, {this._clock = DateTime.now});

  final AppDatabase _db;
  final DateTime Function() _clock;

  int get _now => _clock().millisecondsSinceEpoch;

  // An edit must stay newer than the version it replaces, even when this device's clock is slow.
  int _editTime(int? previous) => previous == null ? _now : max(_now, previous + 1);

  // SQLite fills the chapter number from the row that holds the maximum.
  Stream<List<LibraryItem>> watchLibrary() => _db
      .customSelect(
        '''
        select l.*, p.last_read_at, p.chapter_number as last_chapter
        from library l
        left join (
          select source_id, manga_key, chapter_number, max(last_read_at) as last_read_at
          from progress where last_read_at is not null
          group by source_id, manga_key
        ) p on p.source_id = l.source_id and p.manga_key = l.manga_key
        where l.deleted = 0
        ''',
        readsFrom: {_db.library, _db.progress},
      )
      .watch()
      .map(
        (rows) => [
          for (final row in rows)
            (
              entry: _db.library.map(row.data),
              lastReadAt: row.readNullable<int>('last_read_at'),
              lastChapter: row.readNullable<double>('last_chapter'),
            ),
        ],
      );

  // One entry per manga. SQLite fills the other columns from the row that holds the maximum.
  Stream<List<HistoryItem>> watchHistory({int limit = 200}) => _db
      .customSelect(
        '''
        select p.*, max(p.last_read_at), l.title as manga_title, l.cover_url as manga_cover
        from progress p
        join library l on l.source_id = p.source_id and l.manga_key = p.manga_key
        where p.last_read_at is not null and p.deleted = 0
        group by p.source_id, p.manga_key
        order by p.last_read_at desc
        limit ?
        ''',
        variables: [Variable.withInt(limit)],
        readsFrom: {_db.library, _db.progress},
      )
      .watch()
      .map(
        (rows) => [
          for (final row in rows)
            (
              manga: (
                sourceId: row.read<String>('source_id'),
                mangaKey: row.read<String>('manga_key'),
                title: row.read<String>('manga_title'),
                coverUrl: row.readNullable<String>('manga_cover'),
              ),
              progress: _db.progress.map(row.data),
            ),
        ],
      );

  Stream<bool> watchHasUnsynced() => _db
      .customSelect(
        '''
        select exists (select 1 from library where dirty = 1)
          or exists (select 1 from progress where dirty = 1) as has_unsynced
        ''',
        readsFrom: {_db.library, _db.progress},
      )
      .watchSingle()
      .map((row) => row.read<bool>('has_unsynced'))
      .distinct();

  Future<int> countUnsynced() async {
    final library = _db.library.count(where: (row) => row.dirty.equals(true)).getSingle();
    final progress = _db.progress.count(where: (row) => row.dirty.equals(true)).getSingle();

    return await library + await progress;
  }

  Future<void> addToLibrary(MangaInfo manga) => _saveManga(manga, deleted: false);

  Future<void> removeFromLibrary(MangaInfo manga) => _saveManga(manga, deleted: true);

  Stream<LibraryEntry?> watchEntry(MangaInfo manga) =>
      _selectManga(manga).watchSingleOrNull().map((entry) => entry?.deleted ?? true ? null : entry);

  Future<void> setFavorite(MangaInfo manga, {required bool favorite}) => _db.transaction(() async {
    if (await _findManga(manga) case final entry?) {
      await _edit(entry, LibraryCompanion(favorite: Value(favorite)));
    }
  });

  Future<void> addFavorite(MangaInfo manga) => _db.transaction(() async {
    await addToLibrary(manga);
    await setFavorite(manga, favorite: true);
  });

  Future<void> setCategories(MangaInfo manga, List<String> categories) => _db.transaction(() async {
    if (await _findManga(manga) case final entry?) {
      await _edit(entry, LibraryCompanion(categories: Value(categories)));
    }
  });

  Future<void> renameCategory(String name, String newName) =>
      _changeCategory(name, (categories) => {for (final item in categories) item == name ? newName : item});

  Future<void> deleteCategory(String name) =>
      _changeCategory(name, (categories) => categories.where((item) => item != name));

  // A category exists only as long as a manga uses it, including manga that left the library.
  Future<void> _changeCategory(String name, Iterable<String> Function(List<String> categories) change) =>
      _db.transaction(() async {
        for (final entry in await _db.select(_db.library).get()) {
          if (!entry.categories.contains(name)) continue;

          await _edit(entry, LibraryCompanion(categories: Value(change(entry.categories).toList())));
        }
      });

  Future<void> _edit(LibraryEntry entry, LibraryCompanion changes) =>
      (_db.update(_db.library)
            ..where((row) => row.sourceId.equals(entry.sourceId) & row.mangaKey.equals(entry.mangaKey)))
          .write(changes.copyWith(updatedAt: Value(_editTime(entry.updatedAt)), dirty: const Value(true)));

  Future<void> removeFromHistory(MangaInfo manga) => _db.transaction(() async {
    for (final row in await _selectProgress(manga).get()) {
      if (row.lastReadAt == null) continue;

      await _db
          .update(_db.progress)
          .replace(
            row.copyWith(lastReadAt: const Value(null), updatedAt: _editTime(row.updatedAt), dirty: true),
          );
    }
  });

  Stream<Map<String, ChapterProgress>> watchProgress(MangaInfo manga) =>
      _selectProgress(manga).watch().map(_byChapter);

  Future<Map<String, ChapterProgress>> getAllProgress(MangaInfo manga) async =>
      _byChapter(await _selectProgress(manga).get());

  static Map<String, ChapterProgress> _byChapter(List<ChapterProgress> rows) => {
    for (final row in rows) row.chapterKey: row,
  };

  Stream<List<String>> watchCategories() =>
      (_db.select(_db.library)..where((row) => row.deleted.equals(false))).watch().map(sortCategories);

  Future<ChapterProgress?> getProgress(MangaInfo manga, String chapterKey) =>
      (_selectProgress(manga)..where((row) => row.chapterKey.equals(chapterKey))).getSingleOrNull();

  Future<ReaderMode?> getReaderMode(MangaInfo manga) async {
    final query = _db.select(_db.readerSettings)
      ..where((row) => row.sourceId.equals(manga.sourceId) & row.mangaKey.equals(manga.mangaKey));

    return (await query.getSingleOrNull())?.mode;
  }

  Future<void> setReaderMode(MangaInfo manga, ReaderMode mode) => _db
      .into(_db.readerSettings)
      .insertOnConflictUpdate(
        ReaderSettingsCompanion.insert(sourceId: manga.sourceId, mangaKey: manga.mangaKey, mode: mode),
      );

  // Sites change titles and move covers. Each device follows by itself, so this is not an edit to sync.
  Future<void> updateInfo(MangaInfo manga) =>
      (_db.update(_db.library)
            ..where((row) => row.sourceId.equals(manga.sourceId) & row.mangaKey.equals(manga.mangaKey)))
          .write(LibraryCompanion(title: Value(manga.title), coverUrl: Value(manga.coverUrl)));

  Future<void> saveProgress(MangaInfo manga, ChapterInfo chapter, {required int page, required bool read}) =>
      _writeProgress(manga, [
        chapter,
      ], (previous) => (lastPage: page, read: read || (previous?.read ?? false), lastReadAt: _now));

  Future<void> markChapters(MangaInfo manga, List<ChapterInfo> chapters, {required bool read}) =>
      _writeProgress(manga, chapters, (previous) {
        if ((previous?.read ?? false) == read) return null;

        return (lastPage: read ? previous?.lastPage ?? 0 : 0, read: read, lastReadAt: previous?.lastReadAt);
      });

  Future<void> _writeProgress(
    MangaInfo manga,
    List<ChapterInfo> chapters,
    ({int lastPage, bool read, int? lastReadAt})? Function(ChapterProgress? previous) change,
  ) => _db.transaction(() async {
    await _keepForHistory(manga);

    final saved = await getAllProgress(manga);
    final rows = <ProgressCompanion>[];

    for (final chapter in chapters) {
      final previous = saved[chapter.key];
      final next = change(previous);
      if (next == null) continue;

      rows.add(
        ProgressCompanion.insert(
          sourceId: manga.sourceId,
          mangaKey: manga.mangaKey,
          chapterKey: chapter.key,
          chapterName: chapter.name,
          chapterNumber: chapter.number,
          lastPage: Value(next.lastPage),
          read: Value(next.read),
          lastReadAt: Value(next.lastReadAt),
          updatedAt: _editTime(previous?.updatedAt),
          deleted: const Value(false),
          dirty: const Value(true),
        ),
      );
    }

    await _db.batch((batch) => batch.insertAllOnConflictUpdate(_db.progress, rows));
  });

  SimpleSelectStatement<$ProgressTable, ChapterProgress> _selectProgress(MangaInfo manga) =>
      _db.select(_db.progress)
        ..where((row) => row.sourceId.equals(manga.sourceId) & row.mangaKey.equals(manga.mangaKey));

  SimpleSelectStatement<$LibraryTable, LibraryEntry> _selectManga(MangaInfo manga) =>
      _db.select(_db.library)
        ..where((row) => row.sourceId.equals(manga.sourceId) & row.mangaKey.equals(manga.mangaKey));

  Future<LibraryEntry?> _findManga(MangaInfo manga) => _selectManga(manga).getSingleOrNull();

  // History needs the title and cover of a manga that is not in the library. Time 0 is older than every real edit:
  // another device may have this manga in its library, which reading a chapter here must not undo.
  Future<void> _keepForHistory(MangaInfo manga) => _db
      .into(_db.library)
      .insert(
        LibraryCompanion.insert(
          sourceId: manga.sourceId,
          mangaKey: manga.mangaKey,
          title: manga.title,
          coverUrl: Value(manga.coverUrl),
          addedAt: _now,
          updatedAt: 0,
          deleted: const Value(true),
        ),
        mode: InsertMode.insertOrIgnore,
      );

  Future<void> _saveManga(MangaInfo manga, {required bool deleted}) => _db.transaction(() async {
    final previous = await _findManga(manga);
    final keepsAddedAt = previous != null && (deleted || !previous.deleted);

    await _db
        .into(_db.library)
        .insertOnConflictUpdate(
          LibraryCompanion.insert(
            sourceId: manga.sourceId,
            mangaKey: manga.mangaKey,
            title: manga.title,
            coverUrl: Value(manga.coverUrl),
            addedAt: keepsAddedAt ? previous.addedAt : _now,
            updatedAt: _editTime(previous?.updatedAt),
            deleted: Value(deleted),
            dirty: const Value(true),
          ),
        );
  });
}

extension LibraryEntryInfo on LibraryEntry {
  MangaInfo get info => (sourceId: sourceId, mangaKey: mangaKey, title: title, coverUrl: coverUrl);
}
