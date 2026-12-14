import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../employees/logic/employee_service.dart';
import '../../employees/presentation/employee_profile_screen.dart';
import '../../employees/presentation/employee_screen.dart';
import 'auth_controller.dart';
import 'login_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.authController,
    required this.employeeService,
  });

  final AuthController authController;
  final EmployeeService employeeService;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.authController.restoreSession());
  }

  void _logout() {
    unawaited(widget.authController.logout());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authController,
      builder: (context, _) {
        final controller = widget.authController;
        if (controller.isInitializing) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final session = controller.session;
        if (session == null) {
          return LoginScreen(controller: controller);
        }
        if (session.user.isHr) {
          return EmployeeScreen(
            service: widget.employeeService,
            onLogout: _logout,
          );
        }
        if (session.user.isEmployee) {
          return EmployeeProfileScreen(
            service: widget.employeeService,
            onLogout: _logout,
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Access unavailable')),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('This account has no supported app role.'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: controller.isBusy ? null : _logout,
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
