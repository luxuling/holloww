import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/theme/app_icons.dart';
import 'package:holloww/theme/app_theme.dart';
import 'package:holloww/widgets/app_icon.dart';
import 'package:holloww/widgets/app_menu.dart';
import 'package:holloww/widgets/app_sheet.dart';
import 'package:holloww/widgets/sliver_folder.dart';
import 'package:holloww/widgets/round_icon_button.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child, {Size size = const Size(412, 800)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Scaffold(body: Center(child: child)),
      ),
    );
  }

  Widget confirmButton(ValueChanged<bool> onAnswer) => Builder(
    builder: (context) => FilledButton(
      onPressed: () async => onAnswer(
        await showConfirm(
          context,
          title: 'Remove it?',
          message: 'It leaves the list.',
          confirmLabel: 'Remove',
        ),
      ),
      child: const Text('Open'),
    ),
  );

  test('icon paths draw inside their grid', () {
    final bounds = parsePath(AppIcons.bookmark.single.$1).getBounds();
    expect(const Rect.fromLTRB(6, 2, 18, 21.5), bounds);
    expect(() => parsePath('M 1 1 Q 2 2 3 3'), throwsFormatException);
  });

  testWidgets('confirming is a sheet on phones and a dialog on wide windows', (tester) async {
    bool? answer;
    await pump(tester, confirmButton((value) => answer = value));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(answer, isTrue);

    await pump(tester, confirmButton((value) => answer = value), size: const Size(1280, 720));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(answer, isFalse);
  });

  testWidgets('confirming starts on the safe answer', (tester) async {
    bool? answer;
    await pump(tester, confirmButton((value) => answer = value), size: const Size(1280, 720));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(answer, isFalse);
  });

  testWidgets('a menu opens, marks the current choice and closes', (tester) async {
    final chosen = <String>[];
    await pump(
      tester,
      AppMenu(
        entries: [
          for (final label in ['One', 'Two'])
            (label: label, leading: null, isSelected: label == 'One', onSelected: () => chosen.add(label)),
        ],
        builder: (_, toggle) => RoundIconButton(icon: AppIcons.sort, tooltip: 'Sort', onPressed: toggle),
      ),
    );
    await tester.tap(find.byTooltip('Sort'));
    await tester.pumpAndSettle();
    expect(find.byType(AppIcon), findsNWidgets(2));

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('One'), findsNothing);

    await tester.tap(find.byTooltip('Sort'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();

    expect(chosen, ['Two']);
    expect(find.text('One'), findsNothing);
  });

  for (final size in const [Size(320, 568), Size(1280, 720)]) {
    testWidgets('folder tabs switch at ${size.width.round()} wide', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      var selected = 0;
      await pump(
        tester,
        StatefulBuilder(
          builder: (context, setState) => CustomScrollView(
            slivers: [
              SliverFolder(
                labels: ('Library', 'Favorites'),
                selected: selected,
                onSelected: (index) => setState(() => selected = index),
                slivers: [SliverToBoxAdapter(child: Text('Tab $selected'))],
              ),
            ],
          ),
        ),
        size: size,
      );
      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();
      expect(find.text('Tab 1'), findsOneWidget);
    });
  }
}
