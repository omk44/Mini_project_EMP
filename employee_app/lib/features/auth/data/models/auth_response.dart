class AuthResponse {
  const AuthResponse({
    required this.accessToken,
    required this.expiresAtUtc,
    required this.user,
  });

  final String accessToken;
  final DateTime expiresAtUtc;
  final AuthUser user;

  bool get isExpired => !expiresAtUtc.isAfter(DateTime.now().toUtc());

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];
    if (userJson is! Map) {
      throw const FormatException(
        'Expected user details in the login response.',
      );
    }

    return AuthResponse(
      accessToken: json['accessToken'] as String,
      expiresAtUtc: DateTime.parse(json['expiresAtUtc'] as String).toUtc(),
      user: AuthUser.fromJson(Map<String, dynamic>.from(userJson)),
    );
  }

  Map<String, dynamic> toJson() => {
    'accessToken': accessToken,
    'expiresAtUtc': expiresAtUtc.toIso8601String(),
    'user': user.toJson(),
  };
}

class AuthUser {
  const AuthUser({
    required this.userId,
    required this.email,
    required this.accountType,
    required this.employeeId,
  });

  static const hrAccount = 'HR';
  static const employeeAccount = 'Employee';

  final String userId;
  final String email;
  final String accountType;
  final String? employeeId;

  bool get isHr => accountType == hrAccount;
  bool get isEmployee => accountType == employeeAccount;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      userId: json['userId'] as String,
      email: json['email'] as String,
      accountType: json['accountType'] as String,
      employeeId: json['employeeId'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'email': email,
    'accountType': accountType,
    'employeeId': employeeId,
  };
}
