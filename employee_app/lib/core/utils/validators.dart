abstract final class Validators {
  static String? requiredValue(String? value, {String label = 'This field'}) {
    return value == null || value.trim().isEmpty ? '$label is required.' : null;
  }

  static String? email(String? value) {
    if (requiredValue(value, label: 'Email') != null) {
      return 'Email is required.';
    }
    return isValidEmail(value!) ? null : 'Enter a valid email address.';
  }

  static String? minLength(
    String? value,
    int minimum, {
    String message = 'Value is too short.',
  }) {
    return value == null || value.length < minimum ? message : null;
  }

  static bool isValidEmail(String value) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim());
}
