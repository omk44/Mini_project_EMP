import '../data_sources/auth_api_data_source.dart';
import '../models/auth_session.dart';
import 'auth_repository.dart';

class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository(this._dataSource);

  final AuthApiDataSource _dataSource;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) => _dataSource.login(email: email, password: password);
}
