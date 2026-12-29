import 'dart:convert';

import 'package:drift/drift.dart';

import '../models/reader_mode.dart';

class StringListConverter extends TypeConverter<List<String>, String> {
  const StringListConverter();

  @override
  List<String> fromSql(String fromDb) => (jsonDecode(fromDb) as List<dynamic>).cast<String>();

  @override
  String toSql(List<String> value) => jsonEncode(value);
}

mixin SyncedTable on Table {
  TextColumn get sourceId => text()();
  TextColumn get mangaKey => text()();
  IntColumn get updatedAt => integer()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();
}

// NOTE: a deleted row can still have history, which shows its title and cover.
@DataClassName('LibraryEntry')
class Library extends Table with SyncedTable {
  TextColumn get title => text()();
  TextColumn get coverUrl => text().nullable()();
  BoolColumn get favorite => boolean().withDefault(const Constant(false))();
  TextColumn get categories => text().map(const StringListConverter()).withDefault(const Constant('[]'))();
  IntColumn get addedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {sourceId, mangaKey};
}

@DataClassName('ChapterProgress')
@TableIndex(name: 'progress_last_read_at', columns: {#lastReadAt})
class Progress extends Table with SyncedTable {
  TextColumn get chapterKey => text()();
  TextColumn get chapterName => text()();
  RealColumn get chapterNumber => real()();
  IntColumn get lastPage => integer().withDefault(const Constant(0))();
  BoolColumn get read => boolean().withDefault(const Constant(false))();
  IntColumn get lastReadAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {sourceId, mangaKey, chapterKey};
}

@DataClassName('SyncCursor')
class SyncCursors extends Table {
  IntColumn get id => integer().withDefault(const Constant(0))();
  IntColumn get value => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

// Stays on this device, because a phone and a desktop suit different modes.
class ReaderSettings extends Table {
  TextColumn get sourceId => text()();
  TextColumn get mangaKey => text()();
  TextColumn get mode => textEnum<ReaderMode>()();

  @override
  Set<Column<Object>> get primaryKey => {sourceId, mangaKey};
}
