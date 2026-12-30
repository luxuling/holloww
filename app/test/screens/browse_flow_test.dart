import 'dart:convert';

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/app.dart';
import 'package:holloww/services/session_controller.dart';
import 'package:holloww/widgets/manga_grid.dart';
import 'package:holloww/widgets/site_select.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_server.dart';
import '../helpers/navigation.dart';
import '../helpers/window.dart';

http.Response respond(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

Map<String, Object?> summary(String key, [String? title]) => {
  'key': key,
  'title': title ?? key,
  'coverUrl': null,
};

Map<String, Object?> chapter(int number) => {
  'key': '$number',
  'name': 'Chapter $number',
  'number': number,
  'publishedAt': 1700000000000,
};

void main() {
  late FakeServer server;
  late SessionController session;

  setUp(() async {
    server = FakeServer()..addUser('ana@example.com', 'password');
    server.content.addAll({
      '/sources': (_) => respond([
        {'id': 'komiku', 'name': 'Komiku'},
        {'id': 'brand-new', 'name': 'Brand New'},
      ]),
      '/sources/komiku/manga': (query) => respond({
        'items': [for (var i = 0; i < 30; i++) summary('${query['sort']}-${query['page']}-$i')],
        'hasNextPage': query['page'] != '3',
      }),
      '/sources/komiku/search': (query) => respond({
        'items': [if (query['q'] != 'nothing') summary('one piece', 'Found ${query['q']}')],
        'hasNextPage': false,
      }),
      '/sources/brand-new/manga': (_) => respond({
        'items': [summary('other', 'From the new site')],
        'hasNextPage': false,
      }),
      '/sources/komiku/manga/one piece': (_) => respond({
        ...summary('one piece', 'One Piece – ワンピース'),
        'description': 'Pirates.',
        'status': 'ongoing',
        'genres': ['Action', 'Comedy'],
      }),
      '/sources/komiku/manga/one piece/chapters': (_) => respond([for (var i = 5; i > 0; i--) chapter(i)]),
    });
    session = createSession(server, MemoryDatabases(), MemorySecretStore());
    await session.signIn('ana@example.com', 'password');
  });

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> tapTooltip(WidgetTester tester, String tooltip) async {
    await tester.tap(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
  }

  // A stream only closes in real time, which widget tests otherwise replace.
  Future<List<T>> readNow<T>(WidgetTester tester, Stream<List<T>> stream) async =>
      (await tester.runAsync(() => stream.first))!;

  Future<void> openBrowse(WidgetTester tester) async {
    useWindow(tester, const Size(800, 1200));
    await tester.pumpWidget(HollowwApp(session: session));
    await tester.pumpAndSettle();
    await tapText(tester, 'Browse');
  }

  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(find.byType(TextField), query);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
  }

  Future<void> chooseSite(WidgetTester tester, String name) async {
    await tester.tap(find.byType(SiteSelect));
    await tester.pumpAndSettle();
    await tapText(tester, name);
  }

  Future<void> openOnePiece(WidgetTester tester) async {
    await openBrowse(tester);
    await search(tester, 'piece');
    await tapText(tester, 'Found piece');
  }

  Future<void> choose(WidgetTester tester, String chapter, String action) async {
    await tester.ensureVisible(find.text(chapter));
    await tester.pumpAndSettle();
    await tester.longPress(find.text(chapter));
    await tester.pumpAndSettle();
    await tapText(tester, action);
  }

  testWidgets('starting the app does not contact the sources', (tester) async {
    await tester.pumpWidget(HollowwApp(session: session));
    await tester.pumpAndSettle();

    expect(server.contentRequests, isEmpty);
  });

  testWidgets('scrolling loads every page once', (tester) async {
    await openBrowse(tester);
    for (var i = 0; i < 30; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
      await tester.pumpAndSettle();
    }

    expect(find.text('popular-3-29'), findsOneWidget);
    expect([for (final uri in server.contentRequests) ?uri.queryParameters['page']], ['1', '2', '3']);
  });

  testWidgets('switches between sources and sorting', (tester) async {
    await openBrowse(tester);
    await tapText(tester, 'Popular');
    await tapText(tester, 'Latest');
    expect(find.text('latest-1-0'), findsOneWidget);

    await chooseSite(tester, 'Brand New');
    expect(find.text('From the new site'), findsOneWidget);
    expect(find.text('latest-1-0'), findsNothing);
  });

  testWidgets('search waits for typing to stop, and clearing returns to the list', (tester) async {
    await openBrowse(tester);
    for (final text in ['s', 'so', 'solo']) {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Found solo'), findsOneWidget);
    expect([for (final uri in server.contentRequests) ?uri.queryParameters['q']], ['solo']);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('popular-1-0'), findsOneWidget);
  });

  testWidgets('says when nothing was found', (tester) async {
    await openBrowse(tester);
    await search(tester, 'nothing');

    expect(find.text('Nothing found'), findsOneWidget);
  });

  testWidgets('a broken site is explained while others still work', (tester) async {
    server.content['/sources/komiku/manga'] = (_) => respond({'error': 'changed', 'source': 'komiku'}, 502);
    await openBrowse(tester);
    expect(find.textContaining('This site has changed'), findsOneWidget);

    await chooseSite(tester, 'Brand New');
    expect(find.text('From the new site'), findsOneWidget);
  });

  testWidgets('being offline can be retried', (tester) async {
    server.offline = true;
    await openBrowse(tester);
    expect(find.textContaining("Can't reach the server"), findsOneWidget);

    server.offline = false;
    await tapText(tester, 'Try again');
    expect(find.byType(MangaGrid), findsOneWidget);
  });

  testWidgets('details show facts and chapters, and the library button works both ways', (tester) async {
    await openOnePiece(tester);
    expect(find.text('One Piece – ワンピース'), findsOneWidget);
    expect(find.text('From Komiku'), findsOneWidget);
    expect(find.text('5 ch.'), findsOneWidget);
    await tapText(tester, 'About');
    for (final fact in ['Pirates.', 'Ongoing', 'Komiku', '5', 'Action, Comedy']) {
      expect(find.text(fact), findsOneWidget);
    }
    expect(find.text('Categories'), findsNothing);

    final library = (session.value as SignedIn).library;
    await tapTooltip(tester, 'Add to library');
    expect((await readNow(tester, library.watchLibrary())).single.entry.title, 'One Piece – ワンピース');
    await tapTooltip(tester, 'Remove from library');
    expect(await readNow(tester, library.watchLibrary()), isEmpty);
  });

  testWidgets('the star saves a manga that is not in the library yet', (tester) async {
    await openOnePiece(tester);
    await tapTooltip(tester, 'Add to favorites');

    final library = (session.value as SignedIn).library;
    expect((await readNow(tester, library.watchLibrary())).single.entry.favorite, isTrue);
    expect(find.byTooltip('Remove from library'), findsOneWidget);
    await tapTooltip(tester, 'Remove from favorites');
    expect((await readNow(tester, library.watchLibrary())).single.entry.favorite, isFalse);
  });

  testWidgets('screen readers can mark chapters without a long press', (tester) async {
    final handle = tester.ensureSemantics();
    await openOnePiece(tester);
    final data = tester.getSemantics(find.text('Chapter 3')).getSemanticsData();
    expect(
      [for (final id in data.customSemanticsActionIds!) CustomSemanticsAction.getAction(id)!.label],
      ['Mark as read', 'Mark this and earlier as read'],
    );
    handle.dispose();
  });

  testWidgets('chapters can be marked read and unread, alone or with earlier ones', (tester) async {
    await openOnePiece(tester);
    await choose(tester, 'Chapter 3', 'Mark this and earlier as read');
    expect(find.text('Finished'), findsNWidgets(3));

    await choose(tester, 'Chapter 2', 'Mark as unread');
    expect(find.text('Finished'), findsNWidgets(2));
    expect(await readNow(tester, (session.value as SignedIn).library.watchHistory()), isEmpty);
  });

  testWidgets('a saved manga opens offline with its title and a retry', (tester) async {
    final library = (session.value as SignedIn).library;
    await library.addToLibrary((sourceId: 'komiku', mangaKey: 'one piece', title: 'Saved', coverUrl: null));
    server.offline = true;
    useWindow(tester, const Size(800, 1200));
    await tester.pumpWidget(HollowwApp(session: session));
    await tester.pumpAndSettle();
    await tapText(tester, 'Saved');
    expect(find.byTooltip('Remove from library'), findsOneWidget);
    expect(find.text('From Komiku'), findsOneWidget);
    expect(find.textContaining("Can't reach the server"), findsOneWidget);

    server.offline = false;
    await tapText(tester, 'Try again');
    expect(find.text('5 ch.'), findsOneWidget);
    expect((await readNow(tester, library.watchLibrary())).single.entry.title, 'One Piece – ワンピース');
  });

  testWidgets('an expired session closes an open manga', (tester) async {
    await openBrowse(tester);
    await search(tester, 'piece');
    server.expireSessions();
    await tapText(tester, 'Found piece');

    expect(find.text('Sign in again'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    useWindow(tester, const Size(320, 568));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(HollowwApp(session: session));
    await tester.pumpAndSettle();
    await tester.tap(navigationIcon('Browse'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a phone chooses the site in a sheet', (tester) async {
    useWindow(tester, const Size(320, 568));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(HollowwApp(session: session));
    await tester.pumpAndSettle();
    await tester.tap(navigationIcon('Browse'));
    await tester.pumpAndSettle();
    await chooseSite(tester, 'Brand New');
    expect(find.text('From the new site'), findsOneWidget);

    await tapText(tester, 'From the new site');
    expect(find.text('From Brand New'), findsOneWidget);
    Color barColor() => tester
        .widget<ColoredBox>(
          find.ancestor(of: find.byTooltip('Back'), matching: find.byType(ColoredBox)).first,
        )
        .color;
    expect(barColor().a, 0);
    await tester.drag(find.byType(CustomScrollView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(barColor().a, 1);
    await tapText(tester, 'About');
    expect(tester.takeException(), isNull);
  });
}
