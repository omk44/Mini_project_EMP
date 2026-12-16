import 'dart:convert';

import 'package:employee_app/core/constants/api_endpoints.dart';
import 'package:employee_app/core/network/api_client.dart';
import 'package:employee_app/core/network/api_exception.dart';
import 'package:employee_app/core/utils/app_error.dart';
import 'package:employee_app/features/auth/data/models/auth_response.dart';
import 'package:employee_app/features/auth/data/models/login_request.dart';

//Converts JSON into AuthResponse,Creates request JSON
class AuthApiService {
  AuthApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<AuthResponse?> refresh(String token) async {
    final response = await _apiClient.postJson(
      ApiEndpoints.refresh,
      jsonEncode({'refreshToken': token}),
    );
    if (response.statusCode == 401) return null;
    return _session(response.statusCode, response.body);
  }

  Future<void> logout(String token) async {
    final response = await _apiClient.postJson(
      ApiEndpoints.logout,
      jsonEncode({'refreshToken': token}),
    );
    if (response.statusCode != 204) {
      throw ApiException.fromResponse(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
  }

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.postJson(
      ApiEndpoints.login,
      jsonEncode(LoginRequest(email: email, password: password).toJson()),
    );
    if (response.statusCode == 401) {
      throw const UserFacingException(
        'Incorrect email or password. Please try again.',
      );
    }
    return _session(response.statusCode, response.body);
  }

  AuthResponse _session(int statusCode, String body) {
    if (statusCode != 200) {
      throw ApiException.fromResponse(statusCode: statusCode, body: body);
    }

    final decoded = jsonDecode(body);
    if (decoded is! Map) {
      throw const FormatException('Expected a login response from the API.');
    }

    return AuthResponse.fromJson(Map<String, dynamic>.from(decoded));
  }
}
