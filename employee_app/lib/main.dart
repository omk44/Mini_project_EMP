// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'core/network/api_client.dart';
import 'features/auth/data_sources/auth_api_data_source.dart';
import 'features/auth/data_sources/auth_session_storage.dart';
import 'features/auth/logic/auth_service.dart';
import 'features/auth/presentation/auth_controller.dart';
import 'features/auth/presentation/auth_gate.dart';
import 'features/auth/repositories/remote_auth_repository.dart';
import 'features/employees/data_sources/employee_api_data_source.dart';
import 'features/employees/logic/employee_service.dart';
import 'features/employees/repositories/remote_employee_repository.dart';

void main() {
  final sessionStorage = AuthSessionStorage();
  late final AuthController authController;
  final apiClient = ApiClient(
    accessTokenProvider: sessionStorage.readAccessToken,
    onUnauthorized: () => authController.handleUnauthorized(),
  );
  final authDataSource = AuthApiDataSource(apiClient);
  final authRepository = RemoteAuthRepository(authDataSource);
  final authService = AuthService(authRepository, sessionStorage);
  authController = AuthController(authService);

  final remoteDataSource = EmployeeApiDataSource(apiClient);
  final repository = RemoteEmployeeRepository(remoteDataSource);
  final employeeService = EmployeeService(repository);

  runApp(
    MyApp(authController: authController, employeeService: employeeService),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.authController,
    required this.employeeService,
  });

  final AuthController authController;
  final EmployeeService employeeService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Employee Management',
      theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
      home: AuthGate(
        authController: authController,
        employeeService: employeeService,
      ),
    );
  }
}
