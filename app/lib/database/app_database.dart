import 'package:drift/drift.dart';

import '../models/reader_mode.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Library, Progress, SyncCursors, ReaderSettings])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      if (from < 2) await migrator.createTable(readerSettings);
    },
  );
}
