// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:employee_app/features/auth/logic/auth_service.dart';
import 'package:employee_app/features/auth/models/auth_session.dart';
import 'package:employee_app/features/auth/presentation/auth_controller.dart';
import 'package:employee_app/features/auth/presentation/auth_gate.dart';
import 'package:employee_app/features/auth/repositories/auth_repository.dart';
import 'package:employee_app/features/auth/repositories/auth_session_store.dart';
import 'package:employee_app/features/employees/logic/employee_service.dart';
import 'package:employee_app/features/employees/models/employee.dart';
import 'package:employee_app/features/employees/repositories/employee_repository.dart';

void main() {
  final employee = Employee(
    id: '00000000-0000-4000-8000-000000000002',
    fullName: 'Amit Kumar',
    email: 'amit@example.test',
    mobileNumber: '0000000000',
    department: 'Engineering',
    designation: 'Software Engineer',
    joiningDate: DateTime(2024, 1, 15),
    isActive: true,
  );

  testWidgets('HR sessions open employee management', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: _createGate(
          _session(roles: const ['HR']),
          _FakeEmployeeRepository(employee),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Employee Management'), findsOneWidget);
    expect(find.text('Amit Kumar'), findsOneWidget);
    expect(find.byTooltip('Sign out'), findsOneWidget);
  });

  testWidgets('employee sessions show only the linked profile', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: _createGate(
          _session(roles: const ['Employee']),
          _FakeEmployeeRepository(employee),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Amit Kumar'), findsOneWidget);
    expect(find.byTooltip('Edit employee'), findsNothing);
    expect(find.byTooltip('Delete employee'), findsNothing);
  });

  testWidgets('successful login opens the account role screen', (tester) async {
    final session = _session(roles: const ['HR']);
    final controller = AuthController(
      AuthService(_FakeAuthRepository(session), _MemorySessionStore(null)),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(
          authController: controller,
          employeeService: EmployeeService(_FakeEmployeeRepository(employee)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'hr@example.test');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'ExamplePassword123!',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Employee Management'), findsOneWidget);
    expect(find.text('Amit Kumar'), findsOneWidget);
  });
}

AuthGate _createGate(AuthSession session, EmployeeRepository repository) {
  final authController = AuthController(
    AuthService(_FakeAuthRepository(session), _MemorySessionStore(session)),
  );

  return AuthGate(
    authController: authController,
    employeeService: EmployeeService(repository),
  );
}

AuthSession _session({required List<String> roles}) => AuthSession(
  accessToken: 'access-token',
  expiresAtUtc: DateTime.now().toUtc().add(const Duration(minutes: 30)),
  user: AuthUser(
    userId: '00000000-0000-4000-8000-000000000001',
    email: roles.contains('HR') ? 'hr@example.test' : 'amit@example.test',
    roles: roles,
    employeeId: roles.contains('Employee')
        ? '00000000-0000-4000-8000-000000000002'
        : null,
  ),
);

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.session);

  final AuthSession session;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async => session;
}

class _MemorySessionStore implements AuthSessionStore {
  _MemorySessionStore(this.session);

  AuthSession? session;

  @override
  Future<void> clearSession() async {
    session = null;
  }

  @override
  Future<String?> readAccessToken() async => session?.accessToken;

  @override
  Future<AuthSession?> readSession() async => session;

  @override
  Future<void> saveSession(AuthSession value) async {
    session = value;
  }
}

class _FakeEmployeeRepository implements EmployeeRepository {
  _FakeEmployeeRepository(this.employee);

  final Employee employee;

  @override
  Future<Employee> getMyProfile() async => employee;

  @override
  Future<List<Employee>> getAll() async => [employee];

  @override
  Future<Employee?> getById(String id) async =>
      id == employee.id ? employee : null;

  @override
  Future<Employee> create(Employee value) async => value;

  @override
  Future<void> update(Employee value) async {}

  @override
  Future<void> delete(String id) async {}
}
