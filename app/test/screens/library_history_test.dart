import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/app.dart';
import 'package:holloww/screens/reader_screen.dart';
import 'package:holloww/services/library_service.dart';
import 'package:holloww/services/session_controller.dart';
import 'package:holloww/widgets/cover_image.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_server.dart';
import '../helpers/navigation.dart';
import '../helpers/window.dart';

MangaInfo manga(String title) => (sourceId: 'komiku', mangaKey: title, title: title, coverUrl: null);
ChapterInfo chapter(int number) => (key: '$number', name: 'Chapter $number', number: number.toDouble());

void main() {
  late FakeServer server;
  late MemoryDatabases databases;
  late SessionController session;
  late LibraryService library;

  setUp(() async {
    server = FakeServer()..addUser('ana@example.com', 'password');
    server.content['/sources/komiku/manga/Bleach/chapters'] = (_) => http.Response(
      jsonEncode([
        for (var number = 3; number > 0; number--)
          {'key': '$number', 'name': 'Chapter $number', 'number': number, 'publishedAt': null},
      ]),
      200,
    );
    databases = MemoryDatabases();
    session = createSession(server, databases, MemorySecretStore());
    await session.signIn('ana@example.com', 'password');
    library = (session.value as SignedIn).library;
    for (final title in ['Bleach', 'One Piece', 'Solo Leveling']) {
      await library.addToLibrary(manga(title));
    }
  });

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> tapTooltip(WidgetTester tester, String tooltip) async {
    await tester.tap(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
  }

  Future<void> openApp(WidgetTester tester, {Size window = const Size(800, 1200)}) async {
    useWindow(tester, window);
    await tester.pumpWidget(HollowwApp(session: session));
    await tester.pumpAndSettle();
  }

  Future<void> goBack(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
  }

  testWidgets('the library can be searched, sorted and opened without a connection', (tester) async {
    server.offline = true;
    await library.saveProgress(manga('Solo Leveling'), chapter(1), page: 0, read: false);
    await openApp(tester);
    double left(String title) => tester.getTopLeft(find.text(title).last).dx;
    expect(left('Bleach'), lessThan(left('Solo Leveling')));

    await tapTooltip(tester, 'Sort');
    await tapText(tester, 'Last read');
    expect(left('Solo Leveling'), lessThan(left('Bleach')));

    await tapTooltip(tester, 'Search your library');
    await tester.enterText(find.byType(TextField), 'piece');
    await tester.pumpAndSettle();
    expect(find.text('One Piece'), findsOneWidget);
    expect(find.text('Bleach'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No title in this list matches "zzz".'), findsOneWidget);
    expect(server.contentRequests, isEmpty);
  });

  testWidgets('favorites and a new category organize the library', (tester) async {
    await openApp(tester);
    await tapText(tester, 'Bleach');
    await tapTooltip(tester, 'Add to favorites');
    await tapText(tester, 'About');
    await tapText(tester, 'New');
    await tester.enterText(find.byType(TextFormField), ' Weekly ');
    await tapText(tester, 'Add');
    expect(tester.widget<FilterChip>(find.byType(FilterChip)).selected, isTrue);
    await goBack(tester);

    await tapText(tester, 'Favorites');
    expect(find.text('Bleach'), findsOneWidget);
    expect(find.text('One Piece'), findsNothing);
    await tapText(tester, 'Library');
    expect(find.text('One Piece'), findsOneWidget);
    await tapText(tester, 'Weekly');
    expect(find.text('Bleach'), findsOneWidget);
    expect(find.text('One Piece'), findsNothing);
  });

  testWidgets('a category can be renamed and deleted, keeping its manga', (tester) async {
    await library.setCategories(manga('Bleach'), ['Weekly']);
    await openApp(tester);
    await tapText(tester, 'Weekly');
    await tester.longPress(find.text('Weekly'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Rename category');
    await tester.enterText(find.byType(TextFormField), 'Monthly');
    await tapText(tester, 'Rename');
    expect(find.text('Weekly'), findsNothing);
    expect(find.text('One Piece'), findsNothing);

    await tester.tap(find.text('Monthly'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tapText(tester, 'Delete category');
    await tapText(tester, 'Delete category');
    expect(find.text('Monthly'), findsNothing);
    expect(find.text('Bleach'), findsOneWidget);
    expect(find.text('One Piece'), findsOneWidget);
  });

  testWidgets('history is grouped by day', (tester) async {
    final now = DateTime.now();
    for (final (days, title) in [(0, 'Bleach'), (1, 'One Piece'), (40, 'Solo Leveling')]) {
      final then = LibraryService(
        databases.open('id-ana'),
        clock: () => DateTime(now.year, now.month, now.day - days, 0, 0, 1),
      );
      await then.saveProgress(manga(title), chapter(1), page: 2, read: days == 1);
    }
    server.offline = true;
    await openApp(tester);
    await tapText(tester, 'History');

    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Today'), lessThan(top('Bleach')));
    expect(top('Bleach'), lessThan(top('Yesterday')));
    expect(top('Yesterday'), lessThan(top('One Piece')));
    expect(top('One Piece'), lessThan(top('Solo Leveling')));
    expect(find.textContaining('Chapter 1, page 3'), findsNWidgets(2));
    expect(find.textContaining('Chapter 1, finished'), findsOneWidget);
  });

  testWidgets('tapping history continues in the reader, offline with a retry', (tester) async {
    await library.saveProgress(manga('Bleach'), chapter(1), page: 9, read: true);
    server.offline = true;
    await openApp(tester);
    await tapText(tester, 'History');
    await tester.tap(find.widgetWithText(InkWell, 'Bleach'));
    await tester.pumpAndSettle();
    expect(find.textContaining("Can't reach the server"), findsOneWidget);

    server.offline = false;
    await tapText(tester, 'Try again');
    expect(tester.widget<ReaderScreen>(find.byType(ReaderScreen)).chapters.length, 3);
    expect(tester.widget<ReaderScreen>(find.byType(ReaderScreen)).initialIndex, 1);
  });

  testWidgets('history entries can be removed after confirming', (tester) async {
    await library.saveProgress(manga('Bleach'), chapter(1), page: 9, read: true);
    await openApp(tester);
    await tapText(tester, 'History');
    await tapTooltip(tester, 'Options for Bleach');
    await tapText(tester, 'Remove from history');
    await tapText(tester, 'Cancel');
    expect(find.text('Today'), findsOneWidget);

    await tapTooltip(tester, 'Options for Bleach');
    await tapText(tester, 'Remove from history');
    await tapText(tester, 'Remove');
    expect(find.text('Nothing read yet'), findsOneWidget);
    expect((await library.getProgress(manga('Bleach'), '1'))!.read, isTrue);
  });

  testWidgets('the manga page offers to start, then to continue', (tester) async {
    await openApp(tester);
    await tapText(tester, 'Bleach');
    expect(find.text('Start reading'), findsOneWidget);

    await library.markChapters(manga('Bleach'), [chapter(1)], read: true);
    await tester.pumpAndSettle();
    expect(find.text('Continue chapter 2'), findsOneWidget);
  });

  testWidgets('500 manga build only what is on screen', (tester) async {
    for (var i = 0; i < 500; i++) {
      await library.addToLibrary(manga('Manga $i'));
    }
    await openApp(tester);

    expect(find.byType(CoverImage).evaluate().length, lessThan(40));
  });

  testWidgets('both screens fit a small phone with large text', (tester) async {
    await library.setCategories(manga('Bleach'), ['A rather long category name']);
    await library.saveProgress(manga('Bleach'), chapter(1), page: 9, read: true);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openApp(tester, window: const Size(320, 568));
    expect(tester.takeException(), isNull);
    await tester.tap(navigationIcon('History'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the card continues what was read last, and covers show their last chapter', (tester) async {
    final earlier = LibraryService(databases.open('id-ana'), clock: () => DateTime(2026));
    await earlier.saveProgress(manga('One Piece'), chapter(1), page: 4, read: false);
    await library.saveProgress(manga('Bleach'), chapter(2), page: 9, read: false);
    await library.removeFromLibrary(manga('Bleach'));
    await openApp(tester);
    expect(find.text('Bleach'), findsOneWidget);
    expect(find.text('Stopped at page 10'), findsOneWidget);
    expect(find.text('Ch. 1'), findsOneWidget);
    expect(find.text('Ch. 2'), findsNothing);

    await tapText(tester, 'Continue');
    expect(tester.widget<ReaderScreen>(find.byType(ReaderScreen)).manga.title, 'Bleach');
  });

  testWidgets('searching on a phone opens its own page', (tester) async {
    await openApp(tester, window: const Size(412, 917));
    await tapTooltip(tester, 'Search your library');
    await tester.enterText(find.byType(TextField), 'piece');
    await tester.pumpAndSettle();
    expect(find.text('One Piece').hitTestable(), findsOneWidget);
    expect(find.text('Bleach').hitTestable(), findsNothing);

    await tapTooltip(tester, 'Clear search');
    expect(find.text('Bleach').hitTestable(), findsOneWidget);
  });

  testWidgets('an empty library leads to Browse', (tester) async {
    for (final title in ['Bleach', 'One Piece', 'Solo Leveling']) {
      await library.removeFromLibrary(manga(title));
    }
    await openApp(tester);
    await tapText(tester, 'Open Browse');

    expect(server.contentRequests.single.path, '/sources');
  });
}
