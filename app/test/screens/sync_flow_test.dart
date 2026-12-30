import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/app.dart';
import 'package:holloww/services/library_service.dart';
import 'package:holloww/services/session_controller.dart';
import 'package:holloww/widgets/auth_layout.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_server.dart';

const manga = (sourceId: 'komiku', mangaKey: 'x', title: 'One Piece', coverUrl: null);

void main() {
  late FakeServer server;
  late SessionController session;
  late LibraryService library;

  setUp(() async {
    server = FakeServer()..addUser('ana@example.com', 'password');
    session = createSession(server, MemoryDatabases(), MemorySecretStore());
    await session.signIn('ana@example.com', 'password');
    library = (session.value as SignedIn).library;
  });

  int syncs() => server.requests.where((path) => path == '/sync').length;

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(HollowwApp(session: session));
    await tester.pumpAndSettle();
  }

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
  }

  testWidgets('syncs on start and soon after a change, without repeating itself', (tester) async {
    await openApp(tester);
    expect(syncs(), 1);

    await library.addToLibrary(manga);
    await tester.pump(const Duration(seconds: 1));
    expect(syncs(), 1);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(syncs(), 2);
    expect(await library.countUnsynced(), 0);

    await tester.pump(const Duration(minutes: 10));
    expect(syncs(), 2);
  });

  testWidgets('continuous changes are sent every few seconds, not all at the end', (tester) async {
    await openApp(tester);
    for (var page = 0; page < 24; page++) {
      await library.saveProgress(manga, (key: '1', name: 'Chapter 1', number: 1), page: page, read: false);
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(syncs(), inInclusiveRange(2, 4));
    await tester.pump(const Duration(seconds: 6));
    expect(await library.countUnsynced(), 0);
  });

  testWidgets('sends changes when the app goes to the background and checks again on return', (tester) async {
    await openApp(tester);
    await library.addToLibrary(manga);
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    await tester.pump();
    expect(syncs(), 2);

    for (final state in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(syncs(), 3);
  });

  testWidgets('settings show the time, a failure and a manual sync', (tester) async {
    await openApp(tester);
    await openSettings(tester);
    expect(find.textContaining('Last synced at'), findsOneWidget);

    server.offline = true;
    await tester.tap(find.text('Sync now'));
    await tester.pumpAndSettle();
    expect(find.textContaining("Can't reach the server"), findsOneWidget);

    server.offline = false;
    await tester.tap(find.text('Sync now'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Last synced at'), findsOneWidget);
  });

  testWidgets('retries a lost connection with growing pauses, but not refused data', (tester) async {
    server.syncStatus = 503;
    await openApp(tester);
    expect(syncs(), 1);
    await tester.pump(const Duration(seconds: 11));
    expect(syncs(), 2);
    await tester.pump(const Duration(seconds: 11));
    expect(syncs(), 2);
    await tester.pump(const Duration(seconds: 10));
    expect(syncs(), 3);

    server.syncStatus = 400;
    await tester.pump(const Duration(seconds: 41));
    final refused = syncs();
    await tester.pump(const Duration(hours: 1));
    expect(syncs(), refused);
  });

  testWidgets('an expired session found while syncing asks for sign-in', (tester) async {
    server.expireSessions();
    await openApp(tester);

    expect(find.text('Sign in again'), findsOneWidget);
  });

  testWidgets('signing out first sends what is left', (tester) async {
    await openApp(tester);
    await library.addToLibrary(manga);
    await openSettings(tester);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeLayout), findsOneWidget);
    expect(syncs(), 2);
  });
}
