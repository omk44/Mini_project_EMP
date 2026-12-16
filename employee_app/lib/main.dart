// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:employee_app/app.dart';
import 'package:employee_app/core/network/api_client.dart';
import 'package:employee_app/core/network/connectivity_service.dart';
import 'package:employee_app/core/storage/local_storage.dart';
import 'package:employee_app/core/storage/token_storage.dart';
import 'package:employee_app/features/auth/business/providers/auth_provider.dart';
import 'package:employee_app/features/auth/business/services/auth_service.dart';
import 'package:employee_app/features/auth/data/services/auth_api_service.dart';
import 'package:employee_app/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:employee_app/features/employee/business/services/employee_service.dart';
import 'package:employee_app/features/employee/data/services/employee_api_service.dart';
import 'package:employee_app/features/employee/data/storage/employee_local_storage.dart';
import 'package:employee_app/features/employee/data/repositories/offline_employee_repository.dart';
import 'package:employee_app/features/employee/data/storage/pending_employee_credential_storage.dart';
import 'package:employee_app/features/employee/data/repositories/remote_employee_repository.dart';
import 'package:employee_app/features/hr/data/services/hr_api_service.dart';
import 'package:employee_app/features/hr/data/storage/hr_local_storage.dart';
import 'package:employee_app/features/hr/data/repositories/offline_hr_repository.dart';
import 'package:employee_app/features/hr/data/repositories/remote_hr_repository.dart';
import 'package:employee_app/features/sync/business/providers/sync_provider.dart';
import 'package:employee_app/features/sync/business/services/sync_service.dart';
import 'package:employee_app/features/sync/data/storage/pending_operation_storage.dart';

void main() {
  final tokenStorage = SecureTokenStorage();
  late final AuthProvider authProvider;
  final apiClient = ApiClient(
    accessTokenProvider: tokenStorage.readAccessToken, //method tear-off
    refreshAccessToken: (token) => authProvider.refreshAccessToken(token),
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
