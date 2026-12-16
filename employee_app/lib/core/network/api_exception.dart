import 'dart:convert';

//Represents an error response from the API
class ApiException implements Exception {
  const ApiException({required this.statusCode, required this.message});

  final int statusCode;
  final String message;

  factory ApiException.fromResponse({
    required int statusCode,
    required String body,
  }) {
    var message = 'Request failed with status $statusCode.';
    if (body.isNotEmpty) {
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic>) {
          final detail = decoded['detail'];
          final title = decoded['title'];
          if (detail is String && detail.isNotEmpty) {
            message = detail;
          } else if (title is String && title.isNotEmpty) {
            message = title;
          }
        }
      } on FormatException {
        message = body;
      }
    }

    return ApiException(statusCode: statusCode, message: message);
  }

  @override
  String toString() => message;
}
