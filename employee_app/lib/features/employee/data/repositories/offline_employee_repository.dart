import 'dart:async';
import 'dart:convert';

import 'package:employee_app/core/network/connectivity_service.dart';
import 'package:employee_app/core/storage/token_storage.dart';
import 'package:employee_app/core/utils/app_error.dart';
import 'package:employee_app/features/auth/data/models/auth_response.dart';
import 'package:employee_app/features/employee/data/models/employee.dart';
import 'package:employee_app/features/employee/data/models/employee_input.dart';
import 'package:employee_app/features/sync/data/models/pending_operation.dart';
import 'package:employee_app/features/employee/data/storage/employee_local_storage.dart';
import 'package:employee_app/features/employee/data/storage/pending_employee_credential_storage.dart';
import 'package:employee_app/features/sync/data/storage/pending_operation_storage.dart';
import 'package:employee_app/features/employee/data/repositories/employee_repository.dart';
import 'package:uuid/uuid.dart';

class OfflineEmployeeRepository implements EmployeeRepository {
  OfflineEmployeeRepository({
    required this.remote,
     required this.employeeStorage,
    required this.pendingStorage,
    required this.pendingCredentialStorage,
    required this.connectivity,
    required this.tokenStorage,
  });

  static const _createEmployee = 'create_employee';
  static const _updateEmployee = 'update_employee';
  static const _updateMyProfile = 'update_my_profile';
  static const _deleteEmployee = 'delete_employee';

  final EmployeeRepository remote;
  final EmployeeStorage employeeStorage;
  final PendingOperationStorage pendingStorage;
  final PendingEmployeeCredentialStorage pendingCredentialStorage;
  final ConnectivityStatus connectivity;
  final TokenStorage tokenStorage;

  @override
  Future<List<Employee>> getAll() async {
    final user = await _requireUser();
    if (!await connectivity.hasNetworkConnection()) {
      return await employeeStorage.getAll(user.userId);
    }

    try {
      final employees = await remote.getAll();
      await employeeStorage.saveServerSnapshot(
        user.userId,
        employees,
        await pendingStorage.entityIdsForUser(user.userId),
      );
      return await employeeStorage.getAll(user.userId);
    } on Exception catch (error) {
      if (!_isNetworkFailure(error)) {
        rethrow;
      }
      return employeeStorage.getAll(user.userId);
    }
  }

  @override
  Future<Employee?> getById(String id) async {
    final user = await _requireUser();
    if (!await connectivity.hasNetworkConnection()) {
      return await employeeStorage.getById(user.userId, id);
    }

    try {
      final employee = await remote.getById(id);
      if (await pendingStorage.hasOperation(user.userId, id)) {
        return await employeeStorage.getById(user.userId, id);
      }
      if (employee != null) {
        await employeeStorage.save(user.userId, employee);
      }
      if (employee == null) {
        await employeeStorage.remove(user.userId, id);
        return null;
      }
      return employee;
    } on Exception catch (error) {
      if (!_isNetworkFailure(error)) {
        rethrow;
      }
      return await employeeStorage.getById(user.userId, id);
    }
  }

  @override
  Future<Employee> getMyProfile() async {
    final user = await _requireUser();
    if (!user.isEmployee) {
      throw StateError('Only employee accounts have an employee profile.');
    }
    if (!await connectivity.hasNetworkConnection()) {
      return _readCachedProfile(user);
    }

    try {
      final employee = await remote.getMyProfile();
      if (!await pendingStorage.hasOperation(user.userId, employee.id)) {
        await employeeStorage.save(user.userId, employee);
      }
      return await employeeStorage.getById(user.userId, employee.id) ??
          employee;
    } on Exception catch (error) {
      if (!_isNetworkFailure(error)) {
        rethrow;
      }
      return _readCachedProfile(user);
    }
  }

  @override
  Future<Employee> create(EmployeeInput input) async {
    final user = await _requireUser();
    if (!user.isHr) {
      throw StateError('Only HR accounts can create employee accounts.');
    }
    if (input.initialPassword == null || input.initialPassword!.isEmpty) {
      throw ArgumentError('An initial employee password is required.');
    }

    final identifiedInput = input.copyWith(id: input.id ?? const Uuid().v4());
    if (!await connectivity.hasNetworkConnection()) {
      return _queueCreation(user.userId, identifiedInput);
    }

    try {
      final employee = await remote.create(identifiedInput);
      await employeeStorage.save(user.userId, employee);
      return employee;
    } on Exception catch (error) {
      if (!_isNetworkFailure(error)) {
        rethrow;
      }
      return _queueCreation(user.userId, identifiedInput);
    }
  }

