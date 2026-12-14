import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/utils/date_only.dart';
import '../logic/employee_service.dart';
import 'employee_profile_controller.dart';

class EmployeeProfileScreen extends StatefulWidget {
  const EmployeeProfileScreen({
    super.key,
    required this.service,
    required this.onLogout,
  });

  final EmployeeService service;
  final VoidCallback onLogout;

  @override
  State<EmployeeProfileScreen> createState() => _EmployeeProfileScreenState();
}

class _EmployeeProfileScreenState extends State<EmployeeProfileScreen> {
  late final EmployeeProfileController _controller;

  @override
  void initState() {
    super.initState();
    _controller = EmployeeProfileController(widget.service);
    unawaited(_controller.loadProfile());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('My Profile'),
          actions: [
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
  }

  Widget _buildBody(BuildContext context) {
    if (_controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_controller.errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_controller.errorMessage!),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _controller.loadProfile,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final employee = _controller.employee;
    if (employee == null) {
      return const Center(child: Text('No employee profile was found.'));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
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
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(label),
      subtitle: Text(value),
      dense: true,
      shape: isLast
          ? null
          : const Border(bottom: BorderSide(color: Colors.black12)),
    );
  }
}
