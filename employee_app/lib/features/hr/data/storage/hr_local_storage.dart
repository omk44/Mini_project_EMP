import 'package:employee_app/core/storage/local_storage.dart';
import 'package:employee_app/features/hr/data/models/hr.dart';

class HrLocalStorage {
  HrLocalStorage(this._database);

  final AppDatabase _database;

  Future<HR?> getMyProfile(String ownerUserId) async {
    final row =
        await (_database.select(_database.cachedHRProfiles)
              ..where((profile) => profile.ownerUserId.equals(ownerUserId)))
            .getSingleOrNull();
    return row == null
        ? null
        : HR(
            id: row.id,
            fullName: row.fullName,
            email: row.email,
            mobileNumber: row.mobileNumber,
          );
  }

  Future<void> save(String ownerUserId, HR profile) async {
    await _database
        .into(_database.cachedHRProfiles)
        .insertOnConflictUpdate(
          CachedHRProfilesCompanion.insert(
            ownerUserId: ownerUserId,
            id: profile.id,
            fullName: profile.fullName,
            email: profile.email,
            mobileNumber: profile.mobileNumber,
          ),
        );
  }
}
