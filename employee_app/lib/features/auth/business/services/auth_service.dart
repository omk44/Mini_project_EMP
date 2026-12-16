import 'package:employee_app/core/utils/app_error.dart';
import 'package:employee_app/core/network/api_exception.dart';
import 'package:employee_app/core/storage/token_storage.dart';
import 'package:employee_app/features/auth/data/models/auth_response.dart';
import 'package:employee_app/features/auth/data/repositories/auth_repository.dart';

//Checks expiry and selected account type,Validates input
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
      await _revoke(session);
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

    try {
      final renewed = await renew(session);
      if (renewed == null) await _tokenStorage.clearSession();
      return renewed;
    } catch (error) {
      // Keep cached data available during an outage. Protected calls still
      // require the server to accept the access token or a later renewal.
      if (session.canRefresh &&
          (AppError.isNetworkFailure(error) ||
              (error is ApiException && error.statusCode >= 500))) {
        return session;
      }
      rethrow;
    }
  }

  Future<AuthResponse?> renew(AuthResponse session) async {
    if (!session.canRefresh) return null;
    final renewed = await _repository.refresh(session.refreshToken!);
    if (renewed == null) return null;
    if (renewed.user.userId != session.user.userId ||
        renewed.user.accountType != session.user.accountType ||
        renewed.isExpired ||
        !renewed.canRefresh) {
      throw const FormatException('Invalid renewed session.');
    }
    await _tokenStorage.saveSession(renewed);
    return renewed;
  }

  Future<void> logout() async {
    final session = await _tokenStorage.readSession();
    await _tokenStorage.clearSession();
    if (session != null) await _revoke(session);
  }

  Future<void> _revoke(AuthResponse session) async {
    if (!session.canRefresh) return;
    try {
      await _repository.logout(session.refreshToken!);
    } catch (error, stackTrace) {
      // Offline logout still removes the local credentials.
      AppError.logDebug('Revoke server session', error, stackTrace);
    }
  }

  Future<void> clearSession() => _tokenStorage.clearSession();
}
