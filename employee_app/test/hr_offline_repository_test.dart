import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:employee_app/core/network/connectivity_service.dart';
import 'package:employee_app/core/storage/local_storage.dart';
import 'package:employee_app/core/storage/token_storage.dart';
import 'package:employee_app/core/utils/app_error.dart';
import 'package:employee_app/features/auth/data/models/auth_response.dart';
import 'package:employee_app/features/hr/data/storage/hr_local_storage.dart';
import 'package:employee_app/features/hr/data/repositories/hr_repository.dart';
import 'package:employee_app/features/hr/data/repositories/offline_hr_repository.dart';
import 'package:employee_app/features/hr/data/models/hr.dart';
import 'package:employee_app/features/sync/data/storage/pending_operation_storage.dart';

void main() {
  late AppDatabase database;
  late HrLocalStorage localStorage;
  late PendingOperationStorage pendingStorage;
  late _FakeConnectivity connectivity;
  late _FakeHrRepository remote;
  late OfflineHrRepository repository;

  setUp(() {
    database = AppDatabase(executor: NativeDatabase.memory());
    localStorage = HrLocalStorage(database);
    pendingStorage = PendingOperationStorage(database);
    connectivity = _FakeConnectivity();
    remote = _FakeHrRepository();
    repository = _createRepository(
      localStorage: localStorage,
      pendingStorage: pendingStorage,
      connectivity: connectivity,
      remote: remote,
    );
  });

  tearDown(() async {
    await database.close();
    await connectivity.close();
  });

  test('online profile loads are cached for later offline access', () async {
    final profile = await repository.getMyProfile();

    expect(profile.email, 'hr@example.test');
    final cached = await localStorage.getMyProfile('hr-user');
    expect(cached?.fullName, 'Rahul');
    expect(cached?.mobileNumber, '0000000001');
  });

  test('offline profile loads return the cached HR profile', () async {
    await localStorage.save('hr-user', _profile);
    connectivity.connected = false;

    final profile = await repository.getMyProfile();

    expect(profile.fullName, 'Rahul');
    expect(remote.profileRequests, 0);
  });

  test('API connection failures fall back to the cached HR profile', () async {
    await localStorage.save('hr-user', _profile);
    remote.failWithNetworkError = true;

    final profile = await repository.getMyProfile();

    expect(profile.email, 'hr@example.test');
    expect(remote.profileRequests, 1);
  });

  test('missing offline cache produces a clear, safe message', () async {
    connectivity.connected = false;

    await expectLater(
      repository.getMyProfile(),
      throwsA(
        isA<UserFacingException>().having(
          (error) => error.message,
          'message',
          contains('No saved HR profile is available offline'),
        ),
      ),
    );
  });

  test('offline HR profile updates are cached and queued', () async {
    await localStorage.save('hr-user', _profile);
    connectivity.connected = false;
    final updatedProfile = HR(
      id: _profile.id,
      fullName: 'Rahul Updated',
      email: 'rahul.updated@example.test',
      mobileNumber: '0000000002',
    );

    final result = await repository.updateMyProfile(updatedProfile);

    expect(result.fullName, 'Rahul Updated');
    expect(
      (await localStorage.getMyProfile('hr-user'))?.email,
      'rahul.updated@example.test',
    );
    final queued = (await pendingStorage.getForUser('hr-user')).single;
    expect(queued.operation, 'update_hr_profile');
    expect(queued.entityId, 'hr-user');
    expect(queued.payload, isNot(contains('password')));
    expect(remote.profileUpdates, isEmpty);
  });

  test(
    'queued HR updates sync and are removed after API confirmation',
    () async {
      await localStorage.save('hr-user', _profile);
      connectivity.connected = false;
      final updatedProfile = HR(
        id: _profile.id,
        fullName: 'Rahul Updated',
        email: 'rahul.updated@example.test',
        mobileNumber: '0000000002',
      );
      await repository.updateMyProfile(updatedProfile);

      connectivity.connected = true;
      await repository.synchronizePendingOperations();

      expect(remote.profileUpdates.single.fullName, 'Rahul Updated');
      expect(await pendingStorage.countForUser('hr-user'), 0);
      expect(
        (await localStorage.getMyProfile('hr-user'))?.email,
        'rahul.updated@example.test',
      );
    },
  );

  test('HR queue synchronization is skipped for employee accounts', () async {
    final employeeRepository = OfflineHrRepository(
      remote: remote,
      localStorage: localStorage,
      pendingStorage: pendingStorage,
      connectivity: connectivity,
      tokenStorage: _MemoryTokenStorage(_employeeSession),
    );

    await employeeRepository.synchronizePendingOperations();

    expect(remote.profileUpdates, isEmpty);
    expect(await pendingStorage.countForUser('employee-user'), 0);
  });

  test('API failure while online still queues HR profile update', () async {
    await localStorage.save('hr-user', _profile);
    remote.failUpdateWithNetworkError = true;
    final updatedProfile = HR(
      id: _profile.id,
      fullName: 'Rahul Updated',
      email: _profile.email,
      mobileNumber: _profile.mobileNumber,
    );

    await repository.updateMyProfile(updatedProfile);

    expect(await pendingStorage.countForUser('hr-user'), 1);
    expect(
      (await localStorage.getMyProfile('hr-user'))?.fullName,
      'Rahul Updated',
    );
    expect(remote.profileUpdates, isEmpty);
  });

  test(
    'profile reads do not replace queued edits with stale server data',
    () async {
      await localStorage.save('hr-user', _profile);
      connectivity.connected = false;
      final updatedProfile = HR(
        id: _profile.id,
        fullName: 'Rahul Updated',
        email: _profile.email,
        mobileNumber: _profile.mobileNumber,
      );
      await repository.updateMyProfile(updatedProfile);
      connectivity.connected = true;

      final result = await repository.getMyProfile();

      expect(result.fullName, 'Rahul Updated');
      expect(remote.profileRequests, 0);
    },
  );
}

