import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:http/http.dart' as http;
import 'package:employee_app/features/employee/data/repositories/employee_repository.dart';
import 'package:employee_app/features/employee/data/repositories/offline_employee_repository.dart';
import 'package:employee_app/core/storage/local_storage.dart';
import 'package:employee_app/core/network/connectivity_service.dart';
import 'package:employee_app/core/storage/token_storage.dart';
import 'package:employee_app/features/auth/data/models/auth_response.dart';
import 'package:employee_app/features/employee/data/models/employee.dart';
import 'package:employee_app/features/employee/data/models/employee_input.dart';
import 'package:employee_app/features/employee/data/storage/employee_local_storage.dart';
import 'package:employee_app/features/employee/data/storage/pending_employee_credential_storage.dart';
import 'package:employee_app/features/sync/data/storage/pending_operation_storage.dart';
import 'package:employee_app/features/sync/business/providers/sync_provider.dart';
import 'package:employee_app/features/sync/business/services/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late EmployeeStorage employeeStorage;
  late PendingOperationStorage pendingStorage;
  late _FakeRemoteRepository remote;
  late _FakeConnectivity connectivity;
  late _MemoryPendingEmployeeCredentialStorage credentialStorage;
  late OfflineEmployeeRepository repository;

  setUp(() {
    database = AppDatabase(executor: NativeDatabase.memory());
    employeeStorage = EmployeeStorage(database);
    pendingStorage = PendingOperationStorage(database);
    remote = _FakeRemoteRepository();
    connectivity = _FakeConnectivity();
    credentialStorage = _MemoryPendingEmployeeCredentialStorage();
    repository = _createRepository(
      remote: remote,
      employeeStorage: employeeStorage,
      pendingStorage: pendingStorage,
      credentialStorage: credentialStorage,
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
    'offline creation is cached and queues profile without password',
    () async {
      final employee = await repository.create(_newEmployeeInput());
      final pending = (await pendingStorage.getForUser('hr-user')).single;
      final payload = jsonDecode(pending.payload) as Map<String, dynamic>;

      expect(
        (await employeeStorage.getById('hr-user', employee.id))?.id,
        employee.id,
      );
      expect(pending.operation, 'create_employee');
      expect(payload['email'], 'new@example.test');
      expect(payload.containsKey('password'), isFalse);
      expect(
        await credentialStorage.readPassword(
          ownerUserId: 'hr-user',
          employeeId: employee.id,
        ),
        'InitialPassword123!',
      );
      expect(await pendingStorage.countForUser('hr-user'), 1);
      expect(remote.createdEmployees, 0);
    },
  );

  test('queued creation syncs and removes its secure password', () async {
    final employee = await repository.create(_newEmployeeInput());
    connectivity.connected = true;

    await repository.synchronizePendingOperations();

    expect(remote.createdEmployees, 1);
    expect(remote.createdInputs.single.id, employee.id);
    expect(remote.createdInputs.single.initialPassword, 'InitialPassword123!');
    expect(await pendingStorage.countForUser('hr-user'), 0);
    expect(
      await credentialStorage.readPassword(
        ownerUserId: 'hr-user',
        employeeId: employee.id,
      ),
      isNull,
    );
    expect(
      (await employeeStorage.getById('hr-user', employee.id))?.id,
      employee.id,
    );
  });

  test('API connection failure queues the creation for retry', () async {
    connectivity.connected = true;
    remote.failCreate = true;

    final employee = await repository.create(_newEmployeeInput());

    expect(await pendingStorage.countForUser('hr-user'), 1);
    expect(
      (await employeeStorage.getById('hr-user', employee.id))?.id,
      employee.id,
    );
    expect(
      await credentialStorage.readPassword(
        ownerUserId: 'hr-user',
        employeeId: employee.id,
      ),
      'InitialPassword123!',
    );

    remote.failCreate = false;
    await repository.synchronizePendingOperations();

    expect(remote.createdEmployees, 2);
    expect(await pendingStorage.countForUser('hr-user'), 0);
  });

  test(
    'sync retries automatically when the API returns without network change',
    () async {
      final employee = await repository.create(_newEmployeeInput());
      connectivity.connected = true;
      remote.failCreate = true;
      final syncProvider = SyncProvider(
        service: SyncService(repository),
        connectivity: connectivity,
        tokenStorage: _MemoryTokenStorage(_session('hr-user')),
        retryInterval: const Duration(milliseconds: 10),
      );

      await syncProvider.start();
      expect(await pendingStorage.countForUser('hr-user'), 1);
      remote.failCreate = false;
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(await pendingStorage.countForUser('hr-user'), 0);
      expect(remote.createdInputs.single.id, employee.id);
      syncProvider.dispose();
    },
  );

  test(
    'retry after lost create response does not duplicate employee',
    () async {
      connectivity.connected = true;
      remote.failAfterCreate = true;

      final employee = await repository.create(_newEmployeeInput());
      remote.failAfterCreate = false;

      await repository.synchronizePendingOperations();

      expect(remote.createdEmployees, 1);
      expect(await pendingStorage.countForUser('hr-user'), 0);
      expect(
        (await employeeStorage.getById('hr-user', employee.id))?.id,
        employee.id,
      );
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
      credentialStorage: credentialStorage,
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
  required _MemoryPendingEmployeeCredentialStorage credentialStorage,
  required _FakeConnectivity connectivity,
  required String userId,
}) {
  return OfflineEmployeeRepository(
    remote: remote,
    employeeStorage: employeeStorage,
    pendingStorage: pendingStorage,
    pendingCredentialStorage: credentialStorage,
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

EmployeeInput _newEmployeeInput() => EmployeeInput(
  fullName: 'New Employee',
  email: 'new@example.test',
  mobileNumber: '0000000000',
  department: 'Engineering',
  designation: 'Engineer',
  joiningDate: DateTime(2025),
  isActive: true,
  initialPassword: 'InitialPassword123!',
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

class _MemoryPendingEmployeeCredentialStorage
    implements PendingEmployeeCredentialStorage {
  final Map<String, String> _passwords = {};

  String _key(String ownerUserId, String employeeId) =>
      '$ownerUserId:$employeeId';

  @override
  Future<void> savePassword({
    required String ownerUserId,
    required String employeeId,
    required String password,
  }) async {
    _passwords[_key(ownerUserId, employeeId)] = password;
  }

  @override
  Future<String?> readPassword({
    required String ownerUserId,
    required String employeeId,
  }) async => _passwords[_key(ownerUserId, employeeId)];

  @override
  Future<void> deletePassword({
    required String ownerUserId,
    required String employeeId,
  }) async {
    _passwords.remove(_key(ownerUserId, employeeId));
  }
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
  final List<EmployeeInput> createdInputs = [];
  final Map<String, Employee> _employees = {};
  int createdEmployees = 0;
  bool failCreate = false;
  bool failAfterCreate = false;

  @override
  Future<List<Employee>> getAll() async => [];

  @override
  Future<Employee?> getById(String id) async => _employees[id];

  @override
  Future<Employee> getMyProfile() async => _employee();

  @override
  Future<Employee> create(EmployeeInput input) async {
    createdEmployees++;
    if (failCreate) {
      throw http.ClientException('API unavailable');
    }
    createdInputs.add(input);
    final employee = Employee(
      id: input.id ?? _employee().id,
      createdByHRId: 'hr-user',
      fullName: input.fullName,
      email: input.email,
      mobileNumber: input.mobileNumber,
      department: input.department,
      designation: input.designation,
      joiningDate: input.joiningDate,
      isActive: input.isActive,
    );
    _employees[employee.id] = employee;
    if (failAfterCreate) {
      throw http.ClientException('API response was lost');
    }
    return employee;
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
