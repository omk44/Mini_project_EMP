import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:employee_app/core/utils/validators.dart';
import 'package:employee_app/core/widgets/custom_button.dart';
import 'package:employee_app/core/widgets/custom_text_field.dart';
import 'package:employee_app/core/widgets/error_view.dart';
import 'package:employee_app/core/widgets/loading_indicator.dart';
import 'package:employee_app/features/hr/business/providers/hr_provider.dart';
import 'package:employee_app/features/hr/data/repositories/hr_repository.dart';
import 'package:employee_app/features/hr/data/models/hr.dart';
import 'package:employee_app/features/sync/business/providers/sync_provider.dart';
import 'package:employee_app/features/sync/ui/widgets/sync_status_badge.dart';
import 'package:employee_app/features/sync/ui/widgets/sync_status_banner.dart';

class HrProfileScreen extends StatefulWidget {
  const HrProfileScreen({
    super.key,
    required this.repository,
    this.syncProvider,
  });

  final HrRepository repository;
  final SyncProvider? syncProvider;

  @override
  State<HrProfileScreen> createState() => _HrProfileScreenState();
}

class _HrProfileScreenState extends State<HrProfileScreen> {
  late final HrProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = HrProvider(widget.repository);
    unawaited(_provider.loadProfile());
  }

  @override
  void dispose() {
    _provider.dispose();
    super.dispose();
  }

  Future<void> _editProfile(HR profile) async {
    final updated = await showDialog<HR>(
      context: context,
      builder: (context) => _HrProfileDialog(profile: profile),
    );
    if (!mounted || updated == null) {
      return;
    }
    await _provider.updateProfile(updated);
    if (mounted && _provider.errorMessage != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_provider.errorMessage!)));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _provider, //notify of employee providerlisten here
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: const Text('HR Profile'),
        actions: [
          if (widget.syncProvider case final provider?)
            SyncStatusBadge(provider: provider),
        ],
      ),
      body: Column(
        children: [
          if (widget.syncProvider case final provider?)
            SyncStatusBanner(syncProvider: provider),
          Expanded(child: _buildBody()),
        ],
      ),
    ),
  );

  Widget _buildBody() {
    if (_provider.isLoading && _provider.profile == null) {
      return const LoadingIndicator();
    }
    if (_provider.errorMessage != null && _provider.profile == null) {
      return ErrorView(
        message: _provider.errorMessage!,
        onRetry: _provider.loadProfile,
      );
    }

    final profile = _provider.profile;
    if (profile == null) {
      return const ErrorView(message: 'HR profile was not found.');
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const CircleAvatar(child: Icon(Icons.badge_outlined)),
                title: Text(profile.fullName),
                subtitle: Text('${profile.email}\n${profile.mobileNumber}'),
                isThreeLine: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        CustomButton(
          label: 'Edit profile',
          icon: Icons.edit,
          isLoading: _provider.isSaving,
          onPressed: _provider.isSaving ? null : () => _editProfile(profile),
        ),
      ],
    );
  }
}

class _HrProfileDialog extends StatefulWidget {
  const _HrProfileDialog({required this.profile});

  final HR profile;

  @override
  State<_HrProfileDialog> createState() => _HrProfileDialogState();
}

class _HrProfileDialogState extends State<_HrProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _mobileController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.fullName);
    _emailController = TextEditingController(text: widget.profile.email);
    _mobileController = TextEditingController(
      text: widget.profile.mobileNumber,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    Navigator.of(context).pop(
      HR(
        id: widget.profile.id,
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim().toLowerCase(),
        mobileNumber: _mobileController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit HR profile'),
    scrollable: true,
    content: Form(
      key: _formKey,
      child: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            CustomTextField(
              controller: _nameController,
              label: 'Full name',
              validator: (value) =>
                  Validators.requiredValue(value, label: 'Full name'),
            ),
            CustomTextField(
              controller: _emailController,
              label: 'Email',
              keyboardType: TextInputType.emailAddress,
              validator: Validators.email,
            ),
            CustomTextField(
              controller: _mobileController,
              label: 'Mobile number',
              validator: (value) =>
                  Validators.requiredValue(value, label: 'Mobile number'),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      CustomButton(label: 'Save', onPressed: _save),
    ],
  );
}
