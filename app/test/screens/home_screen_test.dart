import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/app.dart';
import 'package:holloww/database/app_database.dart';
import 'package:holloww/services/library_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true)));
  tearDown(() => db.close());

  Future<void> pumpApp(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(HollowwApp(library: LibraryService(db)));
    await tester.pumpAndSettle();
  }

  Finder title(String text) => find.descendant(of: find.byType(AppBar), matching: find.text(text));

  testWidgets('phone width uses bottom navigation and opens every section', (tester) async {
    await pumpApp(tester, const Size(360, 800));
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Your library is empty'), findsOneWidget);

    for (final label in ['History', 'Browse', 'Settings', 'Library']) {
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
      await tester.pumpAndSettle();
      expect(title(label), findsOneWidget);
    }
  });

  testWidgets('desktop width uses side navigation and keeps the section on resize', (tester) async {
    await pumpApp(tester, const Size(1280, 720));
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.descendant(of: find.byType(NavigationRail), matching: find.text('History')));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(400, 720);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(title('History'), findsOneWidget);
  });

  testWidgets('follows the system theme', (tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    for (final brightness in Brightness.values) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      await pumpApp(tester, const Size(360, 800));
      expect(Theme.of(tester.element(find.byType(AppBar))).brightness, brightness);
    }
  });

  testWidgets('saved manga appears without a restart', (tester) async {
    await pumpApp(tester, const Size(360, 800));
    await LibraryService(db)
        .addToLibrary((sourceId: 'komiku', mangaKey: 'one-piece', title: 'One Piece', coverUrl: null));
    await tester.pumpAndSettle();

    expect(find.text('One Piece'), findsOneWidget);
  });

  testWidgets('large text fits on a small phone', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpApp(tester, const Size(320, 568));
    expect(tester.takeException(), isNull);
  });
}
