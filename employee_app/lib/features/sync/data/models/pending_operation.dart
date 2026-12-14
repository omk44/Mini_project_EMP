class PendingOperation {
  const PendingOperation({
    required this.id,
    required this.ownerUserId,
    required this.entityId,
    required this.operation,
    required this.payload,
    required this.createdAt,
  });

  final int id;
  final String ownerUserId;
  final String entityId;
  final String operation;
  final String payload;
  final DateTime createdAt;
}
