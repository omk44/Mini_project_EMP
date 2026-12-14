import 'package:employee_app/features/auth/data/models/auth_response.dart';
import 'package:employee_app/features/auth/data/auth_api_service.dart';
import 'package:employee_app/features/auth/data/auth_repository.dart';

class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository(this._dataSource);

  final AuthApiService _dataSource;

  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) => _dataSource.login(email: email, password: password);
}
