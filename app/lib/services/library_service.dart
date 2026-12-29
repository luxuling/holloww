import 'dart:math';

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../models/reader_mode.dart';

typedef MangaInfo = ({String sourceId, String mangaKey, String title, String? coverUrl});
typedef ChapterInfo = ({String key, String name, double number});
typedef HistoryItem = ({LibraryEntry manga, ChapterProgress progress});

class LibraryService {
  LibraryService(this._db, {this._clock = DateTime.now});

  final AppDatabase _db;
  final DateTime Function() _clock;

  int get _now => _clock().millisecondsSinceEpoch;

  // An edit must stay newer than the version it replaces, even when this device's clock is slow.
  int _editTime(int? previous) => previous == null ? _now : max(_now, previous + 1);

  Stream<List<LibraryEntry>> watchLibrary() =>
      (_db.select(_db.library)
            ..where((row) => row.deleted.equals(false))
            ..orderBy([(row) => OrderingTerm.asc(row.title.lower())]))
          .watch();

  Stream<List<HistoryItem>> watchHistory({int limit = 200}) {
    final query =
        _db.select(_db.progress).join([
            innerJoin(
              _db.library,
              _db.library.sourceId.equalsExp(_db.progress.sourceId) &
                  _db.library.mangaKey.equalsExp(_db.progress.mangaKey),
            ),
          ])
          ..where(_db.progress.lastReadAt.isNotNull() & _db.progress.deleted.equals(false))
          ..orderBy([OrderingTerm.desc(_db.progress.lastReadAt)])
          ..limit(limit);

    return query.watch().map(
      (rows) => [
        for (final row in rows) (manga: row.readTable(_db.library), progress: row.readTable(_db.progress)),
      ],
    );
  }

  Future<int> countUnsynced() async {
    final library = _db.library.count(where: (row) => row.dirty.equals(true)).getSingle();
    final progress = _db.progress.count(where: (row) => row.dirty.equals(true)).getSingle();

    return await library + await progress;
  }

  Future<void> addToLibrary(MangaInfo manga) => _saveManga(manga, deleted: false);

  Future<void> removeFromLibrary(MangaInfo manga) => _saveManga(manga, deleted: true);

  Stream<bool> watchIsInLibrary(MangaInfo manga) =>
      _selectManga(manga).watchSingleOrNull().map((entry) => entry != null && !entry.deleted);

  Stream<Map<String, ChapterProgress>> watchProgress(MangaInfo manga) =>
      _selectProgress(manga).watch().map((rows) => {for (final row in rows) row.chapterKey: row});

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

  // Sites change titles and move covers. Only a manga that is already saved here is updated.
  Future<void> updateInfo(MangaInfo manga) => _db.transaction(() async {
    final saved = await _findManga(manga);
    if (saved == null || (saved.title == manga.title && saved.coverUrl == manga.coverUrl)) return;

    await _saveManga(manga, deleted: saved.deleted);
  });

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
    if (await _findManga(manga) == null) await _saveManga(manga, deleted: true);

    final saved = {for (final row in await _selectProgress(manga).get()) row.chapterKey: row};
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
