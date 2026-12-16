import 'package:employee_app/core/utils/validators.dart';
import 'package:employee_app/features/employee/data/models/employee.dart';
import 'package:employee_app/features/employee/data/models/employee_input.dart';
import 'package:employee_app/features/employee/data/repositories/employee_repository.dart';

class EmployeeService {
  EmployeeService(this._repository);

  final EmployeeRepository _repository;

  Future<List<Employee>> getAll() => _repository.getAll();

  Future<Employee> getMyProfile() => _repository.getMyProfile();

  Future<Employee?> getById(String id) => _repository.getById(id);

  Future<Employee> create(EmployeeInput input) {
    _validate(input, requirePassword: true);
    return _repository.create(input);
  }

  Future<Employee> update(Employee employee, EmployeeInput input) async {
    _validate(input);

    final updatedEmployee = employee.copyWith(
      fullName: input.fullName.trim(),
      email: input.email.trim().toLowerCase(),
      mobileNumber: input.mobileNumber.trim(),
      department: input.department.trim(),
      designation: input.designation.trim(),
      joiningDate: input.joiningDate,
      isActive: input.isActive,
    );
    await _repository.update(updatedEmployee);
    return updatedEmployee;
  }

  Future<void> delete(String id) => _repository.delete(id);

  Future<Employee> updateMyProfile(EmployeeProfileInput input) {
    if (input.fullName.trim().isEmpty) {
      throw ArgumentError('Full name is required.');
    }
    if (!_isValidEmail(input.email)) {
      throw ArgumentError('Enter a valid email address.');
    }
    if (input.mobileNumber.trim().isEmpty) {
      throw ArgumentError('Mobile number is required.');
    }

    return _repository.updateMyProfile(input);
  }

  void _validate(EmployeeInput input, {bool requirePassword = false}) {
    if (input.fullName.trim().isEmpty) {
      throw ArgumentError('Full name is required.');
    }
    if (!_isValidEmail(input.email)) {
      throw ArgumentError('Enter a valid email address.');
    }
    if (input.mobileNumber.trim().isEmpty) {
      throw ArgumentError('Mobile number is required.');
    }
    if (input.department.trim().isEmpty) {
      throw ArgumentError('Department is required.');
    }
    if (input.designation.trim().isEmpty) {
      throw ArgumentError('Designation is required.');
    }
    if (requirePassword &&
        (input.initialPassword == null || input.initialPassword!.length < 12)) {
      throw ArgumentError('Initial password must be at least 12 characters.');
    }
  }

  bool _isValidEmail(String email) => Validators.isValidEmail(email);
}
