import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:employee_app/core/network/api_exception.dart';

abstract final class AppError {
  static String message(Object error) {
    if (error is UserFacingException) {
      return error.message;
    }
    if (error is ApiException) {
      return switch (error.statusCode) {
        400 => error.message,
        401 => 'Your session has expired. Sign in again.',
        403 => 'You do not have permission to do that.',
        404 => 'The requested information could not be found.',
        409 => error.message,
        >= 500 => 'The server is temporarily unavailable. Try again shortly.',
        _ => 'The request could not be completed. Please try again.',
      };
    }
    if (error is http.ClientException) {
      return 'Cannot connect to the server. Check your connection and try again.';
    }
    if (error is TimeoutException) {
      return 'The request timed out. Check your connection and try again.';
    }
    if (error is StateError) {
      return error.message.toString();
    }
    if (error is FormatException || error is ArgumentError) {
      return 'The information could not be processed. Please check it and try again.';
    }
    return 'Something went wrong. Please try again.';
  }

  static bool isNetworkFailure(Object error) =>
      error is http.ClientException ||
      error is TimeoutException ||
      (error is ApiException &&
          const {408, 429, 502, 503, 504}.contains(error.statusCode));

  static void logDebug(String action, Object error, StackTrace stackTrace) {
    if (!kDebugMode) {
      return;
    }
    debugPrint('$action failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

class UserFacingException implements Exception {
  const UserFacingException(this.message);

  final String message;

  @override
  String toString() => message;
}
