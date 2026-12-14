import 'package:drift/drift.dart';

import 'package:employee_app/core/storage/local_storage.dart';
import 'package:employee_app/core/utils/date_only.dart';
import 'package:employee_app/features/employee/data/models/employee.dart';

class EmployeeStorage {
  EmployeeStorage(this._database);

  final AppDatabase _database;

  Future<List<Employee>> getAll(String ownerUserId) async {
    final rows =
        await (_database.select(_database.cachedEmployees)
              ..where(
                (row) =>
                    row.ownerUserId.equals(ownerUserId) &
                    row.isDeleted.equals(false),
              )
              ..orderBy([(row) => OrderingTerm.asc(row.fullName)]))
            .get();
    return rows.map(_toEmployee).toList(growable: false);
  }

  Future<Employee?> getById(String ownerUserId, String id) async {
    final row =
        await (_database.select(_database.cachedEmployees)..where(
              (employee) =>
                  employee.ownerUserId.equals(ownerUserId) &
                  employee.id.equals(id) &
                  employee.isDeleted.equals(false),
            ))
            .getSingleOrNull();
    return row == null ? null : _toEmployee(row);
  }

  Future<Employee?> getMyProfile(
    String ownerUserId, {
    String? employeeId,
  }) async {
    final query = _database.select(_database.cachedEmployees)
      ..where(
        (row) =>
            row.ownerUserId.equals(ownerUserId) & row.isDeleted.equals(false),
      );
    if (employeeId != null) {
      query.where((row) => row.id.equals(employeeId));
    }

    final rows = await query.get();
    if (rows.length > 1 && employeeId == null) {
      throw StateError(
        'An employee id is required to load a cached profile for this account.',
      );
    }
    return rows.isEmpty ? null : _toEmployee(rows.first);
  }

  Future<void> save(String ownerUserId, Employee employee) async {
    await _database
        .into(_database.cachedEmployees)
        .insertOnConflictUpdate(_toCompanion(ownerUserId, employee));
  }

  Future<void> saveAll(String ownerUserId, Iterable<Employee> employees) async {
    await _database.batch((batch) {
      batch.insertAllOnConflictUpdate(
        _database.cachedEmployees,
        employees.map((employee) => _toCompanion(ownerUserId, employee)),
      );
    });
  }

  Future<void> saveServerSnapshot(
    String ownerUserId,
    Iterable<Employee> employees,
    Set<String> pendingEntityIds,
  ) async {
    final serverEmployees = employees.toList(growable: false);

    await _database.transaction(() async {
      final cached = await (_database.select(
        _database.cachedEmployees,
      )..where((row) => row.ownerUserId.equals(ownerUserId))).get();
      for (final row in cached) {
        if (!pendingEntityIds.contains(row.id) &&
            !serverEmployees.any((employee) => employee.id == row.id)) {
          await (_database.delete(_database.cachedEmployees)..where(
                (employee) =>
                    employee.ownerUserId.equals(ownerUserId) &
                    employee.id.equals(row.id),
              ))
              .go();
        }
      }

      for (final employee in serverEmployees) {
        if (!pendingEntityIds.contains(employee.id)) {
          await save(ownerUserId, employee);
        }
      }
    });
  }

  Future<void> markDeleted(String ownerUserId, String employeeId) async {
    await (_database.update(_database.cachedEmployees)..where(
          (row) =>
              row.ownerUserId.equals(ownerUserId) & row.id.equals(employeeId),
        ))
        .write(const CachedEmployeesCompanion(isDeleted: Value(true)));
  }

  Future<void> remove(String ownerUserId, String employeeId) async {
    await (_database.delete(_database.cachedEmployees)..where(
          (row) =>
              row.ownerUserId.equals(ownerUserId) & row.id.equals(employeeId),
        ))
        .go();
  }

  CachedEmployeesCompanion _toCompanion(String ownerUserId, Employee employee) {
    return CachedEmployeesCompanion.insert(
      ownerUserId: ownerUserId,
      id: employee.id,
      createdByHRId: Value(employee.createdByHRId),
      fullName: employee.fullName,
      email: employee.email,
      mobileNumber: employee.mobileNumber,
      department: employee.department,
      designation: employee.designation,
      joiningDate: formatDateOnly(employee.joiningDate),
      isActive: employee.isActive,
      isDeleted: const Value(false),
    );
  }

  Employee _toEmployee(CachedEmployee row) => Employee(
    id: row.id,
    createdByHRId: row.createdByHRId,
    fullName: row.fullName,
    email: row.email,
    mobileNumber: row.mobileNumber,
    department: row.department,
    designation: row.designation,
    joiningDate: DateTime.parse(row.joiningDate),
    isActive: row.isActive,
  );
}
