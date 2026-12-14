import '../models/auth_session.dart';
import '../repositories/auth_repository.dart';
import '../repositories/auth_session_store.dart';

class AuthService {
  AuthService(this._repository, this._sessionStore);

  final AuthRepository _repository;
  final AuthSessionStore _sessionStore;

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      throw ArgumentError('Email and password are required.');
    }

    final session = await _repository.login(
      email: email.trim().toLowerCase(),
      password: password,
    );
    if (session.isExpired) {
      throw StateError('The API returned an expired login session.');
    }

    await _sessionStore.saveSession(session);
    return session;
  }

  Future<AuthSession?> restoreSession() async {
    final session = await _sessionStore.readSession();
    if (session == null) {
      return null;
    }
    if (!session.isExpired) {
      return session;
    }

    await _sessionStore.clearSession();
    return null;
  }

  Future<void> logout() => _sessionStore.clearSession();
}
