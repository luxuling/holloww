import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/utils/format.dart';

void main() {
  test('recent times are counted, older ones are dates', () {
    final now = DateTime(2026, 12, 30, 12);
    String ago(Duration passed) => formatAgo(now.subtract(passed), now, (date) => 'day ${date.day}');

    expect(ago(const Duration(minutes: -5)), 'Just now');
    expect(ago(const Duration(seconds: 59)), 'Just now');
    expect(ago(const Duration(minutes: 1)), '1 minute ago');
    expect(ago(const Duration(minutes: 59)), '59 minutes ago');
    expect(ago(const Duration(hours: 1)), '1 hour ago');
    expect(ago(const Duration(hours: 23, minutes: 59)), '23 hours ago');
    expect(ago(const Duration(days: 1)), '1 day ago');
    expect(ago(const Duration(days: 6, hours: 23)), '6 days ago');
    expect(ago(const Duration(days: 7)), 'day 23');
  });

  test('chapter numbers have decimals only when needed', () {
    expect(formatChapterNumber(61), '61');
    expect(formatChapterNumber(61.5), '61.5');
  });
}
