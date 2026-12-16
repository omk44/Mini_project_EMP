// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:employee_app/core/constants/app_constants.dart';
import 'package:employee_app/core/utils/validators.dart';
import 'package:employee_app/core/widgets/custom_button.dart';
import 'package:employee_app/core/widgets/custom_text_field.dart';
import 'package:employee_app/features/auth/business/providers/auth_provider.dart';
import 'package:employee_app/features/auth/data/models/auth_response.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.provider});

  final AuthProvider provider;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  _LoginRole _selectedRole = _LoginRole.employee;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || widget.provider.isBusy) {
      return;
    }

    await widget.provider.login(
      email: _emailController.text,
      password: _passwordController.text,
      expectedAccountType: _selectedRole.accountType,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.groups_rounded,
                          size: 30,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Welcome to ${AppConstants.appName}',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Choose your account type to continue.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 24),
                      SegmentedButton<_LoginRole>(
                        segments: const [
                          ButtonSegment(
                            value: _LoginRole.employee,
                            label: Text('Employee'),
                            icon: Icon(Icons.badge_outlined),
                          ),
                          ButtonSegment(
                            value: _LoginRole.hr,
                            label: Text('HR / Admin'),
                            icon: Icon(Icons.admin_panel_settings_outlined),
                          ),
                        ],
                        selected: {_selectedRole},
                        showSelectedIcon: false,
                        onSelectionChanged: provider.isBusy
                            ? null
                            : (selection) => setState(
                                () => _selectedRole = selection.first,
                              ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'For your login email and password, contact your HR team if you do not have them.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      CustomTextField(
                        controller: _emailController,
                        enabled: !provider.isBusy,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.username],
                        label: 'Email',
                        outlined: true,
                        validator: Validators.email,
                      ),
                      const SizedBox(height: 16),
                      CustomTextField(
                        controller: _passwordController,
                        enabled: !provider.isBusy,
                        label: 'Password',
                        obscureText: !_isPasswordVisible,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        outlined: true,
                        onSubmitted: (_) => _submit(),
                        suffixIcon: IconButton(
                          tooltip: _isPasswordVisible
                              ? 'Hide password'
                              : 'Show password',
                          onPressed: () => setState(
                            () => _isPasswordVisible = !_isPasswordVisible,
                          ),
                          icon: Icon(
                            _isPasswordVisible
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                        ),
                        validator: (value) =>
                            Validators.requiredValue(value, label: 'Password'),
                      ),
                      if (provider.errorMessage != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          provider.errorMessage!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 20),
                      CustomButton(
                        label: 'Sign in as ${_selectedRole.label}',
                        onPressed: provider.isBusy ? null : _submit,
                        isLoading: provider.isBusy,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _LoginRole {
  employee('Employee', AuthUser.employeeAccount),
  hr('HR / Admin', AuthUser.hrAccount);

  const _LoginRole(this.label, this.accountType);

  final String label;
  final String accountType;
}
