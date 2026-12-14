import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class PendingEmployeeCredentialStorage {
  Future<void> savePassword({
    required String ownerUserId,
    required String employeeId,
    required String password,
  });

  Future<String?> readPassword({
    required String ownerUserId,
    required String employeeId,
  });

  Future<void> deletePassword({
    required String ownerUserId,
    required String employeeId,
  });
}

class SecurePendingEmployeeCredentialStorage
    implements PendingEmployeeCredentialStorage {
  SecurePendingEmployeeCredentialStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _keyPrefix = 'employee_management.pending_employee_password';

  final FlutterSecureStorage _storage;

  @override
  Future<void> savePassword({
    required String ownerUserId,
    required String employeeId,
    required String password,
  }) => _storage.write(key: _key(ownerUserId, employeeId), value: password);

  @override
  Future<String?> readPassword({
    required String ownerUserId,
    required String employeeId,
  }) => _storage.read(key: _key(ownerUserId, employeeId));

  @override
  Future<void> deletePassword({
    required String ownerUserId,
    required String employeeId,
  }) => _storage.delete(key: _key(ownerUserId, employeeId));

  String _key(String ownerUserId, String employeeId) =>
      '$_keyPrefix.$ownerUserId.$employeeId';
}
