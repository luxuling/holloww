import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import 'app.dart';
import 'database/user_database_files.dart';
import 'services/api_client.dart';
import 'services/session_controller.dart';
import 'services/session_storage.dart';
import 'services/update_service.dart';

const _apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://localhost:8787');

// Only release builds have a version, so other builds never look for updates.
const _appVersion = String.fromEnvironment('APP_VERSION');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Figtree'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });

  final session = SessionController(
    api: ApiClient(http.Client(), Uri.parse(_apiUrl)),
    databases: const UserDatabaseFiles(),
    storage: SessionStorage(),
  )..restore();

  runApp(HollowwApp(session: session, updates: UpdateService(http.Client(), _appVersion)));
}
