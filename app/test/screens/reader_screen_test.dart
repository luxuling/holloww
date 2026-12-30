import 'dart:async';
import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/database/app_database.dart';
import 'package:holloww/models/content.dart';
import 'package:holloww/models/reader_mode.dart';
import 'package:holloww/screens/reader_screen.dart';
import 'package:holloww/services/library_service.dart';
import 'package:holloww/services/session_controller.dart';
import 'package:holloww/widgets/reader/page_placeholder.dart';
import 'package:holloww/widgets/reader/reader_bars.dart';
import 'package:holloww/widgets/reader/reader_page.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_images.dart';
import '../helpers/fake_server.dart';

const manga = (sourceId: 'komiku', mangaKey: 'x', title: 'One Piece', coverUrl: null);
const pageCount = 8;

final chapters = [
  for (var number = 3; number > 0; number--)
    Chapter(key: '$number', name: 'Chapter $number', number: number.toDouble(), publishedAt: null),
];

String url(int chapter, int page) => 'https://img.test/$chapter/$page.jpg';

void main() {
  late FakeServer server;
  late SessionController session;
  late LibraryService library;
  late FakePageImages images;

  setUp(() async {
    server = FakeServer()..addUser('ana@example.com', 'password');
    for (var chapter = 1; chapter <= 3; chapter++) {
      server.content['/sources/komiku/manga/x/chapters/$chapter/pages'] = (_) =>
          http.Response(jsonEncode([for (var page = 1; page <= pageCount; page++) url(chapter, page)]), 200);
    }
    session = createSession(server, MemoryDatabases(), MemorySecretStore());
    await session.signIn('ana@example.com', 'password');
    library = (session.value as SignedIn).library;
  });

  Future<void> open(
    WidgetTester tester, {
    ReaderMode? mode,
    int chapter = 2,
    int height = 150,
    Completer<void>? gate,
    bool settle = true,
  }) async {
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(imageCache.clear);
    images = await FakePageImages.create(tester, height: height)
      ..gate = gate;
    if (mode != null) await library.setReaderMode(manga, mode);

    await tester.pumpWidget(
      MaterialApp(
        home: ReaderScreen(
          key: UniqueKey(),
          manga: manga,
          chapters: chapters,
          initialIndex: chapters.length - chapter,
          content: session.content,
          library: library,
          images: images,
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
      return;
    }

    // A page that waits shows a spinner, which never settles.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<ChapterProgress?> saved(WidgetTester tester, [int chapter = 2]) async {
    await tester.pump(const Duration(seconds: 1));

    return library.getProgress(manga, '$chapter');
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key, [int times = 1]) async {
    for (var i = 0; i < times; i++) {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }
  }

  int shownPage(WidgetTester tester) {
    final bar = tester.widget<ReaderBottomBar>(find.byType(ReaderBottomBar));
    expect(bar.pageCount, pageCount);

    return bar.page + 1;
  }

  Finder page(int number) => find.bySemanticsLabel('Page $number');

  Rect rectOf(WidgetTester tester, int number) =>
      tester.getRect(find.byWidgetPredicate((widget) => widget is ReaderPage && widget.number == number));

  group('pages', () {
    testWidgets('turn with taps, following the reading direction', (tester) async {
      await open(tester, mode: ReaderMode.leftToRight);
      await tester.tapAt(const Offset(380, 300));
      await tester.pumpAndSettle();
      expect((await saved(tester))!.lastPage, 1);

      await open(tester, mode: ReaderMode.rightToLeft);
      await tester.tapAt(const Offset(20, 300));
      await tester.pumpAndSettle();
      expect((await saved(tester))!.lastPage, 2);
      await tester.tapAt(const Offset(380, 300));
      await tester.pumpAndSettle();
      expect((await saved(tester))!.lastPage, 1);
    });

    testWidgets('turn with swipes, keys and the mouse wheel', (tester) async {
      await open(tester, mode: ReaderMode.leftToRight);
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect((await saved(tester))!.lastPage, 1);

      await press(tester, LogicalKeyboardKey.arrowRight);
      await press(tester, LogicalKeyboardKey.space);
      await press(tester, LogicalKeyboardKey.arrowLeft);
      expect((await saved(tester))!.lastPage, 2);

      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      final mouse = TestPointer(1, PointerDeviceKind.mouse)..hover(const Offset(200, 300));
      for (var i = 0; i < 4; i++) {
        await tester.sendEventToBinding(mouse.scroll(const Offset(0, 40)));
      }
      await tester.pumpAndSettle();
      expect((await saved(tester))!.lastPage, 3);
    });

    testWidgets('the left arrow goes forward from right to left', (tester) async {
      await open(tester, mode: ReaderMode.rightToLeft);
      await press(tester, LogicalKeyboardKey.arrowLeft, 2);

      expect((await saved(tester))!.lastPage, 2);
    });

    testWidgets('a pinch zooms, and dragging then moves the page instead of turning it', (tester) async {
      await open(tester, mode: ReaderMode.leftToRight);
      final before = rectOf(tester, 1).width;
      final one = await tester.startGesture(const Offset(180, 300), pointer: 1);
      final two = await tester.startGesture(const Offset(220, 300), pointer: 2);
      await one.moveTo(const Offset(100, 300));
      await two.moveTo(const Offset(300, 300));
      await tester.pump();
      await one.up();
      await two.up();
      await tester.pumpAndSettle();
      expect(rectOf(tester, 1).width, greaterThan(before * 2));

      await tester.fling(find.byType(PageView), const Offset(-200, 0), 1000);
      await tester.pumpAndSettle();
      expect((await saved(tester))!.lastPage, 0);

      await press(tester, LogicalKeyboardKey.minus, 8);
      expect(rectOf(tester, 1).width, closeTo(before, 0.1));
    });
  });

  group('long strip', () {
    testWidgets('is the default and tracks the page on screen', (tester) async {
      await open(tester);
      expect(find.byType(CustomScrollView), findsOneWidget);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -1300));
      await tester.pumpAndSettle();

      expect((await saved(tester))!.lastPage, 2);
    });

    testWidgets('earlier pages load without moving the current one', (tester) async {
      await library.saveProgress(manga, (key: '2', name: 'Chapter 2', number: 2), page: 4, read: false);
      await open(tester, height: 700);
      expect(rectOf(tester, 5).top, 0);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, 500));
      await tester.pumpAndSettle();
      expect(rectOf(tester, 5).top, closeTo(500, 25));
      expect(rectOf(tester, 4).bottom, closeTo(500, 25));
    });

    testWidgets('zooming keeps the spot under the fingers', (tester) async {
      await open(tester);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
      await tester.pumpAndSettle();
      final before = rectOf(tester, 2);
      final spot = (300 - before.top) / before.height;

      await press(tester, LogicalKeyboardKey.equal, 3);
      final after = rectOf(tester, 2);
      expect(after.width, greaterThan(before.width * 1.5));
      expect((300 - after.top) / after.height, closeTo(spot, 0.01));
    });

    testWidgets('turning the phone keeps the place', (tester) async {
      await open(tester);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -1500));
      await tester.pumpAndSettle();
      final page = (await saved(tester))!.lastPage;
      tester.view.physicalSize = const Size(700, 400);
      await tester.pumpAndSettle();

      expect((await saved(tester))!.lastPage, closeTo(page, 1));
    });

    testWidgets('only builds pages near the screen', (tester) async {
      await open(tester, height: 1000);

      expect(find.byType(ReaderPage).evaluate().length, lessThan(4));
    });
  });

  group('progress', () {
    testWidgets('reopens at the saved page in every mode', (tester) async {
      for (final mode in ReaderMode.values) {
        await library.saveProgress(manga, (key: '2', name: 'Chapter 2', number: 2), page: 5, read: false);
        await open(tester, mode: mode);
        await press(tester, LogicalKeyboardKey.enter);

        expect(shownPage(tester), 6, reason: mode.label);
      }
    });

    testWidgets('the last page marks the chapter read, in pages and in a strip', (tester) async {
      await open(tester, mode: ReaderMode.leftToRight, chapter: 1);
      await press(tester, LogicalKeyboardKey.arrowRight, pageCount - 2);
      expect((await saved(tester, 1))!.read, isFalse);
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect((await saved(tester, 1))!.read, isTrue);

      await open(tester, mode: ReaderMode.strip);
      expect((await saved(tester))!.read, isFalse);
      await press(tester, LogicalKeyboardKey.space, 12);
      expect((await saved(tester))!.read, isTrue);
    });

    testWidgets('a finished chapter starts over but stays read', (tester) async {
      await library.saveProgress(manga, (key: '2', name: 'Chapter 2', number: 2), page: 7, read: true);
      await open(tester);

      expect((await saved(tester))!.lastPage, 0);
      expect((await saved(tester))!.read, isTrue);
    });

    testWidgets('is saved while pages are turned without a pause', (tester) async {
      await open(tester, mode: ReaderMode.leftToRight);
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      }

      expect((await library.getProgress(manga, '2'))!.lastPage, greaterThan(0));
    });

    testWidgets('is saved at once when leaving', (tester) async {
      await open(tester, mode: ReaderMode.leftToRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 210));
      await tester.pumpWidget(const SizedBox());

      expect((await saved(tester))!.lastPage, 1);
    });

    testWidgets('a chapter that never loaded is not added to history', (tester) async {
      server.offline = true;
      await open(tester);
      expect(await saved(tester), isNull);
      expect(find.textContaining("Can't reach the server"), findsOneWidget);

      server.offline = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(page(1), findsOneWidget);
    });
  });

  group('chapters', () {
    testWidgets('a strip continues into the next chapter by itself', (tester) async {
      await open(tester);
      for (var i = 0; i < 30 && find.text('Chapter 3').evaluate().isEmpty; i++) {
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.enter);

      expect(find.text('Chapter 3'), findsOneWidget);
      expect(shownPage(tester), 1);
      expect((await saved(tester))!.read, isTrue);
      expect((await saved(tester))!.lastPage, pageCount - 1);
      expect((await saved(tester, 3))!.read, isFalse);

      await press(tester, LogicalKeyboardKey.arrowUp, 5);
      expect(find.text('Chapter 2'), findsOneWidget);
    });

    testWidgets('pages continue into the next chapter in both directions', (tester) async {
      for (final (mode, key) in [
        (ReaderMode.leftToRight, LogicalKeyboardKey.arrowRight),
        (ReaderMode.rightToLeft, LogicalKeyboardKey.arrowLeft),
      ]) {
        await open(tester, mode: mode);
        await press(tester, LogicalKeyboardKey.home);
        await press(tester, key, pageCount + 1);
        await press(tester, LogicalKeyboardKey.enter);

        expect(find.text('Chapter 3'), findsOneWidget, reason: mode.label);
        expect(shownPage(tester), 2, reason: mode.label);
        expect((await saved(tester, 3))!.lastPage, 1);
      }
    });

    testWidgets('the next chapter is requested only near the end', (tester) async {
      await open(tester, mode: ReaderMode.leftToRight, chapter: 1);
      Iterable<Uri> requests() => server.contentRequests.where((uri) => uri.path.contains('/2/pages'));
      await press(tester, LogicalKeyboardKey.arrowRight, 3);
      expect(requests(), isEmpty);
      await press(tester, LogicalKeyboardKey.arrowRight);
      expect(requests(), hasLength(1));
    });

    testWidgets('waiting past the last page shows the next chapter when it arrives', (tester) async {
      await open(tester, mode: ReaderMode.leftToRight);
      server.offline = true;
      await press(tester, LogicalKeyboardKey.arrowRight, pageCount);
      expect(find.textContaining("Can't reach the server"), findsOneWidget);

      server.offline = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Chapter 3'), findsOneWidget);
      expect(shownPage(tester), 1);
    });

    testWidgets('the slider covers only the chapter on screen', (tester) async {
      await open(tester, mode: ReaderMode.leftToRight);
      await press(tester, LogicalKeyboardKey.arrowRight, pageCount + 2);
      await press(tester, LogicalKeyboardKey.enter);
      await tester.tapAt(tester.getTopLeft(find.byType(Slider)) + const Offset(18, 24));
      await tester.pumpAndSettle();

      expect(find.text('Chapter 3'), findsOneWidget);
      expect(shownPage(tester), 1);
    });

    testWidgets('keys and buttons change chapter and stop at both ends', (tester) async {
      await open(tester);
      await press(tester, LogicalKeyboardKey.keyN, 3);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text('Chapter 3'), findsOneWidget);

      await tester.tap(find.byTooltip('Previous chapter'));
      await tester.pumpAndSettle();
      expect(find.text('Chapter 2'), findsOneWidget);
      await press(tester, LogicalKeyboardKey.keyP, 3);
      expect(find.text('Chapter 1'), findsOneWidget);
    });

    testWidgets('the newest chapter says so', (tester) async {
      await open(tester, mode: ReaderMode.leftToRight, chapter: 3);
      await press(tester, LogicalKeyboardKey.arrowRight, pageCount + 2);

      expect(find.text("You're up to date"), findsOneWidget);
    });
  });

  testWidgets('preloads the next three pages of the current page only', (tester) async {
    await open(tester, mode: ReaderMode.leftToRight);
    expect(images.preloaded, [url(2, 2), url(2, 3), url(2, 4)]);

    images.preloaded.clear();
    await press(tester, LogicalKeyboardKey.end);
    expect(images.preloaded.last, url(3, 3));
  });

  testWidgets('pages that arrive late do not move the reader', (tester) async {
    await library.saveProgress(manga, (key: '2', name: 'Chapter 2', number: 2), page: 4, read: false);
    final gate = Completer<void>();
    await open(tester, height: 700, gate: gate, settle: false);
    expect(rectOf(tester, 5).top, 0);
    expect(find.byType(PagePlaceholder), findsWidgets);

    gate.complete();
    await tester.pumpAndSettle();
    expect(rectOf(tester, 5).top, 0);
    expect(rectOf(tester, 5).height, 2800);
    expect((await saved(tester))!.lastPage, 4);
  });

  testWidgets('keys work again after choosing a mode from the menu', (tester) async {
    await open(tester);
    await press(tester, LogicalKeyboardKey.enter);
    await tester.tap(find.byTooltip('Reading mode'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Left to right'));
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.arrowRight);

    expect(shownPage(tester), 2);
  });

  testWidgets('one failed page can be loaded again in place', (tester) async {
    await open(tester, mode: ReaderMode.leftToRight);
    images.broken.add(url(2, 4));
    await press(tester, LogicalKeyboardKey.arrowRight, 3);
    expect(find.text("Page 4 didn't load"), findsOneWidget);

    images.broken.clear();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text("Page 4 didn't load"), findsNothing);
    expect((await saved(tester))!.lastPage, 3);
  });

  testWidgets('the reading mode is remembered for the manga and keeps the page', (tester) async {
    await open(tester);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1300));
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.enter);
    await tester.tap(find.byTooltip('Reading mode'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Right to left'));
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsOneWidget);
    expect(shownPage(tester), 3);
    expect(await library.getReaderMode(manga), ReaderMode.rightToLeft);
  });

  testWidgets('the slider jumps to a page in both layouts', (tester) async {
    for (final mode in [ReaderMode.strip, ReaderMode.leftToRight]) {
      await open(tester, mode: mode);
      await press(tester, LogicalKeyboardKey.enter);
      await tester.tapAt(tester.getTopRight(find.byType(Slider)) + const Offset(-18, 24));
      await tester.pumpAndSettle();

      expect(shownPage(tester), 8, reason: mode.label);
    }
  });
}
