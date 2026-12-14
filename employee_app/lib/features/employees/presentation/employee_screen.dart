import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/utils/date_only.dart';
import '../logic/employee_service.dart';
import '../models/employee.dart';
import '../models/employee_input.dart';
import 'employee_controller.dart';
import 'employee_form_dialog.dart';

class EmployeeScreen extends StatefulWidget {
  const EmployeeScreen({super.key, required this.service, this.onLogout});

  final EmployeeService service;
  final VoidCallback? onLogout;

  @override
  State<EmployeeScreen> createState() => _EmployeeScreenState();
}

class _EmployeeScreenState extends State<EmployeeScreen> {
  late final EmployeeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = EmployeeController(widget.service);
    unawaited(_controller.loadEmployees());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openEmployeeForm([Employee? employee]) async {
    final input = await showDialog<EmployeeInput>(
      context: context,
      builder: (context) => EmployeeFormDialog(employee: employee),
    );
    if (!mounted || input == null) {
      return;
    }

    if (employee == null) {
      await _performAction(() => _controller.createEmployee(input));
    } else {
      await _performAction(() => _controller.updateEmployee(employee, input));
    }
  }

  Future<void> _performAction(Future<void> Function() action) async {
    await action();
    if (!mounted || _controller.errorMessage == null) {
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(_controller.errorMessage!)));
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
      await _performAction(() => _controller.deleteEmployee(employee.id));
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
      listenable: _controller,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Employee Management'),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: _controller.isLoading
                  ? null
                  : _controller.loadEmployees,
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
        body: _buildBody(),
        floatingActionButton: FloatingActionButton(
          onPressed: _controller.isSaving ? null : () => _openEmployeeForm(),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_controller.errorMessage != null && _controller.employees.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_controller.errorMessage!),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _controller.loadEmployees,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_controller.employees.isEmpty) {
      return const Center(child: Text('No employees'));
    }

    return Stack(
      children: [
        ListView.builder(
          itemCount: _controller.employees.length,
          itemBuilder: (context, index) {
            final employee = _controller.employees[index];
            return ListTile(
              leading: const Icon(Icons.person),
              title: Text(employee.fullName),
              subtitle: Text(
                '${employee.designation} · ${employee.department}\n'
                '${employee.email}',
              ),
              isThreeLine: true,
              onTap: () => _showEmployee(employee),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit employee',
                    onPressed: _controller.isSaving
                        ? null
                        : () => _openEmployeeForm(employee),
                    icon: const Icon(Icons.edit),
                  ),
                  IconButton(
                    tooltip: 'Delete employee',
                    onPressed: _controller.isSaving
                        ? null
                        : () => _confirmDelete(employee),
                    icon: const Icon(Icons.delete),
                  ),
                ],
              ),
            );
          },
        ),
        if (_controller.isSaving)
          const Align(
            alignment: Alignment.topCenter,
            child: LinearProgressIndicator(),
          ),
      ],
    );
  }
}
