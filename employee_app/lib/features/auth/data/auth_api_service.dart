import 'dart:convert';

import 'package:employee_app/core/constants/api_endpoints.dart';
import 'package:employee_app/core/network/api_client.dart';
import 'package:employee_app/core/network/api_exception.dart';
import 'package:employee_app/features/auth/data/models/auth_response.dart';
import 'package:employee_app/features/auth/data/models/login_request.dart';

class AuthApiService {
  AuthApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.postJson(
      ApiEndpoints.login,
      jsonEncode(LoginRequest(email: email, password: password).toJson()),
    );
    if (response.statusCode != 200) {
      throw ApiException.fromResponse(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw const FormatException('Expected a login response from the API.');
    }

    return AuthResponse.fromJson(Map<String, dynamic>.from(decoded));
  }
}
