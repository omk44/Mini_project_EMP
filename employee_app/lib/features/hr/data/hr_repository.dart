import 'package:employee_app/features/hr/data/models/hr.dart';
import 'package:employee_app/features/hr/data/hr_api_service.dart';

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
