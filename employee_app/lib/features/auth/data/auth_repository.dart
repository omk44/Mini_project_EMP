import 'package:employee_app/features/auth/data/models/auth_response.dart';

abstract interface class AuthRepository {
  Future<AuthResponse> login({required String email, required String password});
}
