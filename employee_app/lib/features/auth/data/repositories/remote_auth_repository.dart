import 'package:employee_app/features/auth/data/models/auth_response.dart';
import 'package:employee_app/features/auth/data/services/auth_api_service.dart';
import 'package:employee_app/features/auth/data/repositories/auth_repository.dart';

class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository(this._dataSource);

  final AuthApiService _dataSource;

  @override
  Future<AuthResponse?> refresh(String token) => _dataSource.refresh(token);

  @override
  Future<void> logout(String token) => _dataSource.logout(token);

  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) => _dataSource.login(email: email, password: password);
}
