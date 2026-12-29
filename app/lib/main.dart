import 'package:flutter/widgets.dart';

import 'app.dart';
import 'database/app_database.dart';
import 'services/library_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(HollowwApp(library: LibraryService(AppDatabase.onDevice())));
}
