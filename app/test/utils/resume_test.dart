import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/database/app_database.dart';
import 'package:holloww/models/content.dart';
import 'package:holloww/utils/resume.dart';

final chapters = [
  for (var number = 5; number > 0; number--)
    Chapter(key: '$number', name: 'Chapter $number', number: number.toDouble(), publishedAt: null),
];

Map<String, ChapterProgress> progress(Map<int, ({bool read, int? at})> chapters) => {
  for (final MapEntry(key: number, :value) in chapters.entries)
    '$number': ChapterProgress(
      sourceId: 'komiku',
      mangaKey: 'x',
      chapterKey: '$number',
      chapterName: '',
      chapterNumber: number.toDouble(),
      lastPage: 0,
      read: value.read,
      lastReadAt: value.at,
      updatedAt: 0,
      deleted: false,
      dirty: false,
    ),
};

String? resume(Map<int, ({bool read, int? at})> state) {
  final index = findResumeIndex(chapters, progress(state));

  return index == null ? null : chapters[index].key;
}

void main() {
  test('starts with the first chapter', () => expect(resume({}), '1'));

  test('returns to an unfinished chapter', () {
    expect(resume({1: (read: true, at: 10), 2: (read: false, at: 20)}), '2');
  });

  test('goes on after a finished chapter, past others already read', () {
    expect(resume({2: (read: true, at: 20)}), '3');
    expect(resume({2: (read: true, at: 20), 3: (read: true, at: null)}), '4');
  });

  test('follows the chapter opened last, not the highest one', () {
    expect(resume({4: (read: true, at: 10), 1: (read: false, at: 20)}), '1');
  });

  test('uses chapters marked by hand when nothing was opened', () {
    expect(resume({1: (read: true, at: null), 2: (read: true, at: null)}), '3');
  });

  test('stays on the newest chapter when everything is read', () {
    expect(resume({5: (read: true, at: 10)}), '5');
  });

  test('copes with chapters the site removed', () {
    expect(resume({99: (read: false, at: 50), 2: (read: false, at: 10)}), '2');
    expect(findResumeIndex(const [], progress({1: (read: true, at: 1)})), isNull);
  });
}
