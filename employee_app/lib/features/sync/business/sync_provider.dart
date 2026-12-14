import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:employee_app/core/network/connectivity_service.dart';
import 'package:employee_app/core/storage/token_storage.dart';
import 'package:employee_app/features/sync/business/sync_service.dart';

class SyncProvider extends ChangeNotifier {
  SyncProvider({
    required this.service,
    required this.connectivity,
    required this.tokenStorage,
  });

  final SyncService service;
  final ConnectivityStatus connectivity;
  final TokenStorage tokenStorage;

  StreamSubscription<bool>? _connectivitySubscription;
  StreamSubscription<int>? _pendingSubscription;
  String? _ownerUserId;
  bool _isOnline = true;
  bool _isSyncing = false;
  int _pendingCount = 0;
  String? _errorMessage;
  bool _started = false;

  bool get isOnline => _isOnline;
  bool get isSyncing => _isSyncing;
  int get pendingCount => _pendingCount;
  String? get errorMessage => _errorMessage;

  Future<void> start() async {
    if (!_started) {
      _started = true;
      _connectivitySubscription = connectivity.isOnline.listen(
        (online) {
          _isOnline = online;
          notifyListeners();
          if (online) {
            unawaited(synchronizeNow());
          }
        },
        onError: (Object error) {
          _errorMessage = 'Connectivity status unavailable: $error';
          notifyListeners();
        },
      );
    }

    try {
      _isOnline = await connectivity.hasNetworkConnection();
      await _watchCurrentAccount();
      notifyListeners();
      if (_isOnline) {
        await synchronizeNow();
      }
    } on Exception catch (error) {
      _errorMessage = 'Could not initialize synchronization: $error';
      notifyListeners();
    }
  }

  Future<void> synchronizeNow() async {
    if (_isSyncing || !_isOnline) {
      return;
    }
    _isSyncing = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _watchCurrentAccount();
      await service.synchronizePendingOperations();
    } on Exception catch (error) {
      _errorMessage = error.toString();
    } finally {
      try {
        _pendingCount = await service.pendingCount();
      } on Exception catch (error) {
        _errorMessage = 'Could not read the pending sync queue: $error';
      }
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _watchCurrentAccount() async {
    final session = await tokenStorage.readSession();
    final ownerUserId = session?.user.userId;
    if (ownerUserId == _ownerUserId) {
      return;
    }
    await _pendingSubscription?.cancel();
    _ownerUserId = ownerUserId;
    _pendingCount = 0;
    if (ownerUserId != null) {
      _pendingSubscription = service
          .watchPendingCount(ownerUserId)
          .listen(
            (count) {
              _pendingCount = count;
              notifyListeners();
            },
            onError: (Object error) {
              _errorMessage = 'Could not read the pending sync queue: $error';
              notifyListeners();
            },
          );
    }
  }

  @override
  void dispose() {
    unawaited(_connectivitySubscription?.cancel());
    unawaited(_pendingSubscription?.cancel());
    super.dispose();
  }
}
