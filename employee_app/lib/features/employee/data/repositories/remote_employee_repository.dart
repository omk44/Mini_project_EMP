import 'package:employee_app/features/employee/data/models/employee.dart';
import 'package:employee_app/features/employee/data/models/employee_input.dart';
import 'package:employee_app/features/employee/data/services/employee_api_service.dart';
import 'package:employee_app/features/employee/data/repositories/employee_repository.dart';

class RemoteEmployeeRepository implements EmployeeRepository {
  RemoteEmployeeRepository(this._apiService);

  final EmployeeApiService _apiService;

  @override
  Future<List<Employee>> getAll() => _apiService.getAll();

  @override
  Future<Employee> getMyProfile() => _apiService.getMyProfile();

  @override
  Future<Employee?> getById(String id) => _apiService.getById(id);

  @override
  Future<Employee> create(EmployeeInput input) => _apiService.create(input);

  @override
  Future<void> update(Employee employee) => _apiService.update(employee);

  @override
  Future<void> delete(String id) => _apiService.delete(id);

  @override
  Future<Employee> updateMyProfile(EmployeeProfileInput input) async {
    final employee = await _apiService.getMyProfile();
    final updatedEmployee = employee.copyWith(
      fullName: input.fullName.trim(),
      email: input.email.trim().toLowerCase(),
      mobileNumber: input.mobileNumber.trim(),
    );
    return _apiService.updateMyProfile(updatedEmployee);
  }
}
