// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:employee_app/core/constants/app_constants.dart';
import 'package:employee_app/core/theme/app_theme.dart';
import 'package:employee_app/features/auth/business/providers/auth_provider.dart';
import 'package:employee_app/features/auth/ui/auth_gate.dart';
import 'package:employee_app/features/employee/business/services/employee_service.dart';
import 'package:employee_app/features/hr/data/repositories/hr_repository.dart';
import 'package:employee_app/features/sync/business/providers/sync_provider.dart';

class App extends StatelessWidget {
  const App({
    super.key,
    required this.authProvider,
    required this.employeeService,
    required this.hrRepository,
    required this.syncProvider,
  });
  //dependency created in main and passed here
  final AuthProvider authProvider;
  final EmployeeService employeeService;
  final HrRepository hrRepository;
  final SyncProvider syncProvider;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: AppConstants.appName,
    theme: AppTheme.lightTheme,
    home: AuthGate(
      authProvider: authProvider,
      employeeService: employeeService,
      hrRepository: hrRepository,
      syncProvider: syncProvider,
    ),
  );
}
