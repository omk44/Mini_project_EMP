import '../models/employee.dart';

abstract interface class EmployeeRepository {
  Future<List<Employee>> getAll();

  Future<Employee> getMyProfile();

  Future<Employee?> getById(String id);

  Future<Employee> create(Employee employee);

  Future<void> update(Employee employee);

  Future<void> delete(String id);
}
