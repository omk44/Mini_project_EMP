import 'package:employee_app/features/employee/data/models/employee.dart';
import 'package:employee_app/features/employee/data/models/employee_input.dart';

abstract interface class EmployeeRepository {
  Future<List<Employee>> getAll();

  Future<Employee> getMyProfile();

  Future<Employee?> getById(String id);

  Future<Employee> create(EmployeeInput input);

  Future<void> update(Employee employee);

  Future<void> delete(String id);

  Future<Employee> updateMyProfile(EmployeeProfileInput input);
}
