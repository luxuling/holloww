import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Library, Progress, SyncCursors])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  factory AppDatabase.onDevice() => AppDatabase(
    LazyDatabase(() async {
      final directory = await getApplicationSupportDirectory();

      return NativeDatabase.createInBackground(File(p.join(directory.path, 'holloww.sqlite')));
    }),
  );

  @override
  int get schemaVersion => 1;
}
