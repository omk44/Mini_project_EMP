import 'package:employee_app/core/utils/app_error.dart';
import 'package:employee_app/core/storage/token_storage.dart';
import 'package:employee_app/features/auth/data/models/auth_response.dart';
import 'package:employee_app/features/auth/data/auth_repository.dart';

class AuthService {
  AuthService(this._repository, this._tokenStorage);

  final AuthRepository _repository;
  final TokenStorage _tokenStorage;

  Future<AuthResponse> login({
    required String email,
    required String password,
    String? expectedAccountType,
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
    if (expectedAccountType != null &&
        session.user.accountType != expectedAccountType) {
      final actualRole = session.user.isHr
          ? 'HR / Admin'
          : session.user.isEmployee
          ? 'Employee'
          : session.user.accountType;
      throw UserFacingException(
        'This account is registered as $actualRole. Select the matching option and try again.',
      );
    }

    await _tokenStorage.saveSession(session);
    return session;
  }

  Future<AuthResponse?> restoreSession() async {
    final session = await _tokenStorage.readSession();
    if (session == null) {
      return null;
    }
    if (!session.isExpired) {
      return session;
    }

    await _tokenStorage.clearSession();
    return null;
  }

  Future<void> logout() => _tokenStorage.clearSession();
}
