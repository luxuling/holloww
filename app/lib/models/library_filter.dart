import '../database/app_database.dart';
import '../services/library_service.dart';

enum LibrarySort {
  title('Title'),
  lastRead('Last read'),
  added('Date added');

  const LibrarySort(this.label);

  final String label;
}

class LibraryFilter {
  const LibraryFilter({
    this.query = '',
    this.category,
    this.favoritesOnly = false,
    this.sort = LibrarySort.title,
  });

  final String query;
  final String? category;
  final bool favoritesOnly;
  final LibrarySort sort;

  List<LibraryItem> apply(List<LibraryItem> items) {
    final words = query.toLowerCase().split(' ').where((word) => word.isNotEmpty);

    return [
      for (final item in items)
        if ((!favoritesOnly || item.entry.favorite) &&
            (category == null || item.entry.categories.contains(category)) &&
            words.every(item.entry.title.toLowerCase().contains))
          item,
    ]..sort(_compare);
  }

  int _compare(LibraryItem a, LibraryItem b) {
    final order = switch (sort) {
      LibrarySort.title => 0,
      LibrarySort.lastRead => (b.lastReadAt ?? 0).compareTo(a.lastReadAt ?? 0),
      LibrarySort.added => b.entry.addedAt.compareTo(a.entry.addedAt),
    };

    return order != 0 ? order : a.entry.title.toLowerCase().compareTo(b.entry.title.toLowerCase());
  }
}

List<String> sortCategories(Iterable<LibraryEntry> entries) =>
    {for (final entry in entries) ...entry.categories}.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
