// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:employee_app/features/auth/data/repositories/auth_repository.dart';
import 'package:employee_app/features/employee/data/repositories/employee_repository.dart';
import 'package:employee_app/features/hr/data/repositories/hr_repository.dart';
import 'package:employee_app/features/auth/business/services/auth_service.dart';
import 'package:employee_app/features/employee/business/services/employee_service.dart';
import 'package:employee_app/core/storage/token_storage.dart';
import 'package:employee_app/features/auth/data/models/auth_response.dart';
import 'package:employee_app/features/employee/data/models/employee.dart';
import 'package:employee_app/features/employee/data/models/employee_input.dart';
import 'package:employee_app/features/hr/data/models/hr.dart';
import 'package:employee_app/features/auth/business/providers/auth_provider.dart';
import 'package:employee_app/features/auth/ui/auth_gate.dart';
import 'package:employee_app/features/hr/ui/hr_profile_screen.dart';

void main() {
  final employee = Employee(
    id: '00000000-0000-4000-8000-000000000002',
    createdByHRId: '00000000-0000-4000-8000-000000000010',
    fullName: 'Amit Kumar',
    email: 'amit@example.test',
    mobileNumber: '0000000000',
    department: 'Engineering',
    designation: 'Software Engineer',
    joiningDate: DateTime(2024, 1, 15),
    isActive: true,
  );
  const hr = HR(
    id: '00000000-0000-4000-8000-000000000010',
    fullName: 'Rahul',
    email: 'rahul@example.test',
    mobileNumber: '0000000001',
  );

  testWidgets('HR account opens the HR dashboard', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: _createGate(
          _session(accountType: AuthUser.hrAccount),
          _FakeEmployeeRepository(employee),
          _FakeHrRepository(hr),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('HR Dashboard'), findsOneWidget);
    expect(find.text('Manage employees'), findsOneWidget);
    await tester.tap(find.text('My HR profile'));
    await tester.pumpAndSettle();
    expect(find.byType(HrProfileScreen), findsOneWidget);
    expect(find.text('Rahul'), findsOneWidget);
  });

  testWidgets('employee account opens only its own profile', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: _createGate(
          _session(accountType: AuthUser.employeeAccount),
          _FakeEmployeeRepository(employee),
          _FakeHrRepository(hr),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Amit Kumar'), findsOneWidget);
    expect(find.byTooltip('Edit employee'), findsNothing);
    expect(find.byTooltip('Delete employee'), findsNothing);
  });

  testWidgets('common login routes the account to its own dashboard', (
    tester,
  ) async {
    final provider = AuthProvider(
      AuthService(
        _FakeAuthRepository(_session(accountType: AuthUser.hrAccount)),
        _MemoryTokenStorage(),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(
          authProvider: provider,
          employeeService: EmployeeService(_FakeEmployeeRepository(employee)),
          hrRepository: _FakeHrRepository(hr),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Choose your account type to continue.'), findsOneWidget);
    expect(
      find.text(
        'For your login email and password, contact your HR team if you do not have them.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('HR / Admin'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in as HR / Admin'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'hr@example.test');
    await tester.enterText(find.byType(TextFormField).at(1), 'password');
    await tester.ensureVisible(find.text('Sign in as HR / Admin'));
    await tester.tap(find.text('Sign in as HR / Admin'));
    await tester.pumpAndSettle();

    expect(find.text('HR Dashboard'), findsOneWidget);
  });

  testWidgets('login rejects an account that does not match selected role', (
    tester,
  ) async {
    final tokenStorage = _MemoryTokenStorage();
    final provider = AuthProvider(
      AuthService(
        _FakeAuthRepository(_session(accountType: AuthUser.hrAccount)),
        tokenStorage,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(
          authProvider: provider,
          employeeService: EmployeeService(_FakeEmployeeRepository(employee)),
          hrRepository: _FakeHrRepository(hr),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'hr@example.test');
    await tester.enterText(find.byType(TextFormField).at(1), 'password');
    await tester.ensureVisible(find.text('Sign in as Employee'));
    await tester.tap(find.text('Sign in as Employee'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'This account is registered as HR / Admin. Select the matching option and try again.',
      ),
      findsOneWidget,
    );
    expect(find.text('HR Dashboard'), findsNothing);
    expect(tokenStorage.session, isNull);
  });
}

AuthGate _createGate(
  AuthResponse session,
  EmployeeRepository employeeRepository,
  HrRepository hrRepository,
) {
  final authProvider = AuthProvider(
    AuthService(_FakeAuthRepository(session), _MemoryTokenStorage(session)),
  );
  return AuthGate(
    authProvider: authProvider,
    employeeService: EmployeeService(employeeRepository),
    hrRepository: hrRepository,
  );
}

AuthResponse _session({required String accountType}) => AuthResponse(
  accessToken: 'access-token',
  expiresAtUtc: DateTime.now().toUtc().add(const Duration(minutes: 30)),
  user: AuthUser(
    userId: '00000000-0000-4000-8000-000000000001',
    email: accountType == AuthUser.hrAccount
        ? 'hr@example.test'
        : 'amit@example.test',
    accountType: accountType,
    employeeId: accountType == AuthUser.employeeAccount
        ? '00000000-0000-4000-8000-000000000002'
        : null,
  ),
);

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<AuthResponse?> refresh(String token) async => null;

  @override
  Future<void> logout(String token) async {}

  _FakeAuthRepository(this.session);

  final AuthResponse session;

  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async => session;
}

class _MemoryTokenStorage implements TokenStorage {
  _MemoryTokenStorage([this.session]);

  AuthResponse? session;

  @override
  Future<void> clearSession() async {
    session = null;
  }

  @override
  Future<String?> readAccessToken() async => session?.accessToken;

  @override
  Future<AuthResponse?> readSession() async => session;

  @override
  Future<void> saveSession(AuthResponse value) async {
    session = value;
  }
}

class _FakeEmployeeRepository implements EmployeeRepository {
  _FakeEmployeeRepository(this.employee);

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

class _FakeHrRepository implements HrRepository {
  _FakeHrRepository(this.profile);

  final HR profile;

  @override
  Future<HR> getMyProfile() async => profile;

  @override
  Future<HR> updateMyProfile(HR value) async => value;
}
