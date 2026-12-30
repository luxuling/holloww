import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  // The default test font is much wider than ours, so layouts would overflow only in tests.
  TestWidgetsFlutterBinding.ensureInitialized();
  final font = FontLoader('Figtree');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    font.addFont(rootBundle.load('assets/fonts/Figtree-$weight.ttf'));
  }
  await font.load();

  await testMain();
}
