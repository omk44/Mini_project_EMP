// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/utils/date_only.dart';
import '../models/employee.dart';
import '../models/employee_input.dart';

class EmployeeFormDialog extends StatefulWidget {
  const EmployeeFormDialog({super.key, this.employee});

  final Employee? employee;

  @override
  State<EmployeeFormDialog> createState() => _EmployeeFormDialogState();
}

class _EmployeeFormDialogState extends State<EmployeeFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _mobileNumberController;
  late final TextEditingController _departmentController;
  late final TextEditingController _designationController;
  late DateTime _joiningDate;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    final employee = widget.employee;
    _fullNameController = TextEditingController(text: employee?.fullName ?? '');
    _emailController = TextEditingController(text: employee?.email ?? '');
    _mobileNumberController = TextEditingController(
      text: employee?.mobileNumber ?? '',
    );
    _departmentController = TextEditingController(
      text: employee?.department ?? '',
    );
    _designationController = TextEditingController(
      text: employee?.designation ?? '',
    );
    _joiningDate = employee?.joiningDate ?? DateTime.now();
    _isActive = employee?.isActive ?? true;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _mobileNumberController.dispose();
    _departmentController.dispose();
    _designationController.dispose();
    super.dispose();
  }

  Future<void> _selectJoiningDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _joiningDate,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (selectedDate != null) {
      setState(() => _joiningDate = selectedDate);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    Navigator.of(context).pop(
      EmployeeInput(
        fullName: _fullNameController.text,
        email: _emailController.text,
        mobileNumber: _mobileNumberController.text,
        department: _departmentController.text,
        designation: _designationController.text,
        joiningDate: _joiningDate,
        isActive: _isActive,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.employee == null ? 'Add Employee' : 'Edit Employee'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _requiredField(
                  controller: _fullNameController,
                  label: 'Full name',
                  textCapitalization: TextCapitalization.words,
                ),
                _requiredField(
                  controller: _emailController,
                  label: 'Email',
                  keyboardType: TextInputType.emailAddress,
                  validator: _validateEmail,
                ),
                _requiredField(
                  controller: _mobileNumberController,
                  label: 'Mobile number',
                  keyboardType: TextInputType.phone,
                ),
                _requiredField(
                  controller: _departmentController,
                  label: 'Department',
                ),
                _requiredField(
                  controller: _designationController,
                  label: 'Designation',
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Joining date'),
                  subtitle: Text(formatDateOnly(_joiningDate)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: _selectJoiningDate,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active employee'),
                  value: _isActive,
                  onChanged: (value) => setState(() => _isActive = value),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }

  Widget _requiredField({
    required TextEditingController controller,
    required String label,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        validator: validator ?? _validateRequired,
      ),
    );
  }

  String? _validateRequired(String? value) {
    return value == null || value.trim().isEmpty ? 'Required' : null;
  }

  String? _validateEmail(String? value) {
    if (_validateRequired(value) != null) {
      return 'Email is required';
    }
    return value!.contains('@') ? null : 'Enter a valid email address';
  }
}
