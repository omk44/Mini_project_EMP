import '../models/auth_session.dart';

abstract interface class AuthSessionStore {
  Future<AuthSession?> readSession();

  Future<String?> readAccessToken();

  Future<void> saveSession(AuthSession session);

  Future<void> clearSession();
}
