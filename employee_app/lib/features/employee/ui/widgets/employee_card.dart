// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:employee_app/features/employee/data/models/employee.dart';

class EmployeeCard extends StatelessWidget {
  const EmployeeCard({
    super.key,
    required this.employee,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Employee employee;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const CircleAvatar(child: Icon(Icons.person)),
    title: Text(employee.fullName),
    subtitle: Text(
      '${employee.designation} · ${employee.department}\n${employee.email}',
    ),
    isThreeLine: true,
    onTap: onTap,
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Edit employee',
          onPressed: onEdit,
          icon: const Icon(Icons.edit),
        ),
        IconButton(
          tooltip: 'Delete employee',
          onPressed: onDelete,
          icon: const Icon(Icons.delete),
        ),
      ],
    ),
  );
}
