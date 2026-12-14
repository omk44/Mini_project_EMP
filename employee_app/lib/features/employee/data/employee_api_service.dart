import 'dart:convert';

import 'package:employee_app/core/constants/api_endpoints.dart';
import 'package:employee_app/core/network/api_client.dart';
import 'package:employee_app/core/network/api_exception.dart';
import 'package:employee_app/core/utils/date_only.dart';
import 'package:employee_app/features/employee/data/models/employee.dart';
import 'package:employee_app/features/employee/data/models/employee_input.dart';

class EmployeeApiService {
  EmployeeApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Employee>> getAll() async {
    final response = await _apiClient.get(ApiEndpoints.employees);
    _ensureStatus(response.statusCode, 200, response.body);

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const FormatException('Expected an employee list from the API.');
    }

    return decoded
        .map(
          (item) => Employee.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
  }

  Future<Employee?> getById(String id) async {
    final response = await _apiClient.get(
      '${ApiEndpoints.employees}/${Uri.encodeComponent(id)}',
    );
    if (response.statusCode == 404) {
      return null;
    }
    _ensureStatus(response.statusCode, 200, response.body);

    return Employee.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  Future<Employee> create(EmployeeInput input) async {
    final response = await _apiClient.postJson(
      ApiEndpoints.employees,
      jsonEncode({
        if (input.id != null) 'id': input.id,
        'fullName': input.fullName.trim(),
        'email': input.email.trim().toLowerCase(),
        'mobileNumber': input.mobileNumber.trim(),
        'department': input.department.trim(),
        'designation': input.designation.trim(),
        'joiningDate': formatDateOnly(input.joiningDate),
        'isActive': input.isActive,
        'password': input.initialPassword,
      }),
    );
    _ensureStatus(response.statusCode, 201, response.body);

    return Employee.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  Future<void> update(Employee employee) async {
    final response = await _apiClient.putJson(
      '${ApiEndpoints.employees}/${Uri.encodeComponent(employee.id)}',
      jsonEncode(employee.toUpdateJson()),
    );
    _ensureStatus(response.statusCode, 204, response.body);
  }

  Future<Employee> updateMyProfile(Employee employee) async {
    final response = await _apiClient.putJson(
      ApiEndpoints.employeeProfile,
      jsonEncode(employee.toProfileUpdateJson()),
    );
    if (response.statusCode == 204) {
      return employee;
    }
    _ensureStatus(response.statusCode, 200, response.body);

    return Employee.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  Future<void> delete(String id) async {
    final response = await _apiClient.delete(
      '${ApiEndpoints.employees}/${Uri.encodeComponent(id)}',
    );
    _ensureStatus(response.statusCode, 204, response.body);
  }

  Future<Employee> getMyProfile() async {
    final response = await _apiClient.get(ApiEndpoints.employeeProfile);
    _ensureStatus(response.statusCode, 200, response.body);
    return Employee.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  void _ensureStatus(int actual, int expected, String body) {
    if (actual == expected) {
      return;
    }

    throw ApiException.fromResponse(statusCode: actual, body: body);
  }
}
