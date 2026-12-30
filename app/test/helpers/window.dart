import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';

void useWindow(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