OfflineHrRepository _createRepository({
  required HrLocalStorage localStorage,
  required PendingOperationStorage pendingStorage,
  required _FakeConnectivity connectivity,
  required _FakeHrRepository remote,
}) => OfflineHrRepository(
  remote: remote,
  localStorage: localStorage,
  pendingStorage: pendingStorage,
  connectivity: connectivity,
  tokenStorage: _MemoryTokenStorage(_session),
);

const _profile = HR(
  id: 'hr-user',
  fullName: 'Rahul',
  email: 'hr@example.test',
  mobileNumber: '0000000001',
);

final _session = AuthResponse(
  accessToken: 'access-token',
  expiresAtUtc: DateTime.now().toUtc().add(const Duration(minutes: 30)),
  user: const AuthUser(
    userId: 'hr-user',
    email: 'hr@example.test',
    accountType: AuthUser.hrAccount,
    employeeId: null,
  ),
);

final _employeeSession = AuthResponse(
  accessToken: 'employee-access-token',
  expiresAtUtc: DateTime.now().toUtc().add(const Duration(minutes: 30)),
  user: const AuthUser(
    userId: 'employee-user',
    email: 'employee@example.test',
    accountType: AuthUser.employeeAccount,
    employeeId: 'employee-user',
  ),
);

class _FakeConnectivity implements ConnectivityStatus {
  bool connected = true;
  final StreamController<bool> _changes = StreamController<bool>.broadcast();

  @override
  Stream<bool> get isOnline => _changes.stream;

  @override
  Future<bool> hasNetworkConnection() async => connected;

  Future<void> close() => _changes.close();
}

class _MemoryTokenStorage implements TokenStorage {
  _MemoryTokenStorage(this.session);

  final AuthResponse session;

  @override
  Future<void> clearSession() async {}

  @override
  Future<String?> readAccessToken() async => session.accessToken;

  @override
  Future<AuthResponse?> readSession() async => session;

  @override
  Future<void> saveSession(AuthResponse value) async {}
}

class _FakeHrRepository implements HrRepository {
  int profileRequests = 0;
  bool failWithNetworkError = false;
  bool failUpdateWithNetworkError = false;
  final List<HR> profileUpdates = [];

  @override
  Future<HR> getMyProfile() async {
    profileRequests++;
    if (failWithNetworkError) {
      throw http.ClientException(
        'Failed to fetch, uri=http://localhost:5000/api/hr/me',
      );
    }
    return _profile;
  }

  @override
  Future<HR> updateMyProfile(HR profile) async {
    if (failUpdateWithNetworkError) {
      throw http.ClientException(
        'Failed to fetch, uri=http://localhost:5000/api/hr/me',
      );
    }
    profileUpdates.add(profile);
    return profile;
  }
}
