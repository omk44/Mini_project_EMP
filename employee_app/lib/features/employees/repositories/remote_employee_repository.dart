import '../data_sources/employee_api_data_source.dart';
import '../models/employee.dart';
import 'employee_repository.dart';

class RemoteEmployeeRepository implements EmployeeRepository {
  RemoteEmployeeRepository(this._remoteDataSource);

  final EmployeeApiDataSource _remoteDataSource;

  @override
  Future<List<Employee>> getAll() => _remoteDataSource.getAll();

  @override
  Future<Employee> getMyProfile() => _remoteDataSource.getMyProfile();

  @override
  Future<Employee?> getById(String id) => _remoteDataSource.getById(id);

  @override
  Future<Employee> create(Employee employee) =>
      _remoteDataSource.create(employee);

  @override
  Future<void> update(Employee employee) => _remoteDataSource.update(employee);

  @override
  Future<void> delete(String id) => _remoteDataSource.delete(id);
}
