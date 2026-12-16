// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:employee_app/features/employee/data/repositories/employee_repository.dart';
import 'package:employee_app/features/employee/business/services/employee_service.dart';
import 'package:employee_app/features/employee/data/models/employee.dart';
import 'package:employee_app/features/employee/data/models/employee_input.dart';
import 'package:employee_app/features/employee/ui/employee_list_screen.dart';

class FakeEmployeeRepository implements EmployeeRepository {
  FakeEmployeeRepository(this.employee);

  final Employee employee;

  @override
  Future<List<Employee>> getAll() async => [employee];

  @override
  Future<Employee> getMyProfile() async => employee;

  @override
  Future<Employee?> getById(String id) async =>
      id == employee.id ? employee : null;

  @override
  Future<Employee> create(EmployeeInput input) async => employee;

  @override
  Future<void> update(Employee value) async {}

  @override
  Future<Employee> updateMyProfile(EmployeeProfileInput input) async =>
      employee;

  @override
  Future<void> delete(String id) async {}
}

void main() {
  final employee = Employee(
    id: '00000000-0000-4000-8000-000000000001',
    createdByHRId: '00000000-0000-4000-8000-000000000010',
    fullName: 'Taylor Reed',
    email: 'taylor@example.test',
    mobileNumber: '0000000000',
    department: 'Engineering',
    designation: 'Software Engineer',
    joiningDate: DateTime(2024, 1, 15),
    isActive: true,
  );

  test('employee JSON uses API field names and a date-only format', () {
    final json = employee.toJson();

    expect(json['fullName'], 'Taylor Reed');
    expect(json['mobileNumber'], '0000000000');
    expect(json['joiningDate'], '2024-01-15');
    expect(Employee.fromJson(json).id, employee.id);
  });

  testWidgets('shows employees returned by the repository', (tester) async {
    final service = EmployeeService(FakeEmployeeRepository(employee));

    await tester.pumpWidget(
      MaterialApp(home: EmployeeListScreen(service: service)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Employee Management'), findsOneWidget);
    expect(find.text('Taylor Reed'), findsOneWidget);
    expect(
      find.textContaining('Software Engineer · Engineering'),
      findsOneWidget,
    );
  });
}
