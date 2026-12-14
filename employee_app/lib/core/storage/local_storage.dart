import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'local_storage.g.dart';

class CachedEmployees extends Table {
  TextColumn get ownerUserId => text()();
  TextColumn get id => text()();
  TextColumn get createdByHRId => text().nullable()();
  TextColumn get fullName => text()();
  TextColumn get email => text()();
  TextColumn get mobileNumber => text()();
  TextColumn get department => text()();
  TextColumn get designation => text()();
  TextColumn get joiningDate => text()();
  BoolColumn get isActive => boolean()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {ownerUserId, id};
}

@DataClassName('PendingOperationRow')
class PendingOperations extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get ownerUserId => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => text()();
  TextColumn get payload => text()();
  DateTimeColumn get createdAt => dateTime()();
}

@DriftDatabase(tables: [CachedEmployees, PendingOperations])
class AppDatabase extends _$AppDatabase {
  AppDatabase({QueryExecutor? executor})
    : super(
        executor ??
            driftDatabase(
              name: 'staff_sync',
              web: DriftWebOptions(
                sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                driftWorker: Uri.parse('drift_worker.js'),
              ),
            ),
      );

  @override
  int get schemaVersion => 1;
}
