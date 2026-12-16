import 'package:flutter/foundation.dart';

import 'package:employee_app/core/utils/app_error.dart';
import 'package:employee_app/features/employee/business/services/employee_service.dart';
import 'package:employee_app/features/employee/data/models/employee.dart';
import 'package:employee_app/features/employee/data/models/employee_input.dart';

class EmployeeProvider extends ChangeNotifier {
  EmployeeProvider(this._service);

  final EmployeeService _service;

  List<Employee> employees = const [];
  Employee? employeeProfile;
  bool isLoading = true;
  bool isSaving = false;
  String? errorMessage;

  Future<void> loadEmployeeProfile() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      employeeProfile = await _service.getMyProfile();
    } catch (error, stackTrace) {
      AppError.logDebug('Load employee profile', error, stackTrace);
      errorMessage = AppError.message(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateEmployeeProfile(EmployeeProfileInput input) =>
      _runMutation(() async {
        employeeProfile = await _service.updateMyProfile(input);
      });

  Future<void> loadEmployees() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      employees = await _service.getAll();
    } catch (error, stackTrace) {
      AppError.logDebug('Load employees', error, stackTrace);
      errorMessage = AppError.message(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<Employee?> getEmployee(String id) => _service.getById(id);

  Future<void> createEmployee(EmployeeInput input) {
    return _runMutation(() async {
      employees = [...employees, await _service.create(input)];
      _sortEmployees();
    });
  }

  Future<void> updateEmployee(Employee employee, EmployeeInput input) {
    return _runMutation(() async {
      final updated = await _service.update(employee, input);
      employees = employees
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
      _sortEmployees();
    });
  }

  Future<void> deleteEmployee(String id) {
    return _runMutation(() async {
      await _service.delete(id);
      employees = employees.where((employee) => employee.id != id).toList();
    });
  }

  Future<void> _runMutation(Future<void> Function() mutation) async {
    isSaving = true;
    errorMessage = null;
    notifyListeners();

    try {
      await mutation();
    } catch (error, stackTrace) {
      AppError.logDebug('Save employee changes', error, stackTrace);
      errorMessage = AppError.message(error);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  void _sortEmployees() {
    employees.sort(
      (first, second) =>
          first.fullName.toLowerCase().compareTo(second.fullName.toLowerCase()),
    );
  }
}
