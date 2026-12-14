
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/employee.dart';

class EmployeeService {
  final String baseUrl =
      'http://localhost:5000/api/employees';

  final headers = {
    'Content-Type': 'application/json',
  };

  // GET - Fetch all employees
  Future<List<Employee>> getEmployees() async {
    await Future.delayed(Duration(seconds: 2));

    final response = await http
        .get(Uri.parse(baseUrl))
        .timeout(Duration(seconds: 10));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List;

      return data
          .map((e) => Employee.fromJson(e))
          .toList();
    }

    throw Exception('Failed to fetch employees');
  }

  // GET - Fetch single employee
  Future<Employee> getEmployee(int id) async {
    final response = await http
        .get(Uri.parse('$baseUrl/$id'))
        .timeout(Duration(seconds: 10));

    if (response.statusCode == 200) {
      return Employee.fromJson(
        jsonDecode(response.body),
      );
    }

    throw Exception('Employee not found');
  }

  // POST - Create employee
  Future<void> addEmployee(Employee employee) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: headers,
      body: jsonEncode(employee.toJson()),
    ).timeout(Duration(seconds: 10));

    if (response.statusCode != 201) {
      throw Exception('Failed to create employee');
    }
  }

  // PUT - Update employee
  Future<void> updateEmployee(Employee employee) async {
    final response = await http.put(
      Uri.parse('$baseUrl/${employee.id}'),
      headers: headers,
      body: jsonEncode(employee.toJson()),
    ).timeout(Duration(seconds: 10));

    if (response.statusCode != 204) {
      throw Exception('Failed to update employee');
    }
  }

  // DELETE - Delete employee
  Future<void> deleteEmployee(int id) async {
    final response = await http
        .delete(Uri.parse('$baseUrl/$id'))
        .timeout(Duration(seconds: 10));

    if (response.statusCode != 204) {
      throw Exception('Failed to delete employee');
    }
  }
}
