import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:employee_app/core/widgets/custom_button.dart';
import 'package:employee_app/core/utils/app_error.dart';
import 'package:employee_app/features/employee/business/services/employee_service.dart';
import 'package:employee_app/features/employee/ui/employee_list_screen.dart';
import 'package:employee_app/features/hr/data/repositories/hr_repository.dart';
import 'package:employee_app/features/hr/ui/hr_profile_screen.dart';
import 'package:employee_app/features/sync/business/providers/sync_provider.dart';
import 'package:employee_app/features/sync/ui/widgets/sync_status_banner.dart';
import 'package:employee_app/features/sync/ui/widgets/sync_status_badge.dart';

class HrDashboardScreen extends StatefulWidget {
  const HrDashboardScreen({
    super.key,
    required this.employeeService,
    required this.hrRepository,
    required this.onLogout,
    this.syncProvider,
  });

  final EmployeeService employeeService;
  final HrRepository hrRepository;
  final VoidCallback onLogout;
  final SyncProvider? syncProvider;

  @override
  State<HrDashboardScreen> createState() => _HrDashboardScreenState();
}

class _HrDashboardScreenState extends State<HrDashboardScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(_warmProfileCache());
  }

  Future<void> _warmProfileCache() async {
    try {
      await widget.hrRepository.getMyProfile();
    } catch (error, stackTrace) {
      AppError.logDebug('Warm HR profile cache', error, stackTrace);
    }
  }

  void _openEmployees(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        //create screen routes this override in app.dart
        //for screen routes string
        builder: (context) => EmployeeListScreen(
          service: widget.employeeService,
          syncProvider: widget.syncProvider,
        ),
      ),
    );
  }

  void _openProfile(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => HrProfileScreen(
          repository: widget.hrRepository,
          syncProvider: widget.syncProvider,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('HR Dashboard'),
      actions: [
        if (widget.syncProvider case final provider?)
          SyncStatusBadge(provider: provider),
        IconButton(
          tooltip: 'Sign out',
          onPressed: widget.onLogout,
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (widget.syncProvider case final provider?)
          SyncStatusBanner(syncProvider: provider),
        CustomButton(
          label: 'My HR profile',
          icon: Icons.badge_outlined,
          onPressed: () => _openProfile(context),
        ),
        const SizedBox(height: 12),
        CustomButton(
          label: 'Manage employees',
          icon: Icons.people,
          onPressed: () => _openEmployees(context),
        ),
      ],
    ),
  );
}
