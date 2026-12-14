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

class CachedHRProfiles extends Table {
  TextColumn get ownerUserId => text()();
  TextColumn get id => text()();
  TextColumn get fullName => text()();
  TextColumn get email => text()();
  TextColumn get mobileNumber => text()();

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

@DriftDatabase(tables: [CachedEmployees, CachedHRProfiles, PendingOperations])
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
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.createTable(cachedHRProfiles);
      }
    },
  );
}
