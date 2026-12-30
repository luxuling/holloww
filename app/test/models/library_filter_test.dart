import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/database/app_database.dart';
import 'package:holloww/models/library_filter.dart';
import 'package:holloww/services/library_service.dart';

LibraryItem item(
  String title, {
  int added = 0,
  int? lastRead,
  bool favorite = false,
  List<String> categories = const [],
}) => (
  entry: LibraryEntry(
    sourceId: 'komiku',
    mangaKey: title,
    updatedAt: 0,
    deleted: false,
    dirty: false,
    title: title,
    favorite: favorite,
    categories: categories,
    addedAt: added,
  ),
  lastReadAt: lastRead,
  lastChapter: null,
);

final items = [
  item('solo Leveling', added: 1, lastRead: 5, categories: ['Weekly']),
  item('One Piece', added: 3, favorite: true, categories: ['Weekly', 'action']),
  item('Bleach', added: 2, lastRead: 9),
];

List<String> titles(LibraryFilter filter) => [for (final item in filter.apply(items)) item.entry.title];

void main() {
  test('sorts by title without regard to case, by last read and by date added', () {
    expect(titles(const LibraryFilter()), ['Bleach', 'One Piece', 'solo Leveling']);
    expect(titles(const LibraryFilter(sort: LibrarySort.lastRead)), ['Bleach', 'solo Leveling', 'One Piece']);
    expect(titles(const LibraryFilter(sort: LibrarySort.added)), ['One Piece', 'Bleach', 'solo Leveling']);
  });

  test('search finds all words in any order', () {
    expect(titles(const LibraryFilter(query: 'LEVEL solo')), ['solo Leveling']);
    expect(titles(const LibraryFilter(query: 'solo piece')), isEmpty);
  });

  test('filters combine', () {
    expect(titles(const LibraryFilter(category: 'Weekly')), ['One Piece', 'solo Leveling']);
    expect(titles(const LibraryFilter(favoritesOnly: true)), ['One Piece']);
    expect(titles(const LibraryFilter(category: 'Weekly', favoritesOnly: true)), ['One Piece']);
    expect(titles(const LibraryFilter(category: 'Weekly', query: 'solo')), ['solo Leveling']);
  });

  test('categories are listed once in order', () {
    expect(sortCategories([for (final item in items) item.entry]), ['action', 'Weekly']);
  });
}
