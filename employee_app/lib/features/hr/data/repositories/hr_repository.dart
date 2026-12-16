import 'package:employee_app/features/hr/data/models/hr.dart';

abstract interface class HrRepository {
  Future<HR> getMyProfile();

  Future<HR> updateMyProfile(HR profile);
}
