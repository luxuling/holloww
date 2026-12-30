import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

typedef _Version = (int major, int minor, int patch);

class UpdateService extends ValueNotifier<String?> {
  UpdateService(this._http, this.currentVersion) : super(null);

  static final _latestRelease = Uri.parse('https://api.github.com/repos/luxuling/holloww/releases/latest');
  static const _timeout = Duration(seconds: 10);

  final http.Client _http;
  // Empty in builds that are not releases.
  final String currentVersion;
  bool _checked = false;

  static Uri releasePage(String version) =>
      Uri.parse('https://github.com/luxuling/holloww/releases/tag/v$version');

  Future<void> check() async {
    final current = _parse(currentVersion);
    if (_checked || current == null) return;
    _checked = true;

    try {
      final response = await _http.get(_latestRelease).timeout(_timeout);
      if (response.statusCode != 200) return;

      final latest = _readVersion(response.body);
      if (latest != null && _isNewer(latest, current)) value = '${latest.$1}.${latest.$2}.${latest.$3}';
    } on Exception {
      // NOTE: an update check that fails is not the reader's problem. The next start tries again.
      return;
    }
  }

  void dismiss() => value = null;

  static _Version? _readVersion(String body) => switch (jsonDecode(body)) {
    {'tag_name': final String tag} when tag.startsWith('v') => _parse(tag.substring(1)),
    _ => null,
  };

  static _Version? _parse(String version) {
    final match = RegExp(r'^(\d{1,6})\.(\d{1,6})\.(\d{1,6})$').firstMatch(version);
    if (match == null) return null;

    return (int.parse(match[1]!), int.parse(match[2]!), int.parse(match[3]!));
  }

  static bool _isNewer(_Version a, _Version b) {
    if (a.$1 != b.$1) return a.$1 > b.$1;
    if (a.$2 != b.$2) return a.$2 > b.$2;

    return a.$3 > b.$3;
  }
}
