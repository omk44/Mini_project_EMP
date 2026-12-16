import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:employee_app/core/utils/date_only.dart';
import 'package:employee_app/core/widgets/error_view.dart';
import 'package:employee_app/core/widgets/loading_indicator.dart';
import 'package:employee_app/features/employee/business/services/employee_service.dart';
import 'package:employee_app/features/sync/business/providers/sync_provider.dart';
import 'package:employee_app/features/employee/data/models/employee.dart';
import 'package:employee_app/features/employee/data/models/employee_input.dart';
import 'package:employee_app/features/employee/business/providers/employee_provider.dart';
import 'package:employee_app/features/employee/ui/widgets/employee_card.dart';
import 'package:employee_app/features/sync/ui/widgets/sync_status_banner.dart';
import 'package:employee_app/features/sync/ui/widgets/sync_status_badge.dart';
import 'package:employee_app/features/employee/ui/employee_form_screen.dart';

class EmployeeListScreen extends StatefulWidget {
  const EmployeeListScreen({
    super.key,
    required this.service,
    this.onLogout,
    this.syncProvider,
  });

  final EmployeeService service;
  final VoidCallback? onLogout;
  final SyncProvider? syncProvider;

  @override
  State<EmployeeListScreen> createState() => _EmployeeListScreenState();
}

class _EmployeeListScreenState extends State<EmployeeListScreen> {
  late final EmployeeProvider _provider;

  @override
  void initState() {
    super.initState(); //The Employee List screen receives an EmployeeService and creates its own EmployeeProvider.
    _provider = EmployeeProvider(widget.service);
    unawaited(_provider.loadEmployees());
  }

  @override
  void dispose() {
    _provider.dispose();
    super.dispose();
  }

  Future<void> _openEmployeeForm([Employee? employee]) async {
    final input = await showDialog<EmployeeInput>(
      context: context,
      builder: (context) => EmployeeFormScreen(employee: employee),
    );
    if (!mounted || input == null) {
      return;
    }

    if (employee == null) {
      await _performAction(() => _provider.createEmployee(input));
    } else {
      await _performAction(() => _provider.updateEmployee(employee, input));
    }
  }

  Future<void> _performAction(Future<void> Function() action) async {
    await action();
    if (!mounted || _provider.errorMessage == null) {
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(_provider.errorMessage!)));
  }

  Future<void> _confirmDelete(Employee employee) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete employee?'),
        content: Text('Delete ${employee.fullName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete == true) {
      await _performAction(() => _provider.deleteEmployee(employee.id));
    }
  }

  void _showEmployee(Employee employee) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(employee.fullName),
        content: Text(
          'Email: ${employee.email}\n'
          'Mobile: ${employee.mobileNumber}\n'
          'Department: ${employee.department}\n'
          'Designation: ${employee.designation}\n'
          'Joining date: ${formatDateOnly(employee.joiningDate)}\n'
          'Status: ${employee.isActive ? 'Active' : 'Inactive'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _provider, //notify of employee providerlisten here
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Employee Management'),
          actions: [
            if (widget.syncProvider case final syncProvider?)
              SyncStatusBadge(provider: syncProvider),
            IconButton(
              tooltip: 'Refresh',
              onPressed: _provider.isLoading ? null : _provider.loadEmployees,
              icon: const Icon(Icons.refresh),
            ),
            if (widget.onLogout != null)
              IconButton(
                tooltip: 'Sign out',
                onPressed: widget.onLogout,
                icon: const Icon(Icons.logout),
              ),
          ],
        ),
        body: Column(
          children: [
            if (widget.syncProvider case final syncProvider?)
              SyncStatusBanner(syncProvider: syncProvider),
            Expanded(child: _buildBody()),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _provider.isSaving ? null : () => _openEmployeeForm(),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_provider.isLoading) {
      return const LoadingIndicator();
    }

    if (_provider.errorMessage != null && _provider.employees.isEmpty) {
      return ErrorView(
        message: _provider.errorMessage!,
        onRetry: _provider.loadEmployees,
      );
    }

    if (_provider.employees.isEmpty) {
      return const Center(child: Text('No employees'));
    }

    return Stack(
      children: [
        ListView.builder(
          itemCount: _provider.employees.length,
          itemBuilder: (context, index) {
            final employee = _provider.employees[index];
            return EmployeeCard(
              employee: employee,
              onTap: () => _showEmployee(employee),
              onEdit: _provider.isSaving
                  ? null
                  : () => _openEmployeeForm(employee),
              onDelete: _provider.isSaving
                  ? null
                  : () => _confirmDelete(employee),
            );
          },
        ),
        if (_provider.isSaving)
          const Align(
            alignment: Alignment.topCenter,
            child: LinearProgressIndicator(),
          ),
      ],
    );
  }
}
