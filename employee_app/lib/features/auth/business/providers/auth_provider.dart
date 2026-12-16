import 'package:flutter/foundation.dart';

import 'package:employee_app/core/utils/app_error.dart';
import 'package:employee_app/features/auth/business/services/auth_service.dart';
import 'package:employee_app/features/auth/data/models/auth_response.dart';

//Updates application state,Starts login operation
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service);

  final AuthService _service;

  AuthResponse? session;
  String? errorMessage;
  bool isInitializing = true;
  bool isBusy = false;
  Future<String?>? _refreshing;
  String? _previousAccessToken;
  bool _loggingOut = false;

  Future<String?> refreshAccessToken(String rejectedToken) async {
    final current = session;
    if (current == null || _loggingOut) return null;
    // A slower request may have used the token we just replaced.
    if (rejectedToken != current.accessToken) {
      return rejectedToken == _previousAccessToken ? current.accessToken : null;
    }
    return _refreshing ??= _renew(current)
        .whenComplete(() => _refreshing = null);
  }

  Future<String?> _renew(AuthResponse current) async {
    final renewed = await _service.renew(current);
    if (_loggingOut) return null;
    if (renewed == null) {
      await handleUnauthorized();
      return null;
    }
    _previousAccessToken = current.accessToken;
    session = renewed;
    notifyListeners();
    return renewed.accessToken;
  }

  Future<void> restoreSession() async {
    errorMessage = null;
    try {
      session = await _service.restoreSession();
    } catch (error, stackTrace) {
      AppError.logDebug('Restore saved login', error, stackTrace);
      errorMessage =
          'Could not restore the saved login. ${AppError.message(error)}';
    } finally {
      isInitializing = false;
      notifyListeners();
    }
  }

  Future<void> login({
    required String email,
    required String password,
    String? expectedAccountType,
  }) async {
    errorMessage = null;
    isBusy = true;
    notifyListeners();

    try {
      session = await _service.login(
        email: email,
        password: password,
        expectedAccountType: expectedAccountType,
      );
    } on UserFacingException catch (error) {
      errorMessage = error.message;
    } catch (error, stackTrace) {
      AppError.logDebug('Sign in', error, stackTrace);
      errorMessage = AppError.message(error);
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _loggingOut = true;
    _previousAccessToken = null;
    isBusy = true;
    notifyListeners();

    try {
      // A failed renewal must not prevent a local logout.
      await _refreshing?.catchError((Object _) => null);
      await _service.logout();
      session = null;
      errorMessage = null;
    } catch (error, stackTrace) {
      AppError.logDebug('Clear saved login', error, stackTrace);
      errorMessage =
          'Could not clear the saved login. ${AppError.message(error)}';
    } finally {
      _loggingOut = false;
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> handleUnauthorized() async {
    _previousAccessToken = null;
    session = null;
    errorMessage = 'Your session expired. Please sign in again.';
    notifyListeners();

    try {
      await _service.clearSession();
    } catch (error, stackTrace) {
      AppError.logDebug('Clear expired login', error, stackTrace);
      errorMessage =
          'Your session expired, but the saved login could not be cleared. '
          '${AppError.message(error)}';
      notifyListeners();
    }
  }
}
