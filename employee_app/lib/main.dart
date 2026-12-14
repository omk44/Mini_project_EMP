// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:employee_app/app.dart';
import 'package:employee_app/core/network/api_client.dart';
import 'package:employee_app/core/network/connectivity_service.dart';
import 'package:employee_app/core/storage/local_storage.dart';
import 'package:employee_app/core/storage/token_storage.dart';
import 'package:employee_app/features/auth/business/auth_provider.dart';
import 'package:employee_app/features/auth/business/auth_service.dart';
import 'package:employee_app/features/auth/data/auth_api_service.dart';
import 'package:employee_app/features/auth/data/remote_auth_repository.dart';
import 'package:employee_app/features/employee/business/employee_service.dart';
import 'package:employee_app/features/employee/data/employee_api_service.dart';
import 'package:employee_app/features/employee/data/employee_local_storage.dart';
import 'package:employee_app/features/employee/data/offline_employee_repository.dart';
import 'package:employee_app/features/employee/data/pending_employee_credential_storage.dart';
import 'package:employee_app/features/employee/data/remote_employee_repository.dart';
import 'package:employee_app/features/hr/data/hr_api_service.dart';
import 'package:employee_app/features/hr/data/hr_local_storage.dart';
import 'package:employee_app/features/hr/data/hr_repository.dart';
import 'package:employee_app/features/sync/business/sync_provider.dart';
import 'package:employee_app/features/sync/business/sync_service.dart';
import 'package:employee_app/features/sync/data/pending_operation_storage.dart';

void main() {
  final tokenStorage = SecureTokenStorage();
  late final AuthProvider authProvider;
  final apiClient = ApiClient(
    accessTokenProvider: tokenStorage.readAccessToken,
    onUnauthorized: () => authProvider.handleUnauthorized(),
  );
  final authApiService = AuthApiService(apiClient);
  final authRepository = RemoteAuthRepository(authApiService);
  final authService = AuthService(authRepository, tokenStorage);
  authProvider = AuthProvider(authService);

  final connectivity = ConnectivityService();
  final database = AppDatabase();
  final pendingOperationStorage = PendingOperationStorage(database);
  final employeeApiService = EmployeeApiService(apiClient);
  final remoteEmployeeRepository = RemoteEmployeeRepository(employeeApiService);
  final employeeRepository = OfflineEmployeeRepository(
    remote: remoteEmployeeRepository,
    employeeStorage: EmployeeStorage(database),
    pendingStorage: pendingOperationStorage,
    pendingCredentialStorage: SecurePendingEmployeeCredentialStorage(),
    connectivity: connectivity,
    tokenStorage: tokenStorage,
  );
  final employeeService = EmployeeService(employeeRepository);
  final hrRepository = OfflineHrRepository(
    remote: RemoteHrRepository(HrApiService(apiClient)),
    localStorage: HrLocalStorage(database),
    pendingStorage: pendingOperationStorage,
    connectivity: connectivity,
    tokenStorage: tokenStorage,
  );
  final syncService = SyncService(
    employeeRepository,
    hrRepository: hrRepository,
  );
  final syncProvider = SyncProvider(
    service: syncService,
    connectivity: connectivity,
    tokenStorage: tokenStorage,
  );

  runApp(
    App(
      authProvider: authProvider,
      employeeService: employeeService,
      hrRepository: hrRepository,
      syncProvider: syncProvider,
    ),
  );
}
