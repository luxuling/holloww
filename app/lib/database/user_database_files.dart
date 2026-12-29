import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../services/session_controller.dart';
import 'app_database.dart';

class UserDatabaseFiles implements UserDatabases {
  const UserDatabaseFiles([this._getDirectory = getApplicationSupportDirectory]);

  final Future<Directory> Function() _getDirectory;

  @override
  AppDatabase open(String userId) =>
      AppDatabase(LazyDatabase(() async => NativeDatabase.createInBackground(await _getFile(userId))));

  @override
  Future<void> delete(String userId) async {
    final file = await _getFile(userId);

    for (final suffix in ['', '-journal', '-wal', '-shm']) {
      final part = File('${file.path}$suffix');
      if (await part.exists()) await part.delete();
    }
  }

  Future<File> _getFile(String userId) async {
    final directory = await _getDirectory();

    return File(p.join(directory.path, 'user-${Uri.encodeComponent(userId)}.sqlite'));
  }
}
