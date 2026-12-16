import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:employee_app/features/auth/data/models/auth_response.dart';

//here 4 typeof storage op
abstract interface class TokenStorage {
  Future<AuthResponse?> readSession();

  Future<String?> readAccessToken();

  Future<void> saveSession(AuthResponse session);

  Future<void> clearSession();
}

//why interface?
//interface allows the rest of your application to use
// storage without depending on a particular storage implementation
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  //constructor-based dependency injection with a default implementation.
  static const _storageKey = 'employee_management.auth_session';
  //Read the previously saved JSON string.
  final FlutterSecureStorage _storage;
  //reverese of save session, read the saved JSON string and convert it back to
  // an AuthResponse object.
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
  Future<String?> readAccessToken() async {
    final session = await readSession();

    if (session == null) {
      return null;
    }

    return session.accessToken;
  }

  //authresponse will return dart object of authresponse class and access token
  // will be extracted from it and returned as string.
  @override
  Future<void> saveSession(AuthResponse session) async {
    final sessionMap = session.toJson();

    final sessionString = jsonEncode(sessionMap);

    await _storage.write(key: _storageKey, value: sessionString);
  }

  @override
  Future<void> clearSession() => _storage.delete(key: _storageKey);
}
