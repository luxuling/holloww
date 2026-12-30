import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/app.dart';
import 'package:holloww/services/api_client.dart';
import 'package:holloww/services/session_controller.dart';
import 'package:holloww/services/session_storage.dart';
import 'package:holloww/widgets/app_sheet.dart';
import 'package:holloww/widgets/auth_layout.dart';
import 'package:holloww/widgets/labeled_field.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_server.dart';

const email = 'ana@example.com';
const password = 'a long password';

void main() {
  late FakeServer server;
  late MemoryDatabases databases;

  setUp(() {
    server = FakeServer();
    databases = MemoryDatabases();
  });

  Future<SessionController> pumpApp(
    WidgetTester tester, {
    SecretStore? secrets,
    bool openSignIn = true,
  }) async {
    final session = createSession(server, databases, secrets ?? MemorySecretStore());
    await session.restore();
    await tester.pumpWidget(HollowwApp(session: session));
    await tester.pumpAndSettle();
    if (openSignIn && find.byType(WelcomeLayout).evaluate().isNotEmpty) {
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
    }

    return session;
  }

  Finder field(String label) =>
      find.descendant(of: find.widgetWithText(LabeledField, label), matching: find.byType(TextFormField));

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label).last);
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, String password) async {
    await tester.enterText(field('Email'), email);
    await tester.enterText(find.byType(TextFormField).last, password);
  }

  Future<void> openSettings(WidgetTester tester) => tap(tester, 'Settings');

  testWidgets('a new user signs up, enters the code and lands in the library', (tester) async {
    await pumpApp(tester);
    await tap(tester, 'Create an account');
    await fill(tester, password);
    await tap(tester, 'Create account');
    expect(find.text('Enter the code'), findsOneWidget);

    await tester.enterText(field('Code'), '000000');
    await tap(tester, 'Continue');
    expect(
      find.text('The code is wrong or has expired. Check the newest email, or send a new code.'),
      findsOneWidget,
    );

    await tester.enterText(field('Code'), FakeServer.code);
    await tap(tester, 'Continue');
    expect(find.text('Your library is empty'), findsOneWidget);
  });

  testWidgets('signing in before entering the code continues signup', (tester) async {
    await pumpApp(tester);
    await tap(tester, 'Create an account');
    await fill(tester, password);
    await tap(tester, 'Create account');
    await tap(tester, 'Back to sign in');
    await fill(tester, password);
    await tap(tester, 'Sign in');

    expect(find.text('Enter the code'), findsOneWidget);
  });

  testWidgets('a forgotten password can be replaced', (tester) async {
    server.addUser(email, 'the old password');
    final session = await pumpApp(tester);
    await tap(tester, 'Forgot password?');
    await fill(tester, password);
    await tap(tester, 'Send code');
    await tap(tester, 'Send a new code');
    expect(find.text('New code sent'), findsOneWidget);
    await tester.enterText(field('Code'), FakeServer.code);
    await tap(tester, 'Continue');

    expect(session.value, isA<SignedIn>());
  });

  testWidgets('going back follows the steps that were opened', (tester) async {
    await pumpApp(tester, openSignIn: false);
    await tap(tester, 'Create an account');
    await fill(tester, password);
    await tap(tester, 'Create account');
    expect(find.text('Enter the code'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Create an account'), findsOneWidget);
    expect(find.text(email), findsOneWidget);

    await tap(tester, 'Back to sign in');
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Create an account'), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeLayout), findsOneWidget);
  });

  testWidgets('going back while the code is requested does not jump forward', (tester) async {
    await pumpApp(tester, openSignIn: false);
    await tap(tester, 'Create an account');
    await fill(tester, password);
    final gate = server.pause();
    await tester.tap(find.text('Create account'));
    await tester.pump();
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    gate.complete();
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeLayout), findsOneWidget);
  });

  testWidgets('the code field takes a pasted code with spaces and nothing but digits', (tester) async {
    await pumpApp(tester);
    await tap(tester, 'Create an account');
    await fill(tester, password);
    await tap(tester, 'Create account');
    await tap(tester, 'Continue');
    expect(find.text('Enter the 6 digits from the email'), findsOneWidget);

    await tester.enterText(field('Code'), ' 123 456 7');
    await tester.pump();
    for (final digit in FakeServer.code.split('')) {
      expect(find.text(digit), findsOneWidget);
    }
    expect(find.text('Enter the code'), findsOneWidget);
    await tap(tester, 'Continue');
    expect(find.text('Your library is empty'), findsOneWidget);
  });

  testWidgets('works with the keyboard alone', (tester) async {
    server.addUser(email, password);
    final session = await pumpApp(tester);
    tester.testTextInput.enterText(email);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    tester.testTextInput.enterText('a typo');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('The email or password is wrong.'), findsOneWidget);

    tester.testTextInput.enterText(password);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(session.value, isA<SignedIn>());
  });

  testWidgets('invalid input is explained on the field and never sent', (tester) async {
    await pumpApp(tester);
    await tap(tester, 'Create an account');
    await tester.enterText(field('Email'), 'nope');
    await tester.enterText(field('Password'), 'short');
    await tap(tester, 'Create account');

    expect(find.text('Enter an email address'), findsOneWidget);
    expect(find.text('Use at least 8 characters'), findsOneWidget);
    expect(server.requests, isEmpty);
  });

  testWidgets('errors are shown and can be retried', (tester) async {
    server
      ..addUser(email, password)
      ..offline = true;
    final session = await pumpApp(tester);
    await fill(tester, password);
    await tap(tester, 'Sign in');
    expect(find.textContaining("Can't reach the server"), findsOneWidget);

    server.offline = false;
    await tap(tester, 'Sign in');
    expect(session.value, isA<SignedIn>());
  });

  testWidgets('closed signup is explained', (tester) async {
    server.signupOpen = false;
    await pumpApp(tester);
    await tap(tester, 'Create an account');
    await fill(tester, password);
    await tap(tester, 'Create account');

    expect(find.text('New accounts are closed right now.'), findsOneWidget);
  });

  testWidgets('the button ignores a second press while working', (tester) async {
    server.addUser(email, password);
    final gate = server.pause();
    await pumpApp(tester);
    await fill(tester, password);
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(tester.widget<ButtonStyleButton>(find.bySubtype<FilledButton>()).onPressed, isNull);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    gate.complete();
    await tester.pumpAndSettle();

    expect(server.requests.where((path) => path == '/auth/sign-in/email'), hasLength(1));
  });

  testWidgets('the password can be shown and hidden', (tester) async {
    await pumpApp(tester);
    bool isHidden() => tester.widget<EditableText>(find.byType(EditableText).last).obscureText;
    expect(isHidden(), isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(isHidden(), isFalse);
    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(isHidden(), isTrue);
  });

  testWidgets('an expired session keeps the email and explains itself', (tester) async {
    server.addUser(email, password);
    final session = await pumpApp(tester);
    await session.signIn(email, password);
    await tester.pumpAndSettle();
    server.expireSessions();
    await expectLater(session.auth.signOut(), throwsA(isA<ApiException>()));
    await tester.pumpAndSettle();

    expect(find.text('Sign in again'), findsOneWidget);
    expect(find.text(email), findsOneWidget);
  });

  testWidgets('signing out warns only when changes have not synced', (tester) async {
    server.addUser(email, password);
    final session = await pumpApp(tester);
    await session.signIn(email, password);
    await tester.pumpAndSettle();
    await (session.value as SignedIn).library.addToLibrary((
      sourceId: 'komiku',
      mangaKey: 'x',
      title: 'X',
      coverUrl: null,
    ));
    server.offline = true;
    await openSettings(tester);
    await tap(tester, 'Sign out');
    expect(find.textContaining('1 change has not synced yet'), findsOneWidget);
    await tap(tester, 'Cancel');
    expect(session.value, isA<SignedIn>());

    await tap(tester, 'Sign out');
    await tap(tester, 'Sign out');
    expect(find.byType(WelcomeLayout), findsOneWidget);
  });

  testWidgets('deleting the account needs the password', (tester) async {
    server.addUser(email, password);
    final session = await pumpApp(tester);
    await session.signIn(email, password);
    await tester.pumpAndSettle();
    await openSettings(tester);
    await tap(tester, 'Delete account');
    await tester.enterText(field('Password'), 'wrong');
    await tap(tester, 'Delete account');
    expect(find.text('The password is wrong.'), findsOneWidget);
    expect(server.hasUser(email), isTrue);

    await tester.enterText(field('Password'), password);
    await tap(tester, 'Delete account');
    expect(find.byType(SheetPanel), findsNothing);
    expect(find.byType(WelcomeLayout), findsOneWidget);
    expect(server.hasUser(email), isFalse);
  });

  testWidgets('the privacy page opens in the browser, or shows its address', (tester) async {
    server.addUser(email, password);
    final session = await pumpApp(tester);
    await session.signIn(email, password);
    await tester.pumpAndSettle();
    await openSettings(tester);

    var opens = true;
    final opened = <Object?>[];
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      opened.add((call.arguments as Map<Object?, Object?>)['url']);
      return opens;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    await tap(tester, 'Privacy, terms and contact');
    expect(opened, ['https://holloww-api.lxuu.dev/privacy']);
    expect(find.byType(SnackBar), findsNothing);

    opens = false;
    await tap(tester, 'Privacy, terms and contact');
    expect(find.textContaining('Go to https://holloww-api.lxuu.dev/privacy'), findsOneWidget);
  });

  testWidgets('a missing keyring is explained and can be retried', (tester) async {
    await pumpApp(tester, secrets: MissingKeyring());

    expect(find.textContaining('KDE Wallet'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('forms fit a small screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester);
    await tap(tester, 'Create an account');

    expect(tester.takeException(), isNull);
  });
}
