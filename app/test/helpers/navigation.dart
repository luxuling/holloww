import 'package:flutter_test/flutter_test.dart';
import 'package:holloww/widgets/app_icon.dart';

// On a phone, a section that is not open shows only its icon.
Finder navigationIcon(String label) =>
    find.byWidgetPredicate((widget) => widget is AppIcon && widget.semanticLabel == label);
