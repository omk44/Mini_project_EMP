import 'package:flutter/foundation.dart';

import 'package:employee_app/core/utils/app_error.dart';
import 'package:employee_app/features/hr/data/repositories/hr_repository.dart';
import 'package:employee_app/features/hr/data/models/hr.dart';

class HrProvider extends ChangeNotifier {
  HrProvider(this._repository);

  final HrRepository _repository;

  HR? profile;
  bool isLoading = true;
  bool isSaving = false;
  String? errorMessage;

  Future<void> loadProfile() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      profile = await _repository.getMyProfile();
    } catch (error, stackTrace) {
      AppError.logDebug('Load HR profile', error, stackTrace);
      errorMessage = AppError.message(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateProfile(HR updatedProfile) async {
    isSaving = true;
    errorMessage = null;
    notifyListeners();
    try {
      profile = await _repository.updateMyProfile(updatedProfile);
    } catch (error, stackTrace) {
      AppError.logDebug('Save HR profile', error, stackTrace);
      errorMessage = AppError.message(error);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }
}
