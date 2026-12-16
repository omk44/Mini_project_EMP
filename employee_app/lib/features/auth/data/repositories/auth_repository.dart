import 'package:employee_app/features/auth/data/models/auth_response.dart';

abstract interface class AuthRepository {
  Future<AuthResponse?> refresh(String token);
  Future<void> logout(String token);
  Future<AuthResponse> login({required String email, required String password});
}
