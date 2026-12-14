import 'package:flutter/foundation.dart';

import '../logic/employee_service.dart';
import '../models/employee.dart';

class EmployeeProfileController extends ChangeNotifier {
  EmployeeProfileController(this._service);

  final EmployeeService _service;

  Employee? employee;
  String? errorMessage;
  bool isLoading = true;

  Future<void> loadProfile() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      employee = await _service.getMyProfile();
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
