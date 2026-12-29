import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.status, this.code);

  const ApiException.unreachable() : status = null, code = null;

  final int? status;
  final String? code;

  @override
  String toString() => 'ApiException(status: $status, code: $code)';
}

class ApiClient {
  ApiClient(this._http, this._baseUrl);

  static const _timeout = Duration(seconds: 20);

  final http.Client _http;
  final Uri _baseUrl;

  String? token;
  void Function()? onSessionExpired;

  Future<http.Response> get(String path) => _send(http.Request('GET', _baseUrl.resolve(path)));

  Future<http.Response> post(String path, Map<String, Object?> body) => _send(
    http.Request('POST', _baseUrl.resolve(path))
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode(body),
  );

  Future<http.Response> _send(http.Request request) async {
    final sentToken = token;
    if (sentToken != null) request.headers['Authorization'] = 'Bearer $sentToken';

    final response = await _receive(request);
    if (response.statusCode < 400) return response;

    if (response.statusCode == 401 && sentToken != null && sentToken == token) onSessionExpired?.call();

    throw ApiException(response.statusCode, _readErrorCode(response.body));
  }

  Future<http.Response> _receive(http.Request request) async {
    try {
      return await _http.send(request).then(http.Response.fromStream).timeout(_timeout);
    } on http.ClientException {
      throw const ApiException.unreachable();
    } on TimeoutException {
      throw const ApiException.unreachable();
    }
  }

  static String? _readErrorCode(String body) {
    try {
      return switch (jsonDecode(body)) {
        {'code': final String code} => code,
        {'error': final String error} => error,
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }
}
