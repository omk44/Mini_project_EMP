import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:employee_app/core/network/connectivity_service.dart';
import 'package:employee_app/core/storage/token_storage.dart';
import 'package:employee_app/core/utils/app_error.dart';
import 'package:employee_app/features/sync/business/services/sync_service.dart';

//is a built-in Flutter class that allows an object to inform
// its listeners whenever its state changes.
class SyncProvider extends ChangeNotifier {
  SyncProvider({
    required this.service,
    required this.connectivity,
    required this.tokenStorage,
    this.retryInterval = const Duration(seconds: 15),
  });

  final SyncService service;
  final ConnectivityStatus connectivity;
  final TokenStorage tokenStorage;
  final Duration retryInterval;

  StreamSubscription<bool>? _connectivitySubscription;
  StreamSubscription<int>? _pendingSubscription;
  Timer? _retryTimer;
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
          AppError.logDebug(
            'Read connectivity status',
            error,
            StackTrace.current,
          );
          _errorMessage =
              'Connectivity status is unavailable. Check your connection.';
          notifyListeners();
        },
      );
      _retryTimer = Timer.periodic(retryInterval, (_) {
        if (_isOnline && _pendingCount > 0) {
          unawaited(synchronizeNow());
        }
      });
    }

    try {
      _isOnline = await connectivity.hasNetworkConnection();
      await _watchCurrentAccount();
      notifyListeners();
      if (_isOnline) {
        await synchronizeNow();
      }
    } catch (error, stackTrace) {
      AppError.logDebug('Initialize synchronization', error, stackTrace);
      _errorMessage =
          'Could not initialize synchronization. ${AppError.message(error)}';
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
    } catch (error, stackTrace) {
      AppError.logDebug('Synchronize pending changes', error, stackTrace);
      _errorMessage = AppError.message(error);
    } finally {
      try {
        _pendingCount = await service.pendingCount();
      } catch (error, stackTrace) {
        AppError.logDebug('Read pending sync queue', error, stackTrace);
        _errorMessage =
            'Could not read the pending sync queue. ${AppError.message(error)}';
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
              final shouldSync =
                  count > _pendingCount &&
                  count > 0 &&
                  _isOnline &&
                  !_isSyncing;
              _pendingCount = count;
              notifyListeners();
              if (shouldSync) {
                unawaited(synchronizeNow());
              }
            },
            onError: (Object error) {
              AppError.logDebug(
                'Watch pending sync queue',
                error,
                StackTrace.current,
              );
              _errorMessage =
                  'Could not read the pending sync queue. '
                  '${AppError.message(error)}';
              notifyListeners();
            },
          );
    }
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    unawaited(_connectivitySubscription?.cancel());
    unawaited(_pendingSubscription?.cancel());
    super.dispose();
  }
}
