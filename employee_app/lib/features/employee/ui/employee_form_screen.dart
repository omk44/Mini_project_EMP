// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:employee_app/features/employee/ui/widgets/employee_form.dart';
import 'package:employee_app/features/employee/data/models/employee.dart';
import 'package:employee_app/features/employee/data/models/employee_input.dart';

class EmployeeFormScreen extends StatefulWidget {
  const EmployeeFormScreen({super.key, this.employee});

  final Employee? employee;

  @override
  State<EmployeeFormScreen> createState() => _EmployeeFormScreenState();
}

class _EmployeeFormScreenState extends State<EmployeeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _mobileNumberController;
  late final TextEditingController _departmentController;
  late final TextEditingController _designationController;
  late final TextEditingController _initialPasswordController;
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
    _initialPasswordController = TextEditingController();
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
    _initialPasswordController.dispose();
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
        initialPassword: widget.employee == null
            ? _initialPasswordController.text
            : null,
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
            child: EmployeeForm(
              fullNameController: _fullNameController,
              emailController: _emailController,
              mobileNumberController: _mobileNumberController,
              departmentController: _departmentController,
              designationController: _designationController,
              initialPasswordController: _initialPasswordController,
              joiningDate: _joiningDate,
              isActive: _isActive,
              isCreating: widget.employee == null,
              onSelectJoiningDate: _selectJoiningDate,
              onActiveChanged: (value) => setState(() => _isActive = value),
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
}
