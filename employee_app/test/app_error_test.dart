import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:employee_app/core/network/api_exception.dart';
import 'package:employee_app/core/utils/app_error.dart';

void main() {
  test('network failure displays a friendly message without its URL', () {
    final error = http.ClientException(
      'Failed to fetch, uri=http://localhost:5000/api/hr/me',
    );

    final message = AppError.message(error);

    expect(
      message,
      'Cannot connect to the server. Check your connection and try again.',
    );
    expect(message, isNot(contains('localhost')));
    expect(message, isNot(contains('ClientException')));
  });

  test('server availability failures use a friendly message', () {
    const error = ApiException(statusCode: 503, message: 'Internal details');

    expect(
      AppError.message(error),
      'The server is temporarily unavailable. Try again shortly.',
    );
  });

  test('intentional user-facing errors keep their message', () {
    const error = UserFacingException('Connect to the API to view this data.');

    expect(AppError.message(error), 'Connect to the API to view this data.');
  });
}
