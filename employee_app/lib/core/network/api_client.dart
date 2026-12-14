import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:employee_app/core/constants/api_endpoints.dart';
import 'package:employee_app/core/utils/app_error.dart';

class ApiClient {
  ApiClient({
    http.Client? client,
    Uri? baseUri,
    this.accessTokenProvider,
    this.onUnauthorized,
  }) : _client = client ?? http.Client(),
       _baseUri = baseUri ?? Uri.parse(ApiEndpoints.baseUrl);

  final http.Client _client;
  final Uri _baseUri;
  final Future<String?> Function()? accessTokenProvider;
  final Future<void> Function()? onUnauthorized;

  Future<http.Response> get(String path) {
    final uri = _resolve(path);
    return _send('GET', uri, (headers) => _client.get(uri, headers: headers));
  }

  Future<http.Response> postJson(String path, String body) {
    final uri = _resolve(path);
    return _send(
      'POST',
      uri,
      (headers) => _client.post(uri, headers: headers, body: body),
    );
  }

  Future<http.Response> putJson(String path, String body) {
    final uri = _resolve(path);
    return _send(
      'PUT',
      uri,
      (headers) => _client.put(uri, headers: headers, body: body),
    );
  }

  Future<http.Response> delete(String path) {
    final uri = _resolve(path);
    return _send(
      'DELETE',
      uri,
      (headers) => _client.delete(uri, headers: headers),
    );
  }

  void close() {
    _client.close();
  }

  Future<http.Response> _send(
    String method,
    Uri uri,
    Future<http.Response> Function(Map<String, String> headers) send,
  ) async {
    final token = await accessTokenProvider?.call();
    final headers = {
      ..._jsonHeaders,
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
    try {
      final response = await send(headers).timeout(ApiEndpoints.requestTimeout);
      if (kDebugMode) {
        debugPrint('[API] $method ${uri.path} -> ${response.statusCode}');
      }

      if (response.statusCode == 401 && token != null && token.isNotEmpty) {
        await onUnauthorized?.call();
      }
      return response;
    } on Exception catch (error, stackTrace) {
      AppError.logDebug('API $method ${uri.path}', error, stackTrace);
      rethrow;
    }
  }

  Uri _resolve(String path) => _baseUri.resolve(path);

  static const _jsonHeaders = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };
}
