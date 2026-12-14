import 'dart:convert';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/employee.dart';

class EmployeeApiDataSource {
  EmployeeApiDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Employee>> getAll() async {
    final response = await _apiClient.get('employees');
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
      'employees/${Uri.encodeComponent(id)}',
    );
    if (response.statusCode == 404) {
      return null;
    }
    _ensureStatus(response.statusCode, 200, response.body);

    return Employee.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  Future<Employee> create(Employee employee) async {
    final response = await _apiClient.postJson(
      'employees',
      jsonEncode(employee.toJson()),
    );
    _ensureStatus(response.statusCode, 201, response.body);

    return Employee.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  Future<void> update(Employee employee) async {
    final response = await _apiClient.putJson(
      'employees/${Uri.encodeComponent(employee.id)}',
      jsonEncode(employee.toJson()),
    );
    _ensureStatus(response.statusCode, 204, response.body);
  }

  Future<void> delete(String id) async {
    final response = await _apiClient.delete(
      'employees/${Uri.encodeComponent(id)}',
    );
    _ensureStatus(response.statusCode, 204, response.body);
  }

  void _ensureStatus(int actual, int expected, String body) {
    if (actual == expected) {
      return;
    }

    var message = 'Request failed with status $actual.';
    if (body.isNotEmpty) {
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic>) {
          final detail = decoded['detail'];
          final title = decoded['title'];
          if (detail is String && detail.isNotEmpty) {
            message = detail;
          } else if (title is String && title.isNotEmpty) {
            message = title;
          }
        }
      } on FormatException {
        message = body;
      }
    }

    throw ApiException(statusCode: actual, message: message);
  }
}
