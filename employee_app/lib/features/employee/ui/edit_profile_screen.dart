// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:employee_app/core/utils/validators.dart';
import 'package:employee_app/core/widgets/custom_button.dart';
import 'package:employee_app/core/widgets/custom_text_field.dart';
import 'package:employee_app/features/employee/data/models/employee.dart';
import 'package:employee_app/features/employee/data/models/employee_input.dart';
import 'package:employee_app/features/employee/business/providers/employee_provider.dart';

class EmployeeEditProfileScreen extends StatefulWidget {
  const EmployeeEditProfileScreen({
    super.key,
    required this.employee,
    required this.provider,
  });

  final Employee employee;
  final EmployeeProvider provider;

  @override
  State<EmployeeEditProfileScreen> createState() =>
      _EmployeeEditProfileScreenState();
}

class _EmployeeEditProfileScreenState extends State<EmployeeEditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _mobileController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.employee.fullName);
    _emailController = TextEditingController(text: widget.employee.email);
    _mobileController = TextEditingController(
      text: widget.employee.mobileNumber,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || widget.provider.isSaving) {
      return;
    }

    await widget.provider.updateEmployeeProfile(
      EmployeeProfileInput(
        fullName: _nameController.text,
        email: _emailController.text,
        mobileNumber: _mobileController.text,
      ),
    );
    if (!mounted) {
      return;
    }
    if (widget.provider.errorMessage != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(widget.provider.errorMessage!)));
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Edit my profile')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              CustomTextField(
                controller: _nameController,
                label: 'Full name',
                validator: (value) =>
                    Validators.requiredValue(value, label: 'Full name'),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _emailController,
                label: 'Email',
                keyboardType: TextInputType.emailAddress,
                validator: Validators.email,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _mobileController,
                label: 'Mobile number',
                validator: (value) =>
                    Validators.requiredValue(value, label: 'Mobile number'),
              ),
              const SizedBox(height: 12),
              CustomButton(
                label: 'Save profile',
                onPressed: widget.provider.isSaving ? null : _save,
                isLoading: widget.provider.isSaving,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
