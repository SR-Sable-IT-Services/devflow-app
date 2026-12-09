import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/config.dart';
import '../../core/storage/token_store.dart';
import 'auth_models.dart';

class AuthRepository {
  AuthRepository(this._api, this._tokens);
  final ApiClient _api;
  final TokenStore _tokens;

  Future<AuthUser> login(String email, String password) async {
    final d = await _api.post(
      '/auth/login',
      body: {'email': email.trim(), 'password': password},
    );
    return _saveSession(d as Map<String, dynamic>);
  }

  /// Register does not return tokens: log in right after.
  Future<AuthUser> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    await _api.post(
      '/auth/register',
      body: {
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'email': email.trim(),
        'password': password,
      },
    );
    return login(email, password);
  }

  Future<void> forgotPassword(String email) =>
      _api.post('/auth/forgot-password', body: {'email': email.trim()});

  Future<void> resetPassword(String token, String newPassword) => _api.post(
    '/auth/reset-password',
    body: {'token': token, 'newPassword': newPassword},
  );

  /// Needs backend B5 (`POST /auth/oauth/google`).
  Future<AuthUser> signInWithGoogle() async {
    final g = GoogleSignIn.instance;
    await g.initialize(serverClientId: AppConfig.googleServerClientId);
    final account = await g.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw ApiException(
        'Google sign-in failed.',
        kind: ApiErrorKind.googleSignIn,
      );
    }
    final d = await _api.post('/auth/oauth/google', body: {'idToken': idToken});
    return _saveSession(d as Map<String, dynamic>);
  }

  /// Needs backend B5 (`POST /auth/oauth/apple`). Apple requires this on iOS
  /// whenever another social sign-in is offered.
  Future<AuthUser> signInWithApple() async {
    final c = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
    );
    final token = c.identityToken;
    if (token == null) {
      throw ApiException(
        'Apple sign-in failed.',
        kind: ApiErrorKind.appleSignIn,
      );
    }
    final name = '${c.givenName ?? ''} ${c.familyName ?? ''}'.trim();
    final d = await _api.post(
      '/auth/oauth/apple',
      body: {'identityToken': token, if (name.isNotEmpty) 'fullName': name},
    );
    return _saveSession(d as Map<String, dynamic>);
  }

  static bool get appleSignInAvailable =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  Future<AuthUser?> restore() async {
    if (await _tokens.read() == null) return null;
    try {
      final d = await _api.get('/users/me');
      return AuthUser.fromJson(d as Map<String, dynamic>);
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _tokens.clear();
        return null;
      }
      rethrow; // offline etc: keep tokens, let the caller decide
    }
  }

  /// Needs backend B1 (`DELETE /users/me`). Not available yet on the server;
  /// the call surfaces the server's error until it ships.
  Future<void> deleteAccount({String? password}) async {
    await _api.delete(
      '/users/me',
      body: {if (password != null && password.isNotEmpty) 'password': password},
    );
    await _tokens.clear();
  }

  Future<void> logout() async {
    final t = await _tokens.read();
    try {
      if (t != null) {
        await _api.post('/auth/logout', body: {'refreshToken': t.refresh});
      }
    } on ApiException {
      // best effort: always clear local state
    }
    await _tokens.clear();
  }

  Future<AuthUser> _saveSession(Map<String, dynamic> d) async {
    await _tokens.write(
      Tokens(d['accessToken'] as String, d['refreshToken'] as String),
    );
    return AuthUser.fromJson(d);
  }
}
