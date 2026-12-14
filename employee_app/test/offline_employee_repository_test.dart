import 'dart:async';

import 'package:drift/native.dart';
import 'package:employee_app/features/employee/data/employee_repository.dart';
import 'package:employee_app/features/employee/data/offline_employee_repository.dart';
import 'package:employee_app/core/storage/local_storage.dart';
import 'package:employee_app/core/network/connectivity_service.dart';
import 'package:employee_app/core/storage/token_storage.dart';
import 'package:employee_app/features/auth/data/models/auth_response.dart';
import 'package:employee_app/features/employee/data/models/employee.dart';
import 'package:employee_app/features/employee/data/models/employee_input.dart';
import 'package:employee_app/features/employee/data/employee_local_storage.dart';
import 'package:employee_app/features/sync/data/pending_operation_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late EmployeeStorage employeeStorage;
  late PendingOperationStorage pendingStorage;
  late _FakeRemoteRepository remote;
  late _FakeConnectivity connectivity;
  late OfflineEmployeeRepository repository;

  setUp(() {
    database = AppDatabase(executor: NativeDatabase.memory());
    employeeStorage = EmployeeStorage(database);
    pendingStorage = PendingOperationStorage(database);
    remote = _FakeRemoteRepository();
    connectivity = _FakeConnectivity();
    repository = _createRepository(
      remote: remote,
      employeeStorage: employeeStorage,
      pendingStorage: pendingStorage,
      connectivity: connectivity,
      userId: 'hr-user',
    );
  });

  tearDown(() async {
    await database.close();
    await connectivity.close();
  });

  test('offline updates persist locally and enter the sync queue', () async {
    final employee = _employee();
    await employeeStorage.save('hr-user', employee);

    await repository.update(employee.copyWith(fullName: 'Updated Name'));

    expect(
      (await employeeStorage.getById('hr-user', employee.id))?.fullName,
      'Updated Name',
    );
    expect(await pendingStorage.countForUser('hr-user'), 1);
    expect(remote.updatedEmployees, isEmpty);
  });

  test('queued changes sync in order when connectivity returns', () async {
    final employee = _employee();
    await employeeStorage.save('hr-user', employee);
    await repository.update(employee.copyWith(fullName: 'Updated Name'));
    connectivity.connected = true;

    await repository.synchronizePendingOperations();

    expect(remote.updatedEmployees.single.fullName, 'Updated Name');
    expect(await pendingStorage.countForUser('hr-user'), 0);
  });

  test(
    'offline account creation is rejected without queuing a password',
    () async {
      expect(
        () => repository.create(
          EmployeeInput(
            fullName: 'New Employee',
            email: 'new@example.test',
            mobileNumber: '0000000000',
            department: 'Engineering',
            designation: 'Engineer',
            joiningDate: DateTime(2025),
            isActive: true,
            initialPassword: 'DoNotPersistThisPassword',
          ),
        ),
        throwsA(isA<StateError>()),
      );
      expect(await pendingStorage.countForUser('hr-user'), 0);
      expect(remote.createdEmployees, 0);
    },
  );

  test('offline employee cache is isolated by signed-in account', () async {
    final employee = _employee();
    await employeeStorage.save('hr-user', employee);
    await employeeStorage.save(
      'another-user',
      employee.copyWith(fullName: 'Another Account Data'),
    );
    final otherAccount = _createRepository(
      remote: remote,
      employeeStorage: employeeStorage,
      pendingStorage: pendingStorage,
      connectivity: connectivity,
      userId: 'another-user',
    );

    expect(
      (await otherAccount.getAll()).single.fullName,
      'Another Account Data',
    );
  });
}

OfflineEmployeeRepository _createRepository({
  required EmployeeRepository remote,
  required EmployeeStorage employeeStorage,
  required PendingOperationStorage pendingStorage,
  required _FakeConnectivity connectivity,
  required String userId,
}) {
  return OfflineEmployeeRepository(
    remote: remote,
    employeeStorage: employeeStorage,
    pendingStorage: pendingStorage,
    connectivity: connectivity,
    tokenStorage: _MemoryTokenStorage(_session(userId)),
  );
}

Employee _employee() => Employee(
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

AuthResponse _session(String userId) => AuthResponse(
  accessToken: 'access-token',
  expiresAtUtc: DateTime.now().toUtc().add(const Duration(minutes: 30)),
  user: AuthUser(
    userId: userId,
    email: '$userId@example.test',
    accountType: AuthUser.hrAccount,
    employeeId: null,
  ),
);

class _FakeConnectivity implements ConnectivityStatus {
  bool connected = false;
  final StreamController<bool> _changes = StreamController<bool>.broadcast();

  @override
  Stream<bool> get isOnline => _changes.stream;

  @override
  Future<bool> hasNetworkConnection() async => connected;

  Future<void> close() => _changes.close();
}

class _MemoryTokenStorage implements TokenStorage {
  _MemoryTokenStorage(this.session);

  AuthResponse? session;

  @override
  Future<void> clearSession() async => session = null;

  @override
  Future<String?> readAccessToken() async => session?.accessToken;

  @override
  Future<AuthResponse?> readSession() async => session;

  @override
  Future<void> saveSession(AuthResponse value) async => session = value;
}

class _FakeRemoteRepository implements EmployeeRepository {
  final List<Employee> updatedEmployees = [];
  int createdEmployees = 0;

  @override
  Future<List<Employee>> getAll() async => [];

  @override
  Future<Employee?> getById(String id) async => null;

  @override
  Future<Employee> getMyProfile() async => _employee();

  @override
  Future<Employee> create(EmployeeInput input) async {
    createdEmployees++;
    return _employee();
  }

  @override
  Future<void> update(Employee employee) async {
    updatedEmployees.add(employee);
  }

  @override
  Future<Employee> updateMyProfile(EmployeeProfileInput input) async =>
      _employee().copyWith(
        fullName: input.fullName,
        email: input.email,
        mobileNumber: input.mobileNumber,
      );

  @override
  Future<void> delete(String id) async {}
}
