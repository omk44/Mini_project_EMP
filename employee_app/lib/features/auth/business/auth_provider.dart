import 'package:flutter/foundation.dart';

import 'package:employee_app/features/auth/business/auth_service.dart';
import 'package:employee_app/features/auth/data/models/auth_response.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service);

  final AuthService _service;

  AuthResponse? session;
  String? errorMessage;
  bool isInitializing = true;
  bool isBusy = false;

  Future<void> restoreSession() async {
    errorMessage = null;
    try {
      session = await _service.restoreSession();
    } catch (error) {
      errorMessage = 'Could not restore the saved login: $error';
    } finally {
      isInitializing = false;
      notifyListeners();
    }
  }

  Future<void> login({required String email, required String password}) async {
    errorMessage = null;
    isBusy = true;
    notifyListeners();

    try {
      session = await _service.login(email: email, password: password);
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    isBusy = true;
    notifyListeners();

    try {
      await _service.logout();
      session = null;
      errorMessage = null;
    } catch (error) {
      errorMessage = 'Could not clear the saved login: $error';
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> handleUnauthorized() async {
    session = null;
    errorMessage = 'Your session expired. Please sign in again.';
    notifyListeners();

    try {
      await _service.logout();
    } catch (error) {
      errorMessage =
          'Your session expired, but the saved login could not be cleared: $error';
      notifyListeners();
    }
  }
}
