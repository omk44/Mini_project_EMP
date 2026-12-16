import 'package:flutter/foundation.dart'; //kdebugmode
import 'package:http/http.dart' as http;

import 'package:employee_app/core/constants/api_endpoints.dart';
import 'package:employee_app/core/utils/app_error.dart';

//Creates hhtp requests,Adds authorization header,Handles unauthorized responses
class ApiClient {
  ApiClient({
    http.Client? client,
    Uri? baseUri,
    this.accessTokenProvider,
    this.onUnauthorized,
    this.refreshAccessToken,
  }) : _client = client ?? http.Client(),
       _baseUri = baseUri ?? Uri.parse(ApiEndpoints.baseUrl);

  final http.Client _client;
  final Uri _baseUri;
  final Future<String?> Function()?
  accessTokenProvider; //from main await tokenStorage.readAccessToken();
  final Future<void> Function()? onUnauthorized;
  final Future<String?> Function(String rejectedToken)? refreshAccessToken;

  Future<http.Response> get(String path) {
    final uri = _resolve(path);
    return _send('GET', uri, (headers) => _client.get(uri, headers: headers));
  }

  Future<http.Response> postJson(String path, String body) {
    final uri = _resolve(path);
    return _send(
      //http rqst happens when send invoke headers and body are passed to the client.post method.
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
    // Auth endpoints must never recursively trigger a refresh.
    final token =
        uri == _resolve(ApiEndpoints.login) ||
            uri == _resolve(ApiEndpoints.refresh) ||
            uri == _resolve(ApiEndpoints.logout)
        ? null
        : await accessTokenProvider?.call();
    final headers = {
      ..._jsonHeaders, //spread op tomerge json header with autho. head.
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
    try {
      final response = await send(headers).timeout(ApiEndpoints.requestTimeout);
      if (kDebugMode) {
        debugPrint('[API] $method ${uri.path} -> ${response.statusCode}');
      }

      if (response.statusCode == 401 && token != null && token.isNotEmpty) {
        final renewed = await refreshAccessToken?.call(token);
        if (renewed != null) {
          // Replay this exact request once, including its original body.
          headers['Authorization'] = 'Bearer $renewed';
          return await send(headers).timeout(ApiEndpoints.requestTimeout);
        }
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
