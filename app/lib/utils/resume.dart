import '../database/app_database.dart';
import '../models/content.dart';

// Chapters are newest first, so the next one to read has a lower index.
int? findResumeIndex(List<Chapter> chapters, Map<String, ChapterProgress> progress) {
  if (chapters.isEmpty) return null;

  bool isRead(int index) => progress[chapters[index].key]?.read ?? false;

  var index = _findLastOpened(chapters, progress);
  if (index == -1) index = chapters.indexWhere((chapter) => progress[chapter.key]?.read ?? false);
  if (index == -1) return chapters.length - 1;

  while (index > 0 && isRead(index)) {
    index--;
  }

  return index;
}

int _findLastOpened(List<Chapter> chapters, Map<String, ChapterProgress> progress) {
  int openedAt(int index) => progress[chapters[index].key]?.lastReadAt ?? 0;

  var latest = -1;
  for (var index = 0; index < chapters.length; index++) {
    if (openedAt(index) > (latest == -1 ? 0 : openedAt(latest))) latest = index;
  }

  return latest;
}
