import 'package:employee_app/features/employee/data/offline_employee_repository.dart';

class SyncService {
  const SyncService(this._repository);

  final OfflineEmployeeRepository _repository;

  Future<void> synchronizePendingOperations() =>
      _repository.synchronizePendingOperations();

  Future<int> pendingCount() => _repository.pendingCount();

  Stream<int> watchPendingCount(String ownerUserId) =>
      _repository.watchPendingCount(ownerUserId);
}
