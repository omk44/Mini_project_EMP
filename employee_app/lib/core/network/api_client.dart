import 'package:http/http.dart' as http;

import 'package:employee_app/core/constants/api_endpoints.dart';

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

  Future<http.Response> get(String path) =>
      _send((headers) => _client.get(_resolve(path), headers: headers));

  Future<http.Response> postJson(String path, String body) => _send(
    (headers) => _client.post(_resolve(path), headers: headers, body: body),
  );

  Future<http.Response> putJson(String path, String body) => _send(
    (headers) => _client.put(_resolve(path), headers: headers, body: body),
  );

  Future<http.Response> delete(String path) =>
      _send((headers) => _client.delete(_resolve(path), headers: headers));

  void close() {
    _client.close();
  }

  Future<http.Response> _send(
    Future<http.Response> Function(Map<String, String> headers) send,
  ) async {
    final token = await accessTokenProvider?.call();
    final headers = {
      ..._jsonHeaders,
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
    final response = await send(headers).timeout(ApiEndpoints.requestTimeout);

    if (response.statusCode == 401 && token != null && token.isNotEmpty) {
      await onUnauthorized?.call();
    }

    return response;
  }

  Uri _resolve(String path) => _baseUri.resolve(path);

  static const _jsonHeaders = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };
}
