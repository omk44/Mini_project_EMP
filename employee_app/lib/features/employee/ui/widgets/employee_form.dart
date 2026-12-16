// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:employee_app/core/utils/date_only.dart';
import 'package:employee_app/core/utils/validators.dart';
import 'package:employee_app/core/widgets/custom_text_field.dart';

class EmployeeForm extends StatelessWidget {
  const EmployeeForm({
    super.key,
    required this.fullNameController,
    required this.emailController,
    required this.mobileNumberController,
    required this.departmentController,
    required this.designationController,
    required this.initialPasswordController,
    required this.joiningDate,
    required this.isActive,
    required this.isCreating,
    required this.onSelectJoiningDate,
    required this.onActiveChanged,
  });

  final TextEditingController fullNameController;
  final TextEditingController emailController;
  final TextEditingController mobileNumberController;
  final TextEditingController departmentController;
  final TextEditingController designationController;
  final TextEditingController initialPasswordController;
  final DateTime joiningDate;
  final bool isActive;
  final bool isCreating;
  final VoidCallback onSelectJoiningDate;
  final ValueChanged<bool> onActiveChanged;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 16,
    children: [
      CustomTextField(
        controller: fullNameController,
        label: 'Full name',
        textCapitalization: TextCapitalization.words,
        validator: (value) =>
            Validators.requiredValue(value, label: 'Full name'),
      ),
      CustomTextField(
        controller: emailController,
        label: 'Email',
        keyboardType: TextInputType.emailAddress,
        validator: Validators.email,
      ),
      CustomTextField(
        controller: mobileNumberController,
        label: 'Mobile number',
        keyboardType: TextInputType.phone,
        validator: (value) =>
            Validators.requiredValue(value, label: 'Mobile number'),
      ),
      CustomTextField(
        controller: departmentController,
        label: 'Department',
        validator: (value) =>
            Validators.requiredValue(value, label: 'Department'),
      ),
      CustomTextField(
        controller: designationController,
        label: 'Designation',
        validator: (value) =>
            Validators.requiredValue(value, label: 'Designation'),
      ),
      if (isCreating)
        CustomTextField(
          controller: initialPasswordController,
          label: 'Initial password (at least 12 characters)',
          obscureText: true,
          validator: (value) => Validators.minLength(
            value,
            12,
            message: 'Use at least 12 characters.',
          ),
        ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Joining date'),
        subtitle: Text(formatDateOnly(joiningDate)),
        trailing: const Icon(Icons.calendar_today),
        onTap: onSelectJoiningDate,
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Active employee'),
        value: isActive,
        onChanged: onActiveChanged,
      ),
    ],
  );
}
