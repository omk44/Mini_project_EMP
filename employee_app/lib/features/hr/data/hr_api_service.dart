import 'dart:convert';

import 'package:employee_app/core/constants/api_endpoints.dart';
import 'package:employee_app/core/network/api_client.dart';
import 'package:employee_app/core/network/api_exception.dart';
import 'package:employee_app/features/hr/data/models/hr.dart';

class HrApiService {
  HrApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<HR> getMyProfile() async {
    final response = await _apiClient.get(ApiEndpoints.hrProfile);
    _ensureStatus(response.statusCode, 200, response.body);

    return HR.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  Future<HR> updateMyProfile(HR profile) async {
    final response = await _apiClient.putJson(
      ApiEndpoints.hrProfile,
      jsonEncode(profile.toJson()),
    );
    if (response.statusCode == 204) {
      return profile;
    }
    _ensureStatus(response.statusCode, 200, response.body);

    return HR.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  void _ensureStatus(int actual, int expected, String body) {
    if (actual != expected) {
      throw ApiException.fromResponse(statusCode: actual, body: body);
    }
  }
}
