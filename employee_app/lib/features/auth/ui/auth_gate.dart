import 'dart:async';

//based screen decides with chil screen to show withauthentication state based
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:employee_app/core/widgets/loading_indicator.dart';
import 'package:employee_app/features/employee/business/services/employee_service.dart';
import 'package:employee_app/features/sync/business/providers/sync_provider.dart';
import 'package:employee_app/features/hr/data/repositories/hr_repository.dart';
import 'package:employee_app/features/auth/business/providers/auth_provider.dart';
import 'package:employee_app/features/employee/ui/employee_profile_screen.dart';
import 'package:employee_app/features/hr/ui/hr_dashboard_screen.dart';
import 'package:employee_app/features/auth/ui/login_screen.dart';

//display appropriate screen
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.authProvider,
    required this.employeeService,
    required this.hrRepository,
    this.syncProvider,
  });

  final AuthProvider authProvider;
  final EmployeeService employeeService;
  final HrRepository hrRepository;
  final SyncProvider? syncProvider;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.authProvider.restoreSession());
  }

  void _logout() {
    unawaited(widget.authProvider.logout());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      //auth providers all notify listener will be return here
      listenable: widget.authProvider,
      builder: (context, _) {
        final provider = widget.authProvider;
        if (provider.isInitializing) {
          return const Scaffold(body: LoadingIndicator());
        }

        final session = provider.session;
        if (session == null) {
          return LoginScreen(provider: provider);
        }
        if (session.user.isHr) {
          return HrDashboardScreen(
            employeeService: widget.employeeService,
            hrRepository: widget.hrRepository,
            syncProvider: widget.syncProvider,
            onLogout: _logout,
          );
        }
        if (session.user.isEmployee) {
          return EmployeeProfileScreen(
            service: widget.employeeService,
            syncProvider: widget.syncProvider,
            onLogout: _logout,
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Access unavailable')),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('This account type is not supported.'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: provider.isBusy ? null : _logout,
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
