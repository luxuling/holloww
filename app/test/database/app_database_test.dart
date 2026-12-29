import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/database/app_database.dart';
import 'package:holloww/models/reader_mode.dart';
import 'package:holloww/services/library_service.dart';
import 'package:sqlite3/sqlite3.dart';

const manga = (sourceId: 'komiku', mangaKey: 'x', title: 'Kept', coverUrl: null);

void main() {
  test('upgrading from version 1 keeps the library and adds reading modes', () async {
    final file = sqlite3.openInMemory();
    AppDatabase open() =>
        AppDatabase(DatabaseConnection(NativeDatabase.opened(file, closeUnderlyingOnClose: false)));

    final current = open();
    await LibraryService(current).addToLibrary(manga);
    await current.close();
    file
      ..execute('drop table reader_settings')
      ..execute('pragma user_version = 1');

    final upgraded = open();
    addTearDown(upgraded.close);
    final library = LibraryService(upgraded);
    expect((await library.watchLibrary().first).single.entry.title, 'Kept');
    await library.setReaderMode(manga, ReaderMode.rightToLeft);
    expect(await library.getReaderMode(manga), ReaderMode.rightToLeft);
  });
}
