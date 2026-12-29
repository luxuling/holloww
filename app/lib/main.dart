import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import 'app.dart';
import 'database/user_database_files.dart';
import 'services/api_client.dart';
import 'services/session_controller.dart';
import 'services/session_storage.dart';

const _apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://localhost:8787');

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final session = SessionController(
    api: ApiClient(http.Client(), Uri.parse(_apiUrl)),
    databases: const UserDatabaseFiles(),
    storage: SessionStorage(),
  )..restore();

  runApp(HollowwApp(session: session));
}
