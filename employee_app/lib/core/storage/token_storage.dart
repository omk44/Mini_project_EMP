import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:employee_app/features/auth/data/models/auth_response.dart';

abstract interface class TokenStorage {
  Future<AuthResponse?> readSession();

  Future<String?> readAccessToken();

  Future<void> saveSession(AuthResponse session);

  Future<void> clearSession();
}

class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _storageKey = 'employee_management.auth_session';

  final FlutterSecureStorage _storage;

  @override
  Future<AuthResponse?> readSession() async {
    final value = await _storage.read(key: _storageKey);
    if (value == null) {
      return null;
    }

    final decoded = jsonDecode(value);
    if (decoded is! Map) {
      throw const FormatException('The saved login session is invalid.');
    }

    return AuthResponse.fromJson(Map<String, dynamic>.from(decoded));
  }

  @override
  Future<String?> readAccessToken() async => (await readSession())?.accessToken;

  @override
  Future<void> saveSession(AuthResponse session) =>
      _storage.write(key: _storageKey, value: jsonEncode(session.toJson()));

  @override
  Future<void> clearSession() => _storage.delete(key: _storageKey);
}
