import 'package:employee_app/features/employee/data/repositories/offline_employee_repository.dart';
import 'package:employee_app/features/hr/data/repositories/offline_hr_repository.dart';

class SyncService {
  const SyncService(this._repository, {this.hrRepository});

  final OfflineEmployeeRepository _repository;
  final OfflineHrRepository? hrRepository;

  Future<void> synchronizePendingOperations() async {
    await _repository.synchronizePendingOperations();
    await hrRepository?.synchronizePendingOperations();
  }

  Future<int> pendingCount() => _repository.pendingCount();

  Stream<int> watchPendingCount(String ownerUserId) =>
      _repository.watchPendingCount(ownerUserId);
}
