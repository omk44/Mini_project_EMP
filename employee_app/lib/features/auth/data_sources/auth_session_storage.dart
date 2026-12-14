import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/auth_session.dart';
import '../repositories/auth_session_store.dart';

class AuthSessionStorage implements AuthSessionStore {
  AuthSessionStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _storageKey = 'employee_management.auth_session';

  final FlutterSecureStorage _storage;

  @override
  Future<AuthSession?> readSession() async {
    final value = await _storage.read(key: _storageKey);
    if (value == null) {
      return null;
    }

    final decoded = jsonDecode(value);
    if (decoded is! Map) {
      throw const FormatException('The saved login session is invalid.');
    }

    return AuthSession.fromJson(Map<String, dynamic>.from(decoded));
  }

  @override
  Future<String?> readAccessToken() async => (await readSession())?.accessToken;

  @override
  Future<void> saveSession(AuthSession session) =>
      _storage.write(key: _storageKey, value: jsonEncode(session.toJson()));

  @override
  Future<void> clearSession() => _storage.delete(key: _storageKey);
}
