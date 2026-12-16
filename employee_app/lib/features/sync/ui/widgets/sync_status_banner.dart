import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'package:employee_app/features/sync/business/providers/sync_provider.dart';

class SyncStatusBanner extends StatefulWidget {
  const SyncStatusBanner({super.key, required this.syncProvider});

  final SyncProvider syncProvider;

  @override
  State<SyncStatusBanner> createState() => _SyncStatusBannerState();
}

class _SyncStatusBannerState extends State<SyncStatusBanner> {
  @override
  void initState() {
    super.initState();
    widget.syncProvider.addListener(_refresh); //here not used listnable builder
    //used manual listener
    unawaited(widget.syncProvider.start());
  }

  @override
  void didUpdateWidget(covariant SyncStatusBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.syncProvider != widget.syncProvider) {
      oldWidget.syncProvider.removeListener(_refresh);
      widget.syncProvider.addListener(_refresh);
      unawaited(widget.syncProvider.start());
    }
  }

  @override
  void dispose() {
    widget.syncProvider.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.syncProvider;
    final message = switch ((
      service.isOnline,
      service.isSyncing,
      service.pendingCount,
      service.errorMessage,
    )) {
      (false, _, final count, _) when count > 0 =>
        '$count change${count == 1 ? '' : 's'} saved locally. '
            'They will sync when the connection returns.',
      (false, _, _, _) => 'Offline. Saved data is available.',
      (true, true, _, _) => 'Syncing saved changes...',
      (true, false, _, final String error) => 'Sync failed: $error',
      (true, false, final count, _) when count > 0 =>
        '$count change${count == 1 ? '' : 's'} waiting to sync.',
      _ => null,
    };

    if (message == null) {
      return const SizedBox.shrink();
    }

    return MaterialBanner(
      content: Text(message),
      leading: Icon(service.isOnline ? Icons.sync_problem : Icons.cloud_off),
      actions: [
        if (service.isOnline && !service.isSyncing)
          TextButton(
            onPressed: service.synchronizeNow,
            child: const Text('Sync now'),
          )
        else
          const SizedBox.shrink(),
      ],
    );
  }
}
