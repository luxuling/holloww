String formatAgo(DateTime then, DateTime now, String Function(DateTime date) formatDate) {
  final passed = now.difference(then);

  // Sites set their own clocks, so a new chapter can look as if it came from the future.
  if (passed.inMinutes < 1) return 'Just now';
  if (passed.inHours < 1) return _ago(passed.inMinutes, 'minute');
  if (passed.inDays < 1) return _ago(passed.inHours, 'hour');
  if (passed.inDays < 7) return _ago(passed.inDays, 'day');

  return formatDate(then);
}

String _ago(int count, String unit) => count == 1 ? '1 $unit ago' : '$count ${unit}s ago';

String formatChapterNumber(double number) => number == number.truncate() ? '${number.truncate()}' : '$number';
