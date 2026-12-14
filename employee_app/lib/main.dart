// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'core/network/api_client.dart';
import 'features/employees/data_sources/employee_api_data_source.dart';
import 'features/employees/logic/employee_service.dart';
import 'features/employees/presentation/employee_screen.dart';
import 'features/employees/repositories/remote_employee_repository.dart';

void main() {
  final apiClient = ApiClient();
  final remoteDataSource = EmployeeApiDataSource(apiClient);
  final repository = RemoteEmployeeRepository(remoteDataSource);
  final employeeService = EmployeeService(repository);

  runApp(MyApp(employeeService: employeeService));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.employeeService});

  final EmployeeService employeeService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Employee Management',
      theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
      home: EmployeeScreen(service: employeeService),
    );
  }
}
