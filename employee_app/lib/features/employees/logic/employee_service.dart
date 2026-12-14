import 'package:uuid/uuid.dart';

import '../models/employee.dart';
import '../models/employee_input.dart';
import '../repositories/employee_repository.dart';

class EmployeeService {
  EmployeeService(this._repository, {Uuid? uuid}) : _uuid = uuid ?? Uuid();

  final EmployeeRepository _repository;
  final Uuid _uuid;

  Future<List<Employee>> getAll() => _repository.getAll();

  Future<Employee> getMyProfile() => _repository.getMyProfile();

  Future<Employee?> getById(String id) => _repository.getById(id);

  Future<Employee> create(EmployeeInput input) {
    _validate(input);

    return _repository.create(
      Employee(
        id: _uuid.v4(),
        fullName: input.fullName.trim(),
        email: input.email.trim().toLowerCase(),
        mobileNumber: input.mobileNumber.trim(),
        department: input.department.trim(),
        designation: input.designation.trim(),
        joiningDate: input.joiningDate,
        isActive: input.isActive,
      ),
    );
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

  void _validate(EmployeeInput input) {
    if (input.fullName.trim().isEmpty) {
      throw ArgumentError('Full name is required.');
    }
    if (!input.email.contains('@')) {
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
  }
}
