import 'dart:convert';

import 'api_client.dart';

typedef Session = ({String token, String userId, String email});

class AuthService {
  const AuthService(this._api);

  final ApiClient _api;

  Future<void> signUp(String email, String password) => _api.post('/auth/sign-up/email', {
    'email': email,
    'password': password,
    'name': email.split('@').first,
  });

  Future<void> sendCode(String email) =>
      _api.post('/auth/email-otp/request-password-reset', {'email': email});

  Future<void> setPassword(String email, String code, String password) =>
      _api.post('/auth/email-otp/reset-password', {'email': email, 'otp': code, 'password': password});

  Future<Session> signIn(String email, String password) async {
    final response = await _api.post('/auth/sign-in/email', {'email': email, 'password': password});

    // The token in the body is unsigned and the server does not accept it.
    final token = response.headers['set-auth-token'];
    if ((token, jsonDecode(response.body)) case (
      final String token,
      {'user': {'id': final String userId, 'email': final String email}},
    )) {
      return (token: token, userId: userId, email: email);
    }

    throw const FormatException('unexpected sign-in response');
  }

  Future<void> signOut() => _api.post('/auth/sign-out', {});

  Future<void> deleteAccount(String password) => _api.post('/auth/delete-user', {'password': password});
}
