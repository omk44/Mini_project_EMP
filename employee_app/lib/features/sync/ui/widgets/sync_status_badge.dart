// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:employee_app/features/sync/business/providers/sync_provider.dart';

class SyncStatusBadge extends StatelessWidget {
  const SyncStatusBadge({super.key, required this.provider});

  final SyncProvider provider;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: provider, //notify of sync providerlisten here
    builder: (context, _) {
      final (label, icon) = switch ((
        provider.isOnline,
        provider.isSyncing,
        provider.pendingCount,
      )) {
        (false, _, _) => ('Offline', Icons.cloud_off),
        (true, true, _) => ('Syncing', Icons.sync),
        (true, false, final count) when count > 0 => (
          '$count pending',
          Icons.sync_problem,
        ),
        _ => ('Synced', Icons.cloud_done),
      };
      return Chip(avatar: Icon(icon, size: 18), label: Text(label));
    },
  );
}
