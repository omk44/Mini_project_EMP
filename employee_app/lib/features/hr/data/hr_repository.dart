import 'dart:convert';

import 'package:employee_app/core/network/connectivity_service.dart';
import 'package:employee_app/core/storage/token_storage.dart';
import 'package:employee_app/core/utils/app_error.dart';
import 'package:employee_app/features/auth/data/models/auth_response.dart';
import 'package:employee_app/features/hr/data/models/hr.dart';
import 'package:employee_app/features/hr/data/hr_api_service.dart';
import 'package:employee_app/features/hr/data/hr_local_storage.dart';
import 'package:employee_app/features/sync/data/models/pending_operation.dart';
import 'package:employee_app/features/sync/data/pending_operation_storage.dart';

abstract interface class HrRepository {
  Future<HR> getMyProfile();

  Future<HR> updateMyProfile(HR profile);
}

class RemoteHrRepository implements HrRepository {
  RemoteHrRepository(this._apiService);

  final HrApiService _apiService;

  @override
  Future<HR> getMyProfile() => _apiService.getMyProfile();

  @override
  Future<HR> updateMyProfile(HR profile) =>
      _apiService.updateMyProfile(profile);
}

class OfflineHrRepository implements HrRepository {
  static const _updateProfileOperation = 'update_hr_profile';

  OfflineHrRepository({
    required this.remote,
    required this.localStorage,
    required this.pendingStorage,
    required this.connectivity,
    required this.tokenStorage,
  });

  final HrRepository remote;
  final HrLocalStorage localStorage;
  final PendingOperationStorage pendingStorage;
  final ConnectivityStatus connectivity;
  final TokenStorage tokenStorage;

  @override
  Future<HR> getMyProfile() async {
    final user = await _requireHrUser();
    if (await pendingStorage.hasOperation(user.userId, user.userId)) {
      return _readCachedProfile(user.userId);
    }
    if (!await connectivity.hasNetworkConnection()) {
      return _readCachedProfile(user.userId);
    }

    try {
      final profile = await remote.getMyProfile();
      await localStorage.save(user.userId, profile);
      return profile;
    } on Exception catch (error) {
      if (!AppError.isNetworkFailure(error)) {
        rethrow;
      }
      final cachedProfile = await localStorage.getMyProfile(user.userId);
      if (cachedProfile != null) {
        return cachedProfile;
      }
      throw const UserFacingException(
        'No saved HR profile is available offline. Connect to the API once, then try again.',
      );
    }
  }

  @override
  Future<HR> updateMyProfile(HR profile) async {
    final user = await _requireHrUser();
    if (profile.id != user.userId) {
      throw const UserFacingException(
        'You can only update the signed-in HR profile.',
      );
    }

    if (await connectivity.hasNetworkConnection() &&
        !await pendingStorage.hasOperation(user.userId, user.userId)) {
      try {
        final updatedProfile = await remote.updateMyProfile(profile);
        await localStorage.save(user.userId, updatedProfile);
        return updatedProfile;
      } on Exception catch (error) {
        if (!AppError.isNetworkFailure(error)) {
          rethrow;
        }
      }
    }

    await localStorage.save(user.userId, profile);
    await pendingStorage.enqueue(
      ownerUserId: user.userId,
      entityId: profile.id,
      operation: _updateProfileOperation,
      payload: profile.toJson(),
    );
    return profile;
  }

  Future<void> synchronizePendingOperations() async {
    final session = await tokenStorage.readSession();
    if (session == null || !session.user.isHr) {
      return;
    }
    final user = session.user;
    if (!await connectivity.hasNetworkConnection()) {
      return;
    }

    final operations = await pendingStorage.getForUser(
      user.userId,
      operationTypes: const {_updateProfileOperation},
    );
    for (final operation in operations) {
      try {
        await _synchronizeOperation(operation, user);
        await pendingStorage.remove(operation.id);
      } on Exception catch (error) {
        if (AppError.isNetworkFailure(error)) {
          break;
        }
        rethrow;
      }
    }
  }

  Future<void> _synchronizeOperation(
    PendingOperation operation,
    AuthUser user,
  ) async {
    if (operation.ownerUserId != user.userId ||
        operation.entityId != user.userId) {
      throw const UserFacingException(
        'The queued HR profile update belongs to a different account.',
      );
    }

    final profileJson = Map<String, dynamic>.from(
      jsonDecode(operation.payload) as Map,
    );
    final profile = HR(
      id: operation.entityId,
      fullName: profileJson['fullName'] as String,
      email: profileJson['email'] as String,
      mobileNumber: profileJson['mobileNumber'] as String,
    );
    final updatedProfile = await remote.updateMyProfile(profile);
    await localStorage.save(user.userId, updatedProfile);
  }

  Future<AuthUser> _requireHrUser() async {
    final session = await tokenStorage.readSession();
    if (session == null) {
      throw const UserFacingException('Sign in to view the HR profile.');
    }
    if (!session.user.isHr) {
      throw const UserFacingException(
        'Only HR accounts can view the HR profile.',
      );
    }
    return session.user;
  }

  Future<HR> _readCachedProfile(String ownerUserId) async {
    final profile = await localStorage.getMyProfile(ownerUserId);
    if (profile == null) {
      throw const UserFacingException(
        'No saved HR profile is available offline. Connect to the API once, then try again.',
      );
    }
    return profile;
  }
}
