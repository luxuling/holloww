import 'dart:convert';

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../models/content.dart';
import 'api_client.dart';

const maxSyncRows = 500;

typedef _Changes = ({List<LibraryEntry> library, List<ChapterProgress> progress});
typedef _Answer = ({int cursor, bool hasMore, _Changes changes});

class SyncService {
  SyncService(this._api, this._db);

  final ApiClient _api;
  final AppDatabase _db;

  bool _stopped = false;

  // The next account uses another token and database, so nothing of this one may continue.
  void stop() => _stopped = true;

  Future<void> sync() async {
    var hasMore = true;

    while (hasMore) {
      final cursor = await _readCursor();
      final sent = await _readUnsynced();
      if (_stopped) return;

      final answer = await _exchange(cursor, sent);
      if (_stopped) return;

      await _apply(sent, answer);
      hasMore = answer.hasMore || sent.library.length + sent.progress.length == maxSyncRows;
    }
  }

  Future<int> _readCursor() async => (await _db.select(_db.syncCursors).getSingleOrNull())?.value ?? 0;

  Future<_Changes> _readUnsynced() async {
    final library =
        await (_db.select(_db.library)
              ..where((row) => row.dirty.equals(true))
              ..limit(maxSyncRows))
            .get();
    final progress =
        await (_db.select(_db.progress)
              ..where((row) => row.dirty.equals(true))
              ..limit(maxSyncRows - library.length))
            .get();

    return (library: library, progress: progress);
  }

  Future<_Answer> _exchange(int cursor, _Changes sent) async {
    final response = await _api.post('/sync', {
      'cursor': cursor,
      'changes': {
        'library': [for (final row in sent.library) _libraryToJson(row)],
        'progress': [for (final row in sent.progress) _progressToJson(row)],
      },
    });
    final json = jsonDecode(utf8.decode(response.bodyBytes)) as Json;
    final changes = json['changes']! as Json;

    return (
      cursor: json['cursor']! as int,
      hasMore: json['hasMore']! as bool,
      changes: (
        library: parseList(changes['library'], _libraryFromJson),
        progress: parseList(changes['progress'], _progressFromJson),
      ),
    );
  }

  Future<void> _apply(_Changes sent, _Answer answer) => _db.transaction(() async {
    await _markSynced(sent);

    final unsyncedLibrary = {
      for (final row in await (_db.select(_db.library)..where((row) => row.dirty.equals(true))).get())
        (row.sourceId, row.mangaKey): row.updatedAt,
    };
    final unsyncedProgress = {
      for (final row in await (_db.select(_db.progress)..where((row) => row.dirty.equals(true))).get())
        (row.sourceId, row.mangaKey, row.chapterKey): row.updatedAt,
    };

    await _db.batch((batch) {
      batch
        ..insertAllOnConflictUpdate(_db.library, [
          for (final row in answer.changes.library)
            if ((unsyncedLibrary[(row.sourceId, row.mangaKey)] ?? -1) <= row.updatedAt) row,
        ])
        ..insertAllOnConflictUpdate(_db.progress, [
          for (final row in answer.changes.progress)
            if ((unsyncedProgress[(row.sourceId, row.mangaKey, row.chapterKey)] ?? -1) <= row.updatedAt) row,
        ])
        ..insertAllOnConflictUpdate(_db.syncCursors, [SyncCursor(id: 0, value: answer.cursor)]);
    });
  });

  // A row edited while the request was running has a newer time and stays marked for the next sync.
  Future<void> _markSynced(_Changes sent) => _db.batch((batch) {
    for (final row in sent.library) {
      batch.update(
        _db.library,
        const LibraryCompanion(dirty: Value(false)),
        where: (table) =>
            table.sourceId.equals(row.sourceId) &
            table.mangaKey.equals(row.mangaKey) &
            table.updatedAt.equals(row.updatedAt),
      );
    }
    for (final row in sent.progress) {
      batch.update(
        _db.progress,
        const ProgressCompanion(dirty: Value(false)),
        where: (table) =>
            table.sourceId.equals(row.sourceId) &
            table.mangaKey.equals(row.mangaKey) &
            table.chapterKey.equals(row.chapterKey) &
            table.updatedAt.equals(row.updatedAt),
      );
    }
  });
}

Json _libraryToJson(LibraryEntry row) => {
  'sourceId': row.sourceId,
  'mangaKey': row.mangaKey,
  'title': row.title,
  'coverUrl': row.coverUrl,
  'favorite': row.favorite,
  'categories': row.categories,
  'addedAt': row.addedAt,
  'updatedAt': row.updatedAt,
  'deleted': row.deleted,
};

LibraryEntry _libraryFromJson(Json json) => LibraryEntry(
  sourceId: json['sourceId']! as String,
  mangaKey: json['mangaKey']! as String,
  title: json['title']! as String,
  coverUrl: json['coverUrl'] as String?,
  favorite: json['favorite']! as bool,
  categories: (json['categories']! as List<Object?>).cast<String>(),
  addedAt: json['addedAt']! as int,
  updatedAt: json['updatedAt']! as int,
  deleted: json['deleted']! as bool,
  dirty: false,
);

Json _progressToJson(ChapterProgress row) => {
  'sourceId': row.sourceId,
  'mangaKey': row.mangaKey,
  'chapterKey': row.chapterKey,
  'chapterName': row.chapterName,
  'chapterNumber': row.chapterNumber,
  'lastPage': row.lastPage,
  'read': row.read,
  'lastReadAt': row.lastReadAt,
  'updatedAt': row.updatedAt,
  'deleted': row.deleted,
};

ChapterProgress _progressFromJson(Json json) => ChapterProgress(
  sourceId: json['sourceId']! as String,
  mangaKey: json['mangaKey']! as String,
  chapterKey: json['chapterKey']! as String,
  chapterName: json['chapterName']! as String,
  chapterNumber: (json['chapterNumber']! as num).toDouble(),
  lastPage: json['lastPage']! as int,
  read: json['read']! as bool,
  lastReadAt: json['lastReadAt'] as int?,
  updatedAt: json['updatedAt']! as int,
  deleted: json['deleted']! as bool,
  dirty: false,
);
