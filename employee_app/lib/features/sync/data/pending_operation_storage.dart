import 'dart:convert';

import 'package:drift/drift.dart';

import 'package:employee_app/core/storage/local_storage.dart';
import 'package:employee_app/features/sync/data/models/pending_operation.dart';

class PendingOperationStorage {
  PendingOperationStorage(this._database);

  final AppDatabase _database;

  Future<void> enqueue({
    required String ownerUserId,
    required String entityId,
    required String operation,
    required Map<String, dynamic> payload,
  }) async {
    await _database
        .into(_database.pendingOperations)
        .insert(
          PendingOperationsCompanion.insert(
            ownerUserId: ownerUserId,
            entityId: entityId,
            operation: operation,
            payload: jsonEncode(payload),
            createdAt: DateTime.now().toUtc(),
          ),
        );
  }

  Future<List<PendingOperation>> getForUser(
    String ownerUserId, {
    Set<String>? operationTypes,
  }) async {
    final query = _database.select(_database.pendingOperations)
      ..where((row) => row.ownerUserId.equals(ownerUserId));
    if (operationTypes != null) {
      query.where((row) => row.operation.isIn(operationTypes));
    }
    final rows = await (query..orderBy([(row) => OrderingTerm.asc(row.id)]))
        .get();
    return rows
        .map(
          (row) => PendingOperation(
            id: row.id,
            ownerUserId: row.ownerUserId,
            entityId: row.entityId,
            operation: row.operation,
            payload: row.payload,
            createdAt: row.createdAt,
          ),
        )
        .toList(growable: false);
  }

  Future<Set<String>> entityIdsForUser(String ownerUserId) async {
    final rows = await (_database.select(
      _database.pendingOperations,
    )..where((row) => row.ownerUserId.equals(ownerUserId))).get();
    return rows.map((row) => row.entityId).toSet();
  }

  Future<bool> hasOperation(String ownerUserId, String entityId) async {
    final row =
        await (_database.select(_database.pendingOperations)
              ..where(
                (operation) =>
                    operation.ownerUserId.equals(ownerUserId) &
                    operation.entityId.equals(entityId),
              )
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  }

  Future<int> countForUser(String ownerUserId) async {
    final count = _database.pendingOperations.id.count();
    final query = _database.selectOnly(_database.pendingOperations)
      ..addColumns([count])
      ..where(_database.pendingOperations.ownerUserId.equals(ownerUserId));
    return (await query.map((row) => row.read(count)).getSingle()) ?? 0;
  }

  Stream<int> watchCountForUser(String ownerUserId) {
    final count = _database.pendingOperations.id.count();
    final query = _database.selectOnly(_database.pendingOperations)
      ..addColumns([count])
      ..where(_database.pendingOperations.ownerUserId.equals(ownerUserId));
    return query.map((row) => row.read(count) ?? 0).watchSingle();
  }

  Future<void> remove(int operationId) async {
    await (_database.delete(
      _database.pendingOperations,
    )..where((row) => row.id.equals(operationId))).go();
  }
}
