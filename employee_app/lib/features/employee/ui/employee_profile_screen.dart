import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:employee_app/features/employee/business/services/employee_service.dart';
import 'package:employee_app/features/sync/business/providers/sync_provider.dart';
import 'package:employee_app/core/utils/date_only.dart';
import 'package:employee_app/core/widgets/error_view.dart';
import 'package:employee_app/core/widgets/loading_indicator.dart';
import 'package:employee_app/features/employee/data/models/employee.dart';
import 'package:employee_app/features/employee/business/providers/employee_provider.dart';
import 'package:employee_app/features/sync/ui/widgets/sync_status_banner.dart';
import 'package:employee_app/features/sync/ui/widgets/sync_status_badge.dart';
import 'package:employee_app/features/employee/ui/edit_profile_screen.dart';

class EmployeeProfileScreen extends StatefulWidget {
  const EmployeeProfileScreen({
    super.key,
    required this.service,
    required this.onLogout,
    this.syncProvider,
  });

  final EmployeeService service;
  final VoidCallback onLogout;
  final SyncProvider? syncProvider;

  @override
  State<EmployeeProfileScreen> createState() => _EmployeeProfileScreenState();
}

class _EmployeeProfileScreenState extends State<EmployeeProfileScreen> {
  late final EmployeeProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = EmployeeProvider(widget.service);
    unawaited(_provider.loadEmployeeProfile());
  }

  @override
  void dispose() {
    _provider.dispose();
    super.dispose();
  }

  Future<void> _editProfile(Employee employee) async {
    final didUpdate = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) =>
            EmployeeEditProfileScreen(employee: employee, provider: _provider),
      ),
    );
    if (didUpdate == true) {
      await _provider.loadEmployeeProfile();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _provider, //notify of employee providerlisten here
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          if (widget.syncProvider case final syncProvider?)
            SyncStatusBadge(provider: syncProvider),
          IconButton(
            tooltip: 'Sign out',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: _buildBody(context),
    ),
  );

  Widget _buildBody(BuildContext context) {
    if (_provider.isLoading) {
      return const LoadingIndicator();
    }
    if (_provider.errorMessage != null) {
      return ErrorView(
        message: _provider.errorMessage!,
        onRetry: _provider.loadEmployeeProfile,
      );
    }

    final employee = _provider.employeeProfile;
    if (employee == null) {
      return const Center(child: Text('No employee profile was found.'));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (widget.syncProvider case final syncProvider?)
          SyncStatusBanner(syncProvider: syncProvider),
        Card(
          child: Column(
            children: [
              _ProfileField(label: 'Full name', value: employee.fullName),
              _ProfileField(label: 'Email', value: employee.email),
              _ProfileField(
                label: 'Mobile number',
                value: employee.mobileNumber,
              ),
              _ProfileField(label: 'Department', value: employee.department),
              _ProfileField(label: 'Designation', value: employee.designation),
              _ProfileField(
                label: 'Joining date',
                value: formatDateOnly(employee.joiningDate),
              ),
              _ProfileField(
                label: 'Status',
                value: employee.isActive ? 'Active' : 'Inactive',
                isLast: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _editProfile(employee),
          icon: const Icon(Icons.edit),
          label: const Text('Edit my profile'),
        ),
      ],
    );
  }
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(label),
    subtitle: Text(value),
    dense: true,
    shape: isLast
        ? null
        : const Border(bottom: BorderSide(color: Colors.black12)),
  );
}
