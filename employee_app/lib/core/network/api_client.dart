import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';

class ApiClient {
  ApiClient({http.Client? client, Uri? baseUri})
    : _client = client ?? http.Client(),
      _baseUri = baseUri ?? Uri.parse(ApiConstants.baseUrl);

  final http.Client _client;
  final Uri _baseUri;

  Future<http.Response> get(String path) {
    return _client
        .get(_resolve(path), headers: _jsonHeaders)
        .timeout(ApiConstants.requestTimeout);
  }

  Future<http.Response> postJson(String path, String body) {
    return _client
        .post(_resolve(path), headers: _jsonHeaders, body: body)
        .timeout(ApiConstants.requestTimeout);
  }

  Future<http.Response> putJson(String path, String body) {
    return _client
        .put(_resolve(path), headers: _jsonHeaders, body: body)
        .timeout(ApiConstants.requestTimeout);
  }

  Future<http.Response> delete(String path) {
    return _client
        .delete(_resolve(path), headers: _jsonHeaders)
        .timeout(ApiConstants.requestTimeout);
  }

  void close() {
    _client.close();
  }

  Uri _resolve(String path) => _baseUri.resolve(path);

  static const _jsonHeaders = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };
}
