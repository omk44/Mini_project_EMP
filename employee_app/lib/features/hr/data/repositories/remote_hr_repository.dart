import 'package:employee_app/features/hr/data/models/hr.dart';
import 'package:employee_app/features/hr/data/services/hr_api_service.dart';
import 'package:employee_app/features/hr/data/repositories/hr_repository.dart';

class RemoteHrRepository implements HrRepository {
  RemoteHrRepository(this._apiService);

  final HrApiService _apiService;

  @override
  Future<HR> getMyProfile() => _apiService.getMyProfile();

  @override
  Future<HR> updateMyProfile(HR profile) =>
      _apiService.updateMyProfile(profile);
}