  Future<Employee> _queueCreation(
    String ownerUserId,
    EmployeeInput input,
  ) async {
    final employeeId = input.id!;
    final password = input.initialPassword!;
    final employee = Employee(
      id: employeeId,
      createdByHRId: ownerUserId,
      fullName: input.fullName.trim(),
      email: input.email.trim().toLowerCase(),
      mobileNumber: input.mobileNumber.trim(),
      department: input.department.trim(),
      designation: input.designation.trim(),
      joiningDate: input.joiningDate,
      isActive: input.isActive,
    );

    await pendingCredentialStorage.savePassword(
      ownerUserId: ownerUserId,
      employeeId: employeeId,
      password: password,
    );
    try {
      await employeeStorage.save(ownerUserId, employee);
      await pendingStorage.enqueue(
        ownerUserId: ownerUserId,
        entityId: employeeId,
        operation: _createEmployee,
        payload: employee.toJson(),
      );
    } on Exception catch (error, stackTrace) {
      await employeeStorage.remove(ownerUserId, employeeId);
      await pendingCredentialStorage.deletePassword(
        ownerUserId: ownerUserId,
        employeeId: employeeId,
      );
      Error.throwWithStackTrace(error, stackTrace);
    }

    return employee;
  }

  @override
  Future<void> update(Employee employee) async {
    final user = await _requireUser();
    if (await connectivity.hasNetworkConnection() &&
        !await pendingStorage.hasOperation(user.userId, employee.id)) {
      try {
        await remote.update(employee);
        await employeeStorage.save(user.userId, employee);
        return;
      } on Exception catch (error) {
        if (!_isNetworkFailure(error)) {
          rethrow;
        }
      }
    }

    await employeeStorage.save(user.userId, employee);
    await pendingStorage.enqueue(
      ownerUserId: user.userId,
      entityId: employee.id,
      operation: _updateEmployee,
      payload: employee.toJson(),
    );
    if (await connectivity.hasNetworkConnection()) {
      await synchronizePendingOperations();
    }
  }

  @override
  Future<Employee> updateMyProfile(EmployeeProfileInput input) async {
    final user = await _requireUser();
    if (!user.isEmployee || user.employeeId == null) {
      throw StateError(
        'Only employee accounts can update an employee profile.',
      );
    }

    if (await connectivity.hasNetworkConnection() &&
        !await pendingStorage.hasOperation(user.userId, user.employeeId!)) {
      try {
        final employee = await remote.updateMyProfile(input);
        await employeeStorage.save(user.userId, employee);
        return employee;
      } on Exception catch (error) {
        if (!_isNetworkFailure(error)) {
          rethrow;
        }
      }
    }

    final current = await _readCachedProfile(user);
    final updated = current.copyWith(
      fullName: input.fullName.trim(),
      email: input.email.trim().toLowerCase(),
      mobileNumber: input.mobileNumber.trim(),
    );
    await employeeStorage.save(user.userId, updated);
    await pendingStorage.enqueue(
      ownerUserId: user.userId,
      entityId: updated.id,
      operation: _updateMyProfile,
      payload: {
        'fullName': updated.fullName,
        'email': updated.email,
        'mobileNumber': updated.mobileNumber,
      },
    );
    if (await connectivity.hasNetworkConnection()) {
      await synchronizePendingOperations();
    }
    return updated;
  }

  @override
  Future<void> delete(String id) async {
    final user = await _requireUser();
    if (await connectivity.hasNetworkConnection() &&
        !await pendingStorage.hasOperation(user.userId, id)) {
      try {
        await remote.delete(id);
        await employeeStorage.remove(user.userId, id);
        return;
      } on Exception catch (error) {
        if (!_isNetworkFailure(error)) {
          rethrow;
        }
      }
    }

    await employeeStorage.markDeleted(user.userId, id);
    await pendingStorage.enqueue(
      ownerUserId: user.userId,
      entityId: id,
      operation: _deleteEmployee,
      payload: const {},
    );
    if (await connectivity.hasNetworkConnection()) {
      await synchronizePendingOperations();
    }
  }

  Future<int> pendingCount() async {
    final user = await _currentUser();
    if (user == null) {
      return 0;
    }
    return pendingStorage.countForUser(user.user.userId);
  }

  Stream<int> watchPendingCount(String ownerUserId) =>
      pendingStorage.watchCountForUser(ownerUserId);

  Future<void> synchronizePendingOperations() async {
    final user = await _currentUser();
    if (user == null || !await connectivity.hasNetworkConnection()) {
      return;
    }

    final operations = await pendingStorage.getForUser(
      user.user.userId,
      operationTypes: const {
        _createEmployee,
        _updateEmployee,
        _updateMyProfile,
        _deleteEmployee,
      },
    );
    for (final operation in operations) {
      if (!await _synchronizeOperation(operation)) {
        break;
      }
    }
  }

  Future<bool> _synchronizeOperation(PendingOperation operation) async {
    final session = await _currentUser();
    if (session?.user.userId != operation.ownerUserId) {
      return false;
    }

    final payload = Map<String, dynamic>.from(
      jsonDecode(operation.payload) as Map,
    );

    try {
      switch (operation.operation) {
        case _createEmployee:
          final localEmployee = Employee.fromJson(payload);
          final existingEmployee = await remote.getById(operation.entityId);
          if (existingEmployee != null) {
            if (existingEmployee.createdByHRId != operation.ownerUserId ||
                existingEmployee.email.toLowerCase() !=
                    localEmployee.email.toLowerCase()) {
              throw StateError(
                'The queued employee ID is already used by another account.',
              );
            }
            await employeeStorage.save(operation.ownerUserId, existingEmployee);
          } else {
            final password = await pendingCredentialStorage.readPassword(
              ownerUserId: operation.ownerUserId,
              employeeId: operation.entityId,
            );
            if (password == null) {
              throw StateError(
                'The saved password for ${localEmployee.email} is unavailable. '
                'Remove and recreate this pending employee account.',
              );
            }
            final employee = await remote.create(
              EmployeeInput(
                id: localEmployee.id,
                fullName: localEmployee.fullName,
                email: localEmployee.email,
                mobileNumber: localEmployee.mobileNumber,
                department: localEmployee.department,
                designation: localEmployee.designation,
                joiningDate: localEmployee.joiningDate,
                isActive: localEmployee.isActive,
                initialPassword: password,
              ),
            );
            if (employee.id != localEmployee.id) {
              throw StateError(
                'The API did not preserve the queued employee ID; '
                'the pending creation was kept for retry.',
              );
            }
            await employeeStorage.save(operation.ownerUserId, employee);
          }
          await pendingCredentialStorage.deletePassword(
            ownerUserId: operation.ownerUserId,
            employeeId: operation.entityId,
          );
        case _updateEmployee:
          await remote.update(Employee.fromJson(payload));
        case _updateMyProfile:
          await remote.updateMyProfile(
            EmployeeProfileInput(
              fullName: payload['fullName'] as String,
              email: payload['email'] as String,
              mobileNumber: payload['mobileNumber'] as String,
            ),
          );
        case _deleteEmployee:
          await remote.delete(operation.entityId);
          await employeeStorage.remove(
            operation.ownerUserId,
            operation.entityId,
          );
        default:
          throw StateError(
            'Unsupported queued employee operation: ${operation.operation}',
          );
      }
      await pendingStorage.remove(operation.id);
      return true;
    } on Exception catch (error) {
      if (_isNetworkFailure(error)) {
        return false;
      }
      rethrow;
    }
  }

  Future<Employee> _readCachedProfile(AuthUser user) async {
    final employee = await employeeStorage.getMyProfile(
      user.userId,
      employeeId: user.employeeId,
    );
    if (employee == null) {
      throw StateError(
        'No saved employee profile is available offline. Connect to the '
        'internet and try again.',
      );
    }
    return employee;
  }

  Future<AuthUser> _requireUser() async {
    final session = await _currentUser();
    if (session == null) {
      throw StateError('Sign in before accessing employee data.');
    }
    return session.user;
  }

  Future<AuthResponse?> _currentUser() => tokenStorage.readSession();

  bool _isNetworkFailure(Exception error) => AppError.isNetworkFailure(error);
}
